# Pure-Julia Biolink KGX (KG-Hub / KG-Microbe) and GloBI open-interchange importers & exporters.

# ─── Pure-Julia Delimited TSV / CSV & Tables.jl Readers ──────────────────────

function _escape_tsv_field(s::AbstractString)::String
    io = IOBuffer()
    for c in s
        if c == '\\'
            write(io, "\\\\")
        elseif c == '\t'
            write(io, "\\t")
        elseif c == '\n'
            write(io, "\\n")
        elseif c == '\r'
            write(io, "\\r")
        else
            write(io, c)
        end
    end
    return String(take!(io))
end

function _unescape_tsv_field(s::AbstractString)::String
    occursin('\\', s) || return String(s)
    io = IOBuffer()
    i = firstindex(s)
    last_i = lastindex(s)
    while i <= last_i
        c = s[i]
        if c == '\\' && i < last_i
            nxt = nextind(s, i)
            nc = s[nxt]
            if nc == 't'
                write(io, '\t')
                i = nextind(s, nxt)
                continue
            elseif nc == 'n'
                write(io, '\n')
                i = nextind(s, nxt)
                continue
            elseif nc == 'r'
                write(io, '\r')
                i = nextind(s, nxt)
                continue
            elseif nc == '\\'
                write(io, '\\')
                i = nextind(s, nxt)
                continue
            end
        end
        write(io, c)
        i = nextind(s, i)
    end
    return String(take!(io))
end

function _strip_outer_quotes(s::AbstractString)::String
    len = ncodeunits(s)
    if len >= 2 && first(s) == '"' && last(s) == '"'
        inner = SubString(s, nextind(s, firstindex(s)), prevind(s, lastindex(s)))
        return replace(inner, "\"\"" => "\"")
    end
    return String(s)
end

function _split_tsv_line(line::AbstractString)::Vector{String}
    raw_fields = split(line, '\t'; keepempty = true)
    out = Vector{String}(undef, length(raw_fields))
    for (idx, f) in enumerate(raw_fields)
        unquoted = _strip_outer_quotes(f)
        out[idx] = _unescape_tsv_field(unquoted)
    end
    return out
end

function _split_csv_line(line::AbstractString)::Vector{String}
    fields = String[]
    io = IOBuffer()
    in_quotes = false
    i = firstindex(line)
    last_i = lastindex(line)
    while i <= last_i
        c = line[i]
        if in_quotes
            if c == '"'
                if i < last_i
                    nxt = nextind(line, i)
                    if line[nxt] == '"'
                        write(io, '"')
                        i = nextind(line, nxt)
                        continue
                    end
                end
                in_quotes = false
            else
                write(io, c)
            end
        else
            if c == '"'
                in_quotes = true
            elseif c == ','
                push!(fields, String(take!(io)))
            else
                write(io, c)
            end
        end
        i = nextind(line, i)
    end
    push!(fields, String(take!(io)))
    return fields
end

function _detect_delim(header_line::AbstractString, default_delim::Union{Nothing, Char})::Char
    if default_delim !== nothing
        return default_delim
    end
    occursin('\t', header_line) && return '\t'
    occursin(',', header_line) && return ','
    return '\t'
end

function _parse_delimited_io(
        io::IO;
        default_delim::Union{Nothing, Char} = nothing,
        max_rows::Union{Nothing, Int} = nothing,
    )::Tuple{Vector{String}, Vector{Vector{Any}}}
    if max_rows !== nothing && max_rows < 0
        throw(KGValidationError("max_rows must be >= 0 or nothing, got $(max_rows)"))
    end
    header_line = ""
    found_header = false
    for raw_line in eachline(io)
        cleaned = endswith(raw_line, '\r') ? chop(raw_line) : raw_line
        if isempty(strip(cleaned))
            continue
        end
        header_line = cleaned
        found_header = true
        break
    end
    found_header || return (String[], Vector{Any}[])

    # Strip UTF-8 BOM if present on header line
    if startswith(header_line, '\ufeff')
        header_line = SubString(header_line, nextind(header_line, firstindex(header_line)))
    end

    delim = _detect_delim(header_line, default_delim)
    raw_headers = delim == '\t' ? _split_tsv_line(header_line) : _split_csv_line(header_line)
    headers = String[strip(h) for h in raw_headers]
    ncols = length(headers)

    rows = Vector{Any}[]
    for raw_line in eachline(io)
        if max_rows !== nothing && length(rows) >= max_rows
            break
        end
        cleaned = endswith(raw_line, '\r') ? chop(raw_line) : raw_line
        isempty(strip(cleaned)) && continue
        fields = delim == '\t' ? _split_tsv_line(cleaned) : _split_csv_line(cleaned)
        row = Vector{Any}(undef, ncols)
        n_f = length(fields)
        for j in 1:ncols
            row[j] = j <= n_f ? fields[j] : ""
        end
        push!(rows, row)
    end
    return headers, rows
end

function _read_tabular_source(
        src;
        default_delim::Union{Nothing, Char} = nothing,
        max_rows::Union{Nothing, Int} = nothing,
    )::Tuple{Vector{String}, Vector{Vector{Any}}}
    if max_rows !== nothing && max_rows < 0
        throw(KGValidationError("max_rows must be >= 0 or nothing, got $(max_rows)"))
    end
    if src isa AbstractString
        path = String(src)
        isfile(path) || throw(KGValidationError("Input file does not exist: $(path)"))
        return open(path, "r") do io
            return _parse_delimited_io(io; default_delim = default_delim, max_rows = max_rows)
        end
    elseif src isa IO
        return _parse_delimited_io(src; default_delim = default_delim, max_rows = max_rows)
    elseif Tables.istable(src)
        sch = Tables.schema(src)
        headers = String[]
        col_syms = Symbol[]
        if sch !== nothing
            for nm in sch.names
                push!(col_syms, Symbol(nm))
                push!(headers, String(nm))
            end
        end
        rows = Vector{Any}[]
        for r in Tables.rows(src)
            if max_rows !== nothing && length(rows) >= max_rows
                break
            end
            if isempty(col_syms)
                for nm in Tables.columnnames(r)
                    push!(col_syms, Symbol(nm))
                    push!(headers, String(nm))
                end
            end
            vals = Vector{Any}(undef, length(col_syms))
            for (j, cs) in enumerate(col_syms)
                vals[j] = Tables.getcolumn(r, cs)
            end
            push!(rows, vals)
        end
        return headers, rows
    else
        throw(
            KGValidationError(
                "Expected a file path (AbstractString), IO stream, or Tables.jl-compatible table; got $(typeof(src))",
            ),
        )
    end
end

# ─── Identifier, Biolink CURIE, and Scalar Helpers ───────────────────────────

function _is_empty_cell(val)::Bool
    val === nothing && return true
    val === missing && return true
    if val isa AbstractString
        return isempty(strip(val))
    elseif val isa AbstractVector
        return isempty(val)
    end
    return false
end

function _cell_to_string(val)::String
    _is_empty_cell(val) && return ""
    return strip(string(val))
end

function _split_pipe_list(val)::Vector{String}
    _is_empty_cell(val) && return String[]
    if val isa AbstractVector
        out = String[]
        for item in val
            s = _cell_to_string(item)
            isempty(s) || push!(out, s)
        end
        return out
    end
    raw = string(val)
    out = String[]
    for part in split(raw, '|')
        s = strip(part)
        isempty(s) || push!(out, String(s))
    end
    return out
end

function _parse_typed_extra_value(val)
    _is_empty_cell(val) && return nothing
    if val isa Bool || val isa Integer || val isa AbstractFloat || val isa Symbol
        return val
    elseif val isa AbstractVector
        return String[strip(string(x)) for x in val if !_is_empty_cell(x)]
    end
    s = strip(String(string(val)))
    isempty(s) && return nothing
    if occursin('|', s)
        return _split_pipe_list(s)
    end
    low = lowercase(s)
    if low == "true"
        return true
    elseif low == "false"
        return false
    end
    # Avoid parsing leading-zero codes (e.g. "00123") as integers.
    if !(length(s) > 1 && first(s) == '0' && isdigit(s[nextind(s, 1)]))
        iv = tryparse(Int, s)
        iv !== nothing && return iv
    end
    fv = tryparse(Float64, s)
    if fv !== nothing && isfinite(fv)
        return fv
    end
    return s
end

function _normalize_external_id(raw::AbstractString)::Symbol
    s = strip(raw)
    io = IOBuffer()
    prev_us = false
    for c in lowercase(s)
        if ('a' <= c <= 'z') || ('0' <= c <= '9')
            write(io, c)
            prev_us = false
        else
            if !prev_us && io.size > 0
                write(io, '_')
                prev_us = true
            end
        end
    end
    out = rstrip(String(take!(io)), '_')
    isempty(out) && return :entity
    if isdigit(first(out))
        out = "e_" * out
    end
    return Symbol(out)
end

function _strip_curie_prefix(curie::AbstractString)::String
    s = strip(curie)
    idx = findfirst(':', s)
    if idx !== nothing && !startswith(s, "http://") && !startswith(s, "https://")
        return String(strip(SubString(s, nextind(s, idx))))
    end
    return String(s)
end

function _normalize_biolink_kind(categories::Vector{String})::Symbol
    isempty(categories) && return :named_thing
    primary = _strip_curie_prefix(categories[1])
    isempty(primary) && return :named_thing
    return _camel_to_snake(Symbol(primary))
end

function _normalize_biolink_predicate(raw_pred::AbstractString)::Symbol
    s = strip(raw_pred)
    isempty(s) && return :related_to
    local_part = _strip_curie_prefix(s)
    isempty(local_part) && return :related_to
    return _camel_to_snake(Symbol(local_part))
end

function _snake_to_pascal(sym::Symbol)::String
    parts = split(String(sym), '_'; keepempty = false)
    isempty(parts) && return "NamedThing"
    io = IOBuffer()
    for p in parts
        if isempty(p)
            continue
        end
        first_c = uppercase(first(p))
        rest = length(p) > 1 ? SubString(p, nextind(p, firstindex(p))) : ""
        write(io, first_c, rest)
    end
    return String(take!(io))
end

function _snake_to_camel(sym::Symbol)::String
    parts = split(String(sym), '_'; keepempty = false)
    isempty(parts) && return "interactsWith"
    io = IOBuffer()
    for (idx, p) in enumerate(parts)
        if idx == 1
            write(io, lowercase(p))
        else
            first_c = uppercase(first(p))
            rest = length(p) > 1 ? SubString(p, nextind(p, firstindex(p))) : ""
            write(io, first_c, lowercase(rest))
        end
    end
    return String(take!(io))
end

function _format_tsv_value(val)::String
    _is_empty_cell(val) && return ""
    if val isa AbstractVector
        return join(String[_escape_tsv_field(string(x)) for x in val if !_is_empty_cell(x)], "|")
    elseif val isa Bool
        return val ? "true" : "false"
    else
        return _escape_tsv_field(string(val))
    end
end

function _build_dynamic_schema(
        name::Symbol,
        g::EcoKnowledgeGraph,
        base_iri::AbstractString,
    )::EcoSchema
    e_specs = EntitySpec[
        EntitySpec(k; description = "Imported entity class :$(k)") for k in sort!(collect(keys(g.by_kind)))
    ]
    rel_names = Set{Symbol}()
    for e in g.edges
        push!(rel_names, e.relation)
    end
    r_specs = RelationSpec[
        RelationSpec(r, :Any, :Any; description = "Imported relation :$(r)") for r in sort!(collect(rel_names))
    ]
    return EcoSchema(
        Symbol(name, :_schema),
        e_specs,
        r_specs,
        PropertySpec[];
        base_iri = base_iri,
    )
end

# ─── Biolink KGX Importer & Exporter ─────────────────────────────────────────

function _extract_doi_from_strings(items::Vector{String})::String
    for raw in items
        s = strip(raw)
        isempty(s) && continue
        low = lowercase(s)
        if startswith(low, "doi:")
            return String(strip(SubString(s, nextind(s, 4))))
        elseif startswith(low, "https://doi.org/")
            return String(strip(SubString(s, nextind(s, 16))))
        elseif startswith(low, "http://doi.org/")
            return String(strip(SubString(s, nextind(s, 15))))
        elseif startswith(s, "10.") && occursin('/', s)
            return String(s)
        end
    end
    return ""
end

function _parse_optional_grade(raw::AbstractString)::Union{Nothing, Symbol}
    s = lowercase(strip(raw))
    isempty(s) && return nothing
    sym = Symbol(s)
    return sym in VALID_EVIDENCE_GRADES ? sym : nothing
end

function _parse_optional_axis(raw::AbstractString)::Symbol
    s = lowercase(strip(raw))
    isempty(s) && return :epistemic
    sym = Symbol(s)
    return sym in VALID_UNCERTAINTY_AXES ? sym : :epistemic
end

function _parse_optional_gap_class(raw::AbstractString)::Union{Nothing, Symbol}
    s = lowercase(strip(raw))
    isempty(s) && return nothing
    sym = Symbol(s)
    return sym in VALID_GAP_CLASSES ? sym : nothing
end

function _kgx_knowledge_level_to_grade(
        kl::AbstractString,
        has_pubs::Bool,
        has_source::Bool,
    )::Tuple{Symbol, Union{Nothing, Symbol}}
    low = lowercase(strip(kl))
    if low == "knowledge_assertion" || low == "observation"
        return (:empirical, nothing)
    elseif low == "statistical_association" || low == "meta_analysis"
        return (:meta_analysis, nothing)
    elseif low == "prediction" || low == "logical_entailment"
        return (:proxy_taxon, nothing)
    elseif low == "not_provided"
        return (:knowledge_gap, :observational_proxy)
    elseif isempty(low)
        has_pubs && return (:empirical, nothing)
        has_source && return (:meta_analysis, nothing)
        return (:knowledge_gap, :observational_proxy)
    else
        return (:expert_elicitation, nothing)
    end
end

const _KGX_STANDARD_NODE_COLS = Set{String}(
    [
        "id",
        "category",
        "name",
        "description",
        "provided_by",
        "xref",
        "same_as",
        "ecorecipes_evidence_grade",
        "ecorecipes_uncertainty_axis",
        "ecorecipes_gap_class",
        "ecorecipes_citation_key",
        "ecorecipes_doi",
        "ecorecipes_source",
        "ecorecipes_note",
    ]
)

const _KGX_STANDARD_EDGE_COLS = Set{String}(
    [
        "subject",
        "predicate",
        "object",
        "relation",
        "primary_knowledge_source",
        "knowledge_source",
        "aggregator_knowledge_source",
        "publications",
        "knowledge_level",
        "agent_type",
        "ecorecipes_evidence_grade",
        "ecorecipes_uncertainty_axis",
        "ecorecipes_gap_class",
        "ecorecipes_citation_key",
        "ecorecipes_doi",
        "ecorecipes_source",
        "ecorecipes_note",
    ]
)

const _KGX_EXPORT_NODE_SKIP_PROPS = Set{Symbol}(
    [
        :original_id,
        :biolink_categories,
        :description,
        :provided_by,
        :xref,
        :same_as,
    ]
)

const _KGX_EXPORT_EDGE_SKIP_PROPS = Set{Symbol}(
    [
        :biolink_predicate,
        :relation,
        :primary_knowledge_source,
        :knowledge_source,
        :aggregator_knowledge_source,
        :publications,
        :knowledge_level,
        :agent_type,
    ]
)

"""
    import_kgx(nodes_src, edges_src;
               name::Symbol = :kgx_graph,
               base_iri::AbstractString = "https://w3id.org/biolink/vocab/",
               include_provenance::Bool = true,
               strict_nodes::Bool = false,
               max_rows::Union{Nothing, Int} = nothing) -> EcoKnowledgeGraph

Parse a Biolink KGX (KG-Hub / KG-Microbe; Caufield et al. 2023,
`10.1093/bioinformatics/btad418`) node table `nodes_src` and edge table `edges_src` into a
typed [`EcoKnowledgeGraph`](@ref) using pure Julia with zero external CSV/DataFrames
dependencies.

Both `nodes_src` and `edges_src` may independently be a file path (`AbstractString`), an
`IO` stream (such as `IOBuffer`), or any `Tables.jl`-compatible table.

# Behaviour
- **Nodes:** Normalises pipe-delimited `category` Biolink CURIEs (e.g.
  `biolink:OrganismTaxon|biolink:NamedThing`) to a snake_case primary `kind` (e.g.
  `:organism_taxon`), preserving the full `:biolink_categories::Vector{String}` and
  `:original_id::String`. Stores `name` as the entity label, parses `description`,
  `provided_by`, `xref`, and `same_as`, and retains all additional columns as typed
  properties (`Int`, `Float64`, `Bool`, `Vector{String}`, or `String`).
- **Edges:** Normalises `predicate` CURIEs (e.g. `biolink:inhibits` -> `:inhibits`,
  `biolink:interacts_with` -> `:interacts_with`), preserving `:biolink_predicate`,
  OBO RO `:relation`, `primary_knowledge_source`, `knowledge_source`, `publications`,
  `knowledge_level`, `agent_type`, and extra attributes.
- **Missing nodes:** When an edge references a node absent from `nodes_src`, `strict_nodes = false`
  creates a `:synthesised_entity` with `:synthesised => true`; `strict_nodes = true` throws
  [`KGValidationError`](@ref).
- **Provenance:** When `include_provenance = true`, attaches per-entry
  [`EntryProvenance`](@ref) to every imported entity and edge (mapping KGX
  `knowledge_level` values such as `knowledge_assertion`, `observation`, `prediction`,
  `logical_entailment`, and `not_provided` onto `ModelProvenance.VALID_EVIDENCE_GRADES`, or
  restoring explicit `ecorecipes_evidence_grade` / `ecorecipes_gap_class` /
  `ecorecipes_citation_key` / `ecorecipes_doi` round-trip columns) AND attaches a
  `ModelProvenance.EvidenceLedger` populated from `provided_by`,
  `primary_knowledge_source`, `knowledge_source`, and `publications`.
"""
function import_kgx(
        nodes_src,
        edges_src;
        name::Symbol = :kgx_graph,
        base_iri::AbstractString = "https://w3id.org/biolink/vocab/",
        include_provenance::Bool = true,
        strict_nodes::Bool = false,
        max_rows::Union{Nothing, Int} = nothing,
    )::EcoKnowledgeGraph
    n_headers, n_rows = _read_tabular_source(nodes_src; default_delim = nothing, max_rows = max_rows)
    e_headers, e_rows = _read_tabular_source(edges_src; default_delim = nothing, max_rows = max_rows)

    n_col = Dict{String, Int}(lowercase(h) => i for (i, h) in enumerate(n_headers))
    e_col = Dict{String, Int}(lowercase(h) => i for (i, h) in enumerate(e_headers))

    haskey(n_col, "id") ||
        throw(KGValidationError("KGX nodes table is missing required column `id`"))
    for req in ("subject", "predicate", "object")
        haskey(e_col, req) ||
            throw(KGValidationError("KGX edges table is missing required column `$(req)`"))
    end

    g = EcoKnowledgeGraph(name)
    raw_to_sym = Dict{String, Symbol}()
    prov_sources = Set{String}()

    id_idx = n_col["id"]
    cat_idx = get(n_col, "category", 0)
    name_idx = get(n_col, "name", 0)
    desc_idx = get(n_col, "description", 0)
    pby_idx = get(n_col, "provided_by", 0)
    xref_idx = get(n_col, "xref", 0)
    same_idx = get(n_col, "same_as", 0)
    n_eg_idx = get(n_col, "ecorecipes_evidence_grade", 0)
    n_ua_idx = get(n_col, "ecorecipes_uncertainty_axis", 0)
    n_gc_idx = get(n_col, "ecorecipes_gap_class", 0)
    n_ck_idx = get(n_col, "ecorecipes_citation_key", 0)
    n_doi_idx = get(n_col, "ecorecipes_doi", 0)
    n_src_idx = get(n_col, "ecorecipes_source", 0)
    n_note_idx = get(n_col, "ecorecipes_note", 0)

    extra_node_cols = Tuple{Int, Symbol}[]
    for (idx, h) in enumerate(n_headers)
        lh = lowercase(h)
        lh in _KGX_STANDARD_NODE_COLS && continue
        isempty(lh) && continue
        push!(extra_node_cols, (idx, _camel_to_snake(Symbol(h))))
    end

    for (r_num, row) in enumerate(n_rows)
        raw_id = _cell_to_string(row[id_idx])
        isempty(raw_id) &&
            throw(KGValidationError("KGX nodes row $(r_num) has empty `id`"))
        sym_id = _normalize_external_id(raw_id)
        raw_to_sym[raw_id] = sym_id

        cats = cat_idx > 0 ? _split_pipe_list(row[cat_idx]) : String[]
        kind = _normalize_biolink_kind(cats)
        lbl = name_idx > 0 ? _cell_to_string(row[name_idx]) : ""
        isempty(lbl) && (lbl = raw_id)

        props = Dict{Symbol, Any}(:original_id => raw_id)
        if !isempty(cats)
            props[:biolink_categories] = cats
        end
        if desc_idx > 0
            d = _cell_to_string(row[desc_idx])
            isempty(d) || (props[:description] = d)
        end
        pby_list = String[]
        if pby_idx > 0
            pby_list = _split_pipe_list(row[pby_idx])
            if length(pby_list) == 1
                props[:provided_by] = pby_list[1]
                push!(prov_sources, pby_list[1])
            elseif length(pby_list) > 1
                props[:provided_by] = pby_list
                for s in pby_list
                    push!(prov_sources, s)
                end
            end
        end
        if xref_idx > 0
            xr = _split_pipe_list(row[xref_idx])
            isempty(xr) || (props[:xref] = xr)
        end
        if same_idx > 0
            sa = _split_pipe_list(row[same_idx])
            isempty(sa) || (props[:same_as] = sa)
        end
        for (cidx, psym) in extra_node_cols
            pval = _parse_typed_extra_value(row[cidx])
            pval === nothing || (props[psym] = pval)
        end

        node_prov::Union{Nothing, EntryProvenance} = nothing
        if include_provenance
            exp_grade = n_eg_idx > 0 ? _parse_optional_grade(_cell_to_string(row[n_eg_idx])) :
                nothing
            if exp_grade !== nothing
                axis = n_ua_idx > 0 ? _parse_optional_axis(_cell_to_string(row[n_ua_idx])) :
                    :epistemic
                gcls = n_gc_idx > 0 ?
                    _parse_optional_gap_class(_cell_to_string(row[n_gc_idx])) : nothing
                ckey = n_ck_idx > 0 ? _cell_to_string(row[n_ck_idx]) : ""
                isempty(ckey) && !isempty(pby_list) && (ckey = pby_list[1])
                doi_s = n_doi_idx > 0 ? _cell_to_string(row[n_doi_idx]) : ""
                isempty(doi_s) && (doi_s = _extract_doi_from_strings(pby_list))
                src_s = n_src_idx > 0 ? _cell_to_string(row[n_src_idx]) : ""
                isempty(src_s) && !isempty(pby_list) && (src_s = join(pby_list, "; "))
                note_s = n_note_idx > 0 ? _cell_to_string(row[n_note_idx]) : ""
                node_prov = EntryProvenance(;
                    grade = exp_grade,
                    uncertainty_axis = axis,
                    gap_class = gcls,
                    citation_key = ckey,
                    doi = doi_s,
                    source = src_s,
                    note = note_s,
                )
            elseif !isempty(pby_list)
                node_prov = EntryProvenance(;
                    grade = :empirical,
                    uncertainty_axis = :epistemic,
                    citation_key = pby_list[1],
                    doi = _extract_doi_from_strings(pby_list),
                    source = join(pby_list, "; "),
                    note = "Imported from Biolink KGX node table",
                )
            else
                node_prov = EntryProvenance(;
                    grade = :knowledge_gap,
                    uncertainty_axis = :epistemic,
                    gap_class = :observational_proxy,
                    citation_key = "KGXUnattributedNode",
                    doi = "",
                    source = "Biolink KGX node table",
                    note = "KGX node lacks provided_by provenance metadata",
                )
            end
        end

        add_entity!(g, sym_id, kind; label = lbl, properties = props, provenance = node_prov)
    end

    subj_idx = e_col["subject"]
    pred_idx = e_col["predicate"]
    obj_idx = e_col["object"]
    rel_idx = get(e_col, "relation", 0)
    pks_idx = get(e_col, "primary_knowledge_source", 0)
    ks_idx = get(e_col, "knowledge_source", 0)
    aks_idx = get(e_col, "aggregator_knowledge_source", 0)
    pub_idx = get(e_col, "publications", 0)
    kl_idx = get(e_col, "knowledge_level", 0)
    at_idx = get(e_col, "agent_type", 0)
    e_eg_idx = get(e_col, "ecorecipes_evidence_grade", 0)
    e_ua_idx = get(e_col, "ecorecipes_uncertainty_axis", 0)
    e_gc_idx = get(e_col, "ecorecipes_gap_class", 0)
    e_ck_idx = get(e_col, "ecorecipes_citation_key", 0)
    e_doi_idx = get(e_col, "ecorecipes_doi", 0)
    e_src_idx = get(e_col, "ecorecipes_source", 0)
    e_note_idx = get(e_col, "ecorecipes_note", 0)

    extra_edge_cols = Tuple{Int, Symbol}[]
    for (idx, h) in enumerate(e_headers)
        lh = lowercase(h)
        lh in _KGX_STANDARD_EDGE_COLS && continue
        isempty(lh) && continue
        push!(extra_edge_cols, (idx, _camel_to_snake(Symbol(h))))
    end

    synth_prov = include_provenance ? EntryProvenance(;
            grade = :knowledge_gap,
            uncertainty_axis = :epistemic,
            gap_class = :structural,
            citation_key = "KGXSynthesisedNode",
            doi = "",
            source = "KGX edge reference (undeclared node)",
            note = "Synthesised placeholder node absent from KGX nodes table",
        ) : nothing

    for (r_num, row) in enumerate(e_rows)
        raw_s = _cell_to_string(row[subj_idx])
        raw_p = _cell_to_string(row[pred_idx])
        raw_o = _cell_to_string(row[obj_idx])
        if isempty(raw_s) || isempty(raw_p) || isempty(raw_o)
            throw(
                KGValidationError(
                    "KGX edges row $(r_num) requires non-empty `subject`, `predicate`, and `object`",
                ),
            )
        end

        s_sym = get(raw_to_sym, raw_s, _normalize_external_id(raw_s))
        if !has_entity(g, s_sym)
            strict_nodes && throw(
                KGValidationError(
                    "KGX edges row $(r_num) references undeclared subject `$(raw_s)` (strict_nodes = true)",
                ),
            )
            add_entity!(
                g,
                s_sym,
                :synthesised_entity;
                label = raw_s,
                properties = Dict{Symbol, Any}(:original_id => raw_s, :synthesised => true),
                provenance = synth_prov,
            )
            raw_to_sym[raw_s] = s_sym
        end

        o_sym = get(raw_to_sym, raw_o, _normalize_external_id(raw_o))
        if !has_entity(g, o_sym)
            strict_nodes && throw(
                KGValidationError(
                    "KGX edges row $(r_num) references undeclared object `$(raw_o)` (strict_nodes = true)",
                ),
            )
            add_entity!(
                g,
                o_sym,
                :synthesised_entity;
                label = raw_o,
                properties = Dict{Symbol, Any}(:original_id => raw_o, :synthesised => true),
                provenance = synth_prov,
            )
            raw_to_sym[raw_o] = o_sym
        end

        rel_sym = _normalize_biolink_predicate(raw_p)
        eprops = Dict{Symbol, Any}(:biolink_predicate => raw_p)

        if rel_idx > 0
            rval = _cell_to_string(row[rel_idx])
            isempty(rval) || (eprops[:relation] = rval)
        end
        pks = ""
        if pks_idx > 0
            pks = _cell_to_string(row[pks_idx])
            if !isempty(pks)
                eprops[:primary_knowledge_source] = pks
                push!(prov_sources, pks)
            end
        end
        ks_list = String[]
        if ks_idx > 0
            ks_list = _split_pipe_list(row[ks_idx])
            if length(ks_list) == 1
                eprops[:knowledge_source] = ks_list[1]
                push!(prov_sources, ks_list[1])
            elseif length(ks_list) > 1
                eprops[:knowledge_source] = ks_list
                for s in ks_list
                    push!(prov_sources, s)
                end
            end
        end
        if aks_idx > 0
            aks_list = _split_pipe_list(row[aks_idx])
            if !isempty(aks_list)
                eprops[:aggregator_knowledge_source] = aks_list
                for s in aks_list
                    push!(prov_sources, s)
                end
            end
        end
        pubs = String[]
        if pub_idx > 0
            pubs = _split_pipe_list(row[pub_idx])
            if !isempty(pubs)
                eprops[:publications] = pubs
                for p in pubs
                    push!(prov_sources, p)
                end
            end
        end
        kl = ""
        if kl_idx > 0
            kl = _cell_to_string(row[kl_idx])
            isempty(kl) || (eprops[:knowledge_level] = kl)
        end
        if at_idx > 0
            at = _cell_to_string(row[at_idx])
            isempty(at) || (eprops[:agent_type] = at)
        end
        for (cidx, psym) in extra_edge_cols
            pval = _parse_typed_extra_value(row[cidx])
            pval === nothing || (eprops[psym] = pval)
        end

        edge_prov::Union{Nothing, EntryProvenance} = nothing
        if include_provenance
            exp_grade = e_eg_idx > 0 ? _parse_optional_grade(_cell_to_string(row[e_eg_idx])) :
                nothing
            if exp_grade !== nothing
                axis = e_ua_idx > 0 ? _parse_optional_axis(_cell_to_string(row[e_ua_idx])) :
                    :epistemic
                gcls = e_gc_idx > 0 ?
                    _parse_optional_gap_class(_cell_to_string(row[e_gc_idx])) : nothing
                ckey = e_ck_idx > 0 ? _cell_to_string(row[e_ck_idx]) : ""
                if isempty(ckey)
                    ckey = !isempty(pubs) ? pubs[1] :
                        (!isempty(pks) ? pks : (!isempty(ks_list) ? ks_list[1] : ""))
                end
                doi_s = e_doi_idx > 0 ? _cell_to_string(row[e_doi_idx]) : ""
                isempty(doi_s) && (doi_s = _extract_doi_from_strings(pubs))
                src_s = e_src_idx > 0 ? _cell_to_string(row[e_src_idx]) : ""
                if isempty(src_s)
                    src_s = !isempty(pks) ? pks :
                        (!isempty(ks_list) ? join(ks_list, "; ") : "Biolink KGX edge table")
                end
                note_s = e_note_idx > 0 ? _cell_to_string(row[e_note_idx]) : ""
                edge_prov = EntryProvenance(;
                    grade = exp_grade,
                    uncertainty_axis = axis,
                    gap_class = gcls,
                    citation_key = ckey,
                    doi = doi_s,
                    source = src_s,
                    note = note_s,
                )
            else
                gr, gcls = _kgx_knowledge_level_to_grade(
                    kl,
                    !isempty(pubs),
                    !isempty(pks) || !isempty(ks_list),
                )
                doi_s = _extract_doi_from_strings(pubs)
                ckey = !isempty(pubs) ? pubs[1] :
                    (!isempty(pks) ? pks : (!isempty(ks_list) ? ks_list[1] : "KGXUnattributedEdge"))
                src_s = !isempty(pks) ? pks :
                    (!isempty(ks_list) ? join(ks_list, "; ") : "Biolink KGX edge table")
                note_s = isempty(kl) ? "Imported from Biolink KGX edge table" :
                    "Imported from Biolink KGX (knowledge_level=$(kl))"
                edge_prov = EntryProvenance(;
                    grade = gr,
                    uncertainty_axis = :epistemic,
                    gap_class = gcls,
                    citation_key = ckey,
                    doi = doi_s,
                    source = src_s,
                    note = note_s,
                )
            end
        end

        add_relation!(g, s_sym, rel_sym, o_sym; properties = eprops, provenance = edge_prov)
    end

    g.schema = _build_dynamic_schema(name, g, base_iri)

    if include_provenance
        cites = sort!(collect(prov_sources))
        if !("10.1093/bioinformatics/btad418" in cites)
            push!(cites, "10.1093/bioinformatics/btad418")
        end
        g.evidence_ledger = EvidenceLedger(
            name;
            title = "Biolink KGX knowledge graph: $(name)",
            system = "Biolink KGX open interchange ($(length(g.entity_order)) nodes, $(length(g.edges)) edges)",
            parameters = LiteratureParameter[],
            knowledge_gaps = KnowledgeGap[],
            key_citations = cites,
        )
    end

    return g
end

function _kgx_category_string(ent::EcoEntity)::String
    cats_val = get(ent.properties, :biolink_categories, nothing)
    if cats_val isa AbstractVector && !isempty(cats_val)
        io = IOBuffer()
        first_item = true
        for c in cats_val
            first_item || write(io, '|')
            write(io, string(c))
            first_item = false
        end
        return String(take!(io))
    elseif cats_val isa AbstractString && !isempty(strip(cats_val))
        return String(strip(cats_val))
    end
    return "biolink:" * _snake_to_pascal(ent.kind)
end

"""
    export_kgx(g::EcoKnowledgeGraph;
               source_name::AbstractString = String(g.name))
        -> NamedTuple{(:nodes, :edges), Tuple{String, String}}

Serialize `g` into Biolink KGX-compliant `nodes.tsv` and `edges.tsv` strings with proper
tab/newline escaping and pipe-delimited multi-value columns, supporting lossless
round-trip ingestion via [`import_kgx`](@ref).
"""
function export_kgx(
        g::EcoKnowledgeGraph;
        source_name::AbstractString = String(g.name),
    )::NamedTuple{(:nodes, :edges), Tuple{String, String}}
    src_str = String(source_name)

    has_node_prov = any(id -> g.entities[id].provenance !== nothing, g.entity_order)
    extra_node_props = Set{Symbol}()
    for id in g.entity_order
        ent = g.entities[id]
        for k in keys(ent.properties)
            k in _KGX_EXPORT_NODE_SKIP_PROPS || push!(extra_node_props, k)
        end
    end
    sorted_node_extras = sort!(collect(extra_node_props))

    node_prov_cols = has_node_prov ?
        String[
            "ecorecipes_evidence_grade",
            "ecorecipes_uncertainty_axis",
            "ecorecipes_gap_class",
            "ecorecipes_citation_key",
            "ecorecipes_doi",
            "ecorecipes_source",
            "ecorecipes_note",
        ] : String[]
    node_cols = vcat(
        String["id", "category", "name", "description", "provided_by", "xref", "same_as"],
        node_prov_cols,
        String[String(k) for k in sorted_node_extras],
    )
    nodes_io = IOBuffer()
    println(nodes_io, join(node_cols, '\t'))
    for id in g.entity_order
        ent = g.entities[id]
        orig_id = string(get(ent.properties, :original_id, String(ent.id)))
        cat_str = _kgx_category_string(ent)
        pby_val = get(ent.properties, :provided_by, src_str)
        fields = String[
            _escape_tsv_field(orig_id),
            _escape_tsv_field(cat_str),
            _escape_tsv_field(ent.label),
            _format_tsv_value(get(ent.properties, :description, "")),
            _format_tsv_value(pby_val),
            _format_tsv_value(get(ent.properties, :xref, "")),
            _format_tsv_value(get(ent.properties, :same_as, "")),
        ]
        if has_node_prov
            p = ent.provenance
            if p === nothing
                append!(fields, String["", "", "", "", "", "", ""])
            else
                push!(fields, _escape_tsv_field(String(p.grade)))
                push!(fields, _escape_tsv_field(String(p.uncertainty_axis)))
                push!(
                    fields,
                    p.gap_class === nothing ? "" : _escape_tsv_field(String(p.gap_class)),
                )
                push!(fields, _escape_tsv_field(p.citation_key))
                push!(fields, _escape_tsv_field(p.doi))
                push!(fields, _escape_tsv_field(p.source))
                push!(fields, _escape_tsv_field(p.note))
            end
        end
        for k in sorted_node_extras
            push!(fields, _format_tsv_value(get(ent.properties, k, "")))
        end
        println(nodes_io, join(fields, '\t'))
    end

    has_edge_prov = any(e -> e.provenance !== nothing, g.edges)
    extra_edge_props = Set{Symbol}()
    for e in g.edges
        for k in keys(e.properties)
            k in _KGX_EXPORT_EDGE_SKIP_PROPS || push!(extra_edge_props, k)
        end
    end
    sorted_edge_extras = sort!(collect(extra_edge_props))

    edge_prov_cols = has_edge_prov ?
        String[
            "ecorecipes_evidence_grade",
            "ecorecipes_uncertainty_axis",
            "ecorecipes_gap_class",
            "ecorecipes_citation_key",
            "ecorecipes_doi",
            "ecorecipes_source",
            "ecorecipes_note",
        ] : String[]
    edge_cols = vcat(
        String[
            "subject",
            "predicate",
            "object",
            "relation",
            "primary_knowledge_source",
            "knowledge_source",
            "aggregator_knowledge_source",
            "publications",
            "knowledge_level",
            "agent_type",
        ],
        edge_prov_cols,
        String[String(k) for k in sorted_edge_extras],
    )
    edges_io = IOBuffer()
    println(edges_io, join(edge_cols, '\t'))
    for e in g.edges
        s_ent = g.entities[e.subject]
        o_ent = g.entities[e.object]
        s_id = string(get(s_ent.properties, :original_id, String(s_ent.id)))
        o_id = string(get(o_ent.properties, :original_id, String(o_ent.id)))
        pred = string(get(e.properties, :biolink_predicate, "biolink:" * String(e.relation)))
        pks = get(e.properties, :primary_knowledge_source, src_str)
        pubs_val = get(e.properties, :publications, nothing)
        if pubs_val === nothing && e.provenance !== nothing && !isempty(e.provenance.doi)
            pubs_val = "DOI:" * e.provenance.doi
        end
        fields = String[
            _escape_tsv_field(s_id),
            _escape_tsv_field(pred),
            _escape_tsv_field(o_id),
            _format_tsv_value(get(e.properties, :relation, "")),
            _format_tsv_value(pks),
            _format_tsv_value(get(e.properties, :knowledge_source, "")),
            _format_tsv_value(get(e.properties, :aggregator_knowledge_source, "")),
            _format_tsv_value(pubs_val === nothing ? "" : pubs_val),
            _format_tsv_value(get(e.properties, :knowledge_level, "")),
            _format_tsv_value(get(e.properties, :agent_type, "")),
        ]
        if has_edge_prov
            p = e.provenance
            if p === nothing
                append!(fields, String["", "", "", "", "", "", ""])
            else
                push!(fields, _escape_tsv_field(String(p.grade)))
                push!(fields, _escape_tsv_field(String(p.uncertainty_axis)))
                push!(
                    fields,
                    p.gap_class === nothing ? "" : _escape_tsv_field(String(p.gap_class)),
                )
                push!(fields, _escape_tsv_field(p.citation_key))
                push!(fields, _escape_tsv_field(p.doi))
                push!(fields, _escape_tsv_field(p.source))
                push!(fields, _escape_tsv_field(p.note))
            end
        end
        for k in sorted_edge_extras
            push!(fields, _format_tsv_value(get(e.properties, k, "")))
        end
        println(edges_io, join(fields, '\t'))
    end

    return (nodes = String(take!(nodes_io)), edges = String(take!(edges_io)))
end

# ─── GloBI Importer & Exporter ───────────────────────────────────────────────

const _GLOBI_RO_MAP = Dict{Symbol, Tuple{String, String}}(
    :interacts_with => ("interactsWith", "http://purl.obolibrary.org/obo/RO_0002437"),
    :eats => ("eats", "http://purl.obolibrary.org/obo/RO_0002470"),
    :feeds_on => ("feedsOn", "http://purl.obolibrary.org/obo/RO_0002470"),
    :preys_on => ("preysOn", "http://purl.obolibrary.org/obo/RO_0002439"),
    :pollinates => ("pollinates", "http://purl.obolibrary.org/obo/RO_0002455"),
    :visits_flowers_of => ("visitsFlowersOf", "http://purl.obolibrary.org/obo/RO_0002622"),
    :visits_flower => ("visitsFlower", "http://purl.obolibrary.org/obo/RO_0002622"),
    :pathogen_of => ("pathogenOf", "http://purl.obolibrary.org/obo/RO_0002556"),
    :affects => ("affects", "http://purl.obolibrary.org/obo/RO_0002556"),
    :affects_tree => ("affectsTree", "http://purl.obolibrary.org/obo/RO_0002556"),
    :has_host => ("hasHost", "http://purl.obolibrary.org/obo/RO_0002454"),
    :host_of => ("hostOf", "http://purl.obolibrary.org/obo/RO_0002453"),
    :parasite_of => ("parasiteOf", "http://purl.obolibrary.org/obo/RO_0002444"),
    :symbiont_of => ("symbiontOf", "http://purl.obolibrary.org/obo/RO_0002440"),
    :mutualist_of => ("mutualistOf", "http://purl.obolibrary.org/obo/RO_0002442"),
    :competes_with => ("competesWith", "http://purl.obolibrary.org/obo/RO_0002437"),
    :vector_of => ("vectorOf", "http://purl.obolibrary.org/obo/RO_0002459"),
    :carries_virus => ("carriesVirus", "http://purl.obolibrary.org/obo/RO_0002459"),
    :kills => ("kills", "http://purl.obolibrary.org/obo/RO_0002626"),
    :depends_on => ("dependsOn", "http://purl.obolibrary.org/obo/RO_0002321"),
    :depends_on_oak => ("dependsOnOak", "http://purl.obolibrary.org/obo/RO_0002321"),
    :inhibits => ("inhibits", "http://purl.obolibrary.org/obo/RO_0002449"),
    :inhibits_pathogen => ("inhibitsPathogen", "http://purl.obolibrary.org/obo/RO_0002449"),
    :susceptible_to => ("susceptibleTo", "http://purl.obolibrary.org/obo/RO_0002453"),
    :susceptible_to_virus => ("susceptibleToVirus", "http://purl.obolibrary.org/obo/RO_0002453"),
)

const _GLOBI_STANDARD_COLS = Set{String}(
    [
        "sourcetaxonid",
        "sourcetaxonname",
        "sourcetaxonrank",
        "sourcetaxonpathnames",
        "interactiontypename",
        "interactiontypeid",
        "targettaxonid",
        "targettaxonname",
        "targettaxonrank",
        "targettaxonpathnames",
        "localityname",
        "decimallatitude",
        "decimallongitude",
        "eventdate",
        "referencecitation",
        "referencedoi",
        "sourcecitation",
        "sourcearchiveuri",
        "ecorecipesevidencegrade",
        "ecorecipesuncertaintyaxis",
        "ecorecipesgapclass",
        "ecorecipescitationkey",
        "ecorecipesdoi",
        "ecorecipessource",
        "ecorecipesnote",
    ]
)

function _globi_default_ro(rel::Symbol)::Tuple{String, String}
    entry = get(_GLOBI_RO_MAP, rel, nothing)
    entry !== nothing && return entry
    return (_snake_to_camel(rel), "http://purl.obolibrary.org/obo/RO_0002437")
end

function _parse_optional_float(val)::Union{Nothing, Float64}
    _is_empty_cell(val) && return nothing
    if val isa Real && !(val isa Bool)
        fv = Float64(val)
        return isfinite(fv) ? fv : nothing
    end
    s = _cell_to_string(val)
    isempty(s) && return nothing
    fv = tryparse(Float64, s)
    return (fv !== nothing && isfinite(fv)) ? fv : nothing
end

function _upsert_globi_taxon!(
        g::EcoKnowledgeGraph,
        tid_to_sym::Dict{String, Symbol},
        name_to_sym::Dict{String, Symbol},
        raw_tid::String,
        raw_name::String,
        raw_rank::String,
        raw_path::Vector{String},
        prov::Union{Nothing, EntryProvenance},
    )::Symbol
    sym_id = if !isempty(raw_tid) && haskey(tid_to_sym, raw_tid)
        tid_to_sym[raw_tid]
    elseif !isempty(raw_name) && haskey(name_to_sym, lowercase(raw_name))
        name_to_sym[lowercase(raw_name)]
    elseif !isempty(raw_tid)
        _normalize_external_id(raw_tid)
    else
        _normalize_external_id(raw_name)
    end

    isempty(raw_tid) || (tid_to_sym[raw_tid] = sym_id)
    isempty(raw_name) || (name_to_sym[lowercase(raw_name)] = sym_id)

    lbl = isempty(raw_name) ? raw_tid : raw_name
    props = Dict{Symbol, Any}()
    isempty(raw_tid) || (props[:taxon_id] = raw_tid)
    isempty(raw_name) || (props[:taxon_name] = raw_name)
    isempty(raw_rank) || (props[:taxon_rank] = raw_rank)
    isempty(raw_path) || (props[:taxon_path_names] = raw_path)

    resolved_prov = prov
    existing = get(g.entities, sym_id, nothing)
    if existing !== nothing && existing.provenance !== nothing && prov !== nothing
        # Retain stronger (lower-rank) provenance if taxon already has cited attribution.
        if _evidence_grade_rank(existing.provenance.grade) < _evidence_grade_rank(prov.grade)
            resolved_prov = existing.provenance
        end
    end

    add_entity!(g, sym_id, :Taxon; label = lbl, properties = props, provenance = resolved_prov)
    return sym_id
end

"""
    import_globi(src;
                 name::Symbol = :globi_graph,
                 include_provenance::Bool = true,
                 max_rows::Union{Nothing, Int} = nothing) -> EcoKnowledgeGraph

Parse a canonical Global Biotic Interactions (GloBI; Poelen et al. 2014,
`10.1016/j.ecoinf.2014.08.005`) TSV/CSV interaction table from a file path
(`AbstractString`), `IO` stream, or `Tables.jl`-compatible table into a typed
[`EcoKnowledgeGraph`](@ref).

# Recognised Columns
- Source/target taxa: `sourceTaxonId`, `sourceTaxonName`, `sourceTaxonRank`,
  `sourceTaxonPathNames`, `targetTaxonId`, `targetTaxonName`, `targetTaxonRank`,
  `targetTaxonPathNames` (deduplicated cleanly by taxon ID or normalised taxon name into
  `:Taxon` entities).
- Interactions: `interactionTypeName` (converted from camelCase to snake_case relation
  `Symbol`s, e.g. `visitsFlowersOf` -> `:visits_flowers_of`, `pathogenOf` ->
  `:pathogen_of`, `preysOn` -> `:preys_on`, `hasHost` -> `:has_host`, `symbiontOf` ->
  `:symbiont_of`) and `interactionTypeId` (OBO Relations Ontology URI stored under
  `:ro_uri`).
- Spatial, temporal & citation metadata: `localityName`, `decimalLatitude`,
  `decimalLongitude`, `eventDate`, `referenceCitation`, `referenceDoi`, `sourceCitation`,
  and `sourceArchiveURI` attached to edges. When `include_provenance = true`, attaches
  per-entry [`EntryProvenance`](@ref) to every imported taxon and interaction edge
  (`:empirical` when a DOI or citation is present, `:knowledge_gap` when absent, or
  losslessly restored from `ecorecipesEvidenceGrade` round-trip columns) AND populates a
  `ModelProvenance.EvidenceLedger`.
"""
function import_globi(
        src;
        name::Symbol = :globi_graph,
        include_provenance::Bool = true,
        max_rows::Union{Nothing, Int} = nothing,
    )::EcoKnowledgeGraph
    headers, rows = _read_tabular_source(src; default_delim = nothing, max_rows = max_rows)
    col_map = Dict{String, Int}(lowercase(replace(h, "_" => "")) => i for (i, h) in enumerate(headers))

    has_src = haskey(col_map, "sourcetaxonid") || haskey(col_map, "sourcetaxonname")
    has_tgt = haskey(col_map, "targettaxonid") || haskey(col_map, "targettaxonname")
    has_int = haskey(col_map, "interactiontypename")
    if !(has_src && has_tgt && has_int)
        throw(
            KGValidationError(
                "GloBI input requires source taxon (`sourceTaxonId`/`sourceTaxonName`), target taxon (`targetTaxonId`/`targetTaxonName`), and `interactionTypeName` columns",
            ),
        )
    end

    g = EcoKnowledgeGraph(name)
    tid_to_sym = Dict{String, Symbol}()
    name_to_sym = Dict{String, Symbol}()
    prov_cites = Set{String}()

    c_stid = get(col_map, "sourcetaxonid", 0)
    c_stnm = get(col_map, "sourcetaxonname", 0)
    c_strk = get(col_map, "sourcetaxonrank", 0)
    c_stpt = get(col_map, "sourcetaxonpathnames", 0)
    c_itnm = col_map["interactiontypename"]
    c_itid = get(col_map, "interactiontypeid", 0)
    c_ttid = get(col_map, "targettaxonid", 0)
    c_ttnm = get(col_map, "targettaxonname", 0)
    c_ttrk = get(col_map, "targettaxonrank", 0)
    c_ttpt = get(col_map, "targettaxonpathnames", 0)
    c_loc = get(col_map, "localityname", 0)
    c_lat = get(col_map, "decimallatitude", 0)
    c_lon = get(col_map, "decimallongitude", 0)
    c_date = get(col_map, "eventdate", 0)
    c_rcit = get(col_map, "referencecitation", 0)
    c_rdoi = get(col_map, "referencedoi", 0)
    c_scit = get(col_map, "sourcecitation", 0)
    c_suri = get(col_map, "sourcearchiveuri", 0)
    c_eg = get(col_map, "ecorecipesevidencegrade", 0)
    c_ua = get(col_map, "ecorecipesuncertaintyaxis", 0)
    c_gc = get(col_map, "ecorecipesgapclass", 0)
    c_ck = get(col_map, "ecorecipescitationkey", 0)
    c_edoi = get(col_map, "ecorecipesdoi", 0)
    c_esrc = get(col_map, "ecorecipessource", 0)
    c_enote = get(col_map, "ecorecipesnote", 0)

    extra_cols = Tuple{Int, Symbol}[]
    for (idx, h) in enumerate(headers)
        key = lowercase(replace(h, "_" => ""))
        key in _GLOBI_STANDARD_COLS && continue
        isempty(key) && continue
        push!(extra_cols, (idx, _camel_to_snake(Symbol(h))))
    end

    for (r_num, row) in enumerate(rows)
        s_tid = c_stid > 0 ? _cell_to_string(row[c_stid]) : ""
        s_nm = c_stnm > 0 ? _cell_to_string(row[c_stnm]) : ""
        t_tid = c_ttid > 0 ? _cell_to_string(row[c_ttid]) : ""
        t_nm = c_ttnm > 0 ? _cell_to_string(row[c_ttnm]) : ""
        raw_itype = _cell_to_string(row[c_itnm])

        if (isempty(s_tid) && isempty(s_nm)) || (isempty(t_tid) && isempty(t_nm)) || isempty(raw_itype)
            throw(
                KGValidationError(
                    "GloBI row $(r_num) requires non-empty source taxon, target taxon, and interactionTypeName",
                ),
            )
        end

        s_rk = c_strk > 0 ? _cell_to_string(row[c_strk]) : ""
        s_pt = c_stpt > 0 ? _split_pipe_list(row[c_stpt]) : String[]
        t_rk = c_ttrk > 0 ? _cell_to_string(row[c_ttrk]) : ""
        t_pt = c_ttpt > 0 ? _split_pipe_list(row[c_ttpt]) : String[]

        rel_sym = _camel_to_snake(Symbol(raw_itype))
        _, default_ro = _globi_default_ro(rel_sym)
        ro_uri = c_itid > 0 ? _cell_to_string(row[c_itid]) : ""
        isempty(ro_uri) && (ro_uri = default_ro)

        eprops = Dict{Symbol, Any}(
            :interaction_type_name => raw_itype,
            :ro_uri => ro_uri,
        )
        if c_loc > 0
            v = _cell_to_string(row[c_loc])
            isempty(v) || (eprops[:locality_name] = v)
        end
        if c_lat > 0
            v = _parse_optional_float(row[c_lat])
            v === nothing || (eprops[:decimal_latitude] = v)
        end
        if c_lon > 0
            v = _parse_optional_float(row[c_lon])
            v === nothing || (eprops[:decimal_longitude] = v)
        end
        if c_date > 0
            v = _cell_to_string(row[c_date])
            isempty(v) || (eprops[:event_date] = v)
        end
        ref_cit = ""
        if c_rcit > 0
            ref_cit = _cell_to_string(row[c_rcit])
            if !isempty(ref_cit)
                eprops[:reference_citation] = ref_cit
                push!(prov_cites, ref_cit)
            end
        end
        ref_doi = ""
        if c_rdoi > 0
            ref_doi = _cell_to_string(row[c_rdoi])
            if !isempty(ref_doi)
                eprops[:reference_doi] = ref_doi
                push!(prov_cites, ref_doi)
            end
        end
        src_cit = ""
        if c_scit > 0
            src_cit = _cell_to_string(row[c_scit])
            if !isempty(src_cit)
                eprops[:source_citation] = src_cit
                push!(prov_cites, src_cit)
            end
        end
        if c_suri > 0
            v = _cell_to_string(row[c_suri])
            if !isempty(v)
                eprops[:source_archive_uri] = v
                push!(prov_cites, v)
            end
        end
        for (cidx, psym) in extra_cols
            pval = _parse_typed_extra_value(row[cidx])
            pval === nothing || (eprops[psym] = pval)
        end

        row_prov::Union{Nothing, EntryProvenance} = nothing
        if include_provenance
            exp_grade = c_eg > 0 ? _parse_optional_grade(_cell_to_string(row[c_eg])) :
                nothing
            clean_doi = _extract_doi_from_strings(String[ref_doi])
            if exp_grade !== nothing
                axis = c_ua > 0 ? _parse_optional_axis(_cell_to_string(row[c_ua])) :
                    :epistemic
                gcls = c_gc > 0 ? _parse_optional_gap_class(_cell_to_string(row[c_gc])) :
                    nothing
                ckey = c_ck > 0 ? _cell_to_string(row[c_ck]) : ""
                if isempty(ckey)
                    ckey = !isempty(ref_cit) ? ref_cit :
                        (!isempty(ref_doi) ? ref_doi : src_cit)
                end
                doi_s = c_edoi > 0 ? _cell_to_string(row[c_edoi]) : ""
                isempty(doi_s) && (doi_s = clean_doi)
                src_s = c_esrc > 0 ? _cell_to_string(row[c_esrc]) : ""
                if isempty(src_s)
                    src_s = !isempty(src_cit) ? src_cit :
                        (!isempty(ref_cit) ? ref_cit : "GloBI interaction record")
                end
                note_s = c_enote > 0 ? _cell_to_string(row[c_enote]) : ""
                row_prov = EntryProvenance(;
                    grade = exp_grade,
                    uncertainty_axis = axis,
                    gap_class = gcls,
                    citation_key = ckey,
                    doi = doi_s,
                    source = src_s,
                    note = note_s,
                )
            elseif !isempty(ref_doi) || !isempty(ref_cit) || !isempty(src_cit)
                ckey = !isempty(ref_cit) ? ref_cit : (!isempty(ref_doi) ? ref_doi : src_cit)
                src_s = !isempty(src_cit) ? src_cit :
                    (!isempty(ref_cit) ? ref_cit : "GloBI interaction record")
                row_prov = EntryProvenance(;
                    grade = :empirical,
                    uncertainty_axis = :epistemic,
                    citation_key = ckey,
                    doi = clean_doi,
                    source = src_s,
                    note = "Imported from GloBI biotic interaction record with citation/DOI",
                )
            else
                row_prov = EntryProvenance(;
                    grade = :knowledge_gap,
                    uncertainty_axis = :epistemic,
                    gap_class = :observational_proxy,
                    citation_key = "GloBIUnattributed",
                    doi = "",
                    source = "GloBI interaction record (missing citation/DOI)",
                    note = "GloBI interaction lacks referenceDoi, referenceCitation, and sourceCitation",
                )
            end
        end

        s_sym = _upsert_globi_taxon!(g, tid_to_sym, name_to_sym, s_tid, s_nm, s_rk, s_pt, row_prov)
        t_sym = _upsert_globi_taxon!(g, tid_to_sym, name_to_sym, t_tid, t_nm, t_rk, t_pt, row_prov)

        existing_idx = get(g.edge_index, (s_sym, rel_sym, t_sym), 0)
        if existing_idx != 0
            old_count = Int(get(g.edges[existing_idx].properties, :observation_count, 1))
            eprops[:observation_count] = old_count + 1
        end
        add_relation!(g, s_sym, rel_sym, t_sym; properties = eprops, provenance = row_prov)
    end

    g.schema = _build_dynamic_schema(name, g, "https://globalbioticinteractions.org/terms/")

    if include_provenance
        cites = sort!(collect(prov_cites))
        if !("10.1016/j.ecoinf.2014.08.005" in cites)
            push!(cites, "10.1016/j.ecoinf.2014.08.005")
        end
        g.evidence_ledger = EvidenceLedger(
            name;
            title = "GloBI biotic interactions graph: $(name)",
            system = "Global Biotic Interactions (GloBI) TSV interchange ($(length(g.entity_order)) taxa, $(length(g.edges)) interactions)",
            parameters = LiteratureParameter[],
            knowledge_gaps = KnowledgeGap[],
            key_citations = cites,
        )
    end

    return g
end

"""
    export_globi(g::EcoKnowledgeGraph; relations = nothing) -> String

Serialize directed ecological interactions from `g` (optionally filtered to `relations`)
into a canonical Global Biotic Interactions (GloBI; Poelen et al. 2014) TSV string,
mapping ecological relations to camelCase `interactionTypeName` values and standard OBO
Relations Ontology (`RO_*`) `interactionTypeId` URIs with lossless per-entry
[`EntryProvenance`](@ref) round-trip support via [`import_globi`](@ref).
"""
function export_globi(
        g::EcoKnowledgeGraph;
        relations = nothing,
    )::String
    rel_filter = relations === nothing ? nothing : Set{Symbol}(Symbol(r) for r in relations)
    selected_edges = EcoEdge[
        e for e in g.edges if (rel_filter === nothing || e.relation in rel_filter)
    ]
    has_prov = any(e -> e.provenance !== nothing, selected_edges)

    header = String[
        "sourceTaxonId",
        "sourceTaxonName",
        "sourceTaxonRank",
        "sourceTaxonPathNames",
        "interactionTypeName",
        "interactionTypeId",
        "targetTaxonId",
        "targetTaxonName",
        "targetTaxonRank",
        "targetTaxonPathNames",
        "localityName",
        "decimalLatitude",
        "decimalLongitude",
        "eventDate",
        "referenceCitation",
        "referenceDoi",
        "sourceCitation",
        "sourceArchiveURI",
    ]
    if has_prov
        append!(
            header,
            String[
                "ecorecipesEvidenceGrade",
                "ecorecipesUncertaintyAxis",
                "ecorecipesGapClass",
                "ecorecipesCitationKey",
                "ecorecipesNote",
            ],
        )
    end
    io = IOBuffer()
    println(io, join(header, '\t'))

    for e in selected_edges
        s_ent = g.entities[e.subject]
        o_ent = g.entities[e.object]

        default_itname, default_ro = _globi_default_ro(e.relation)
        itname = string(get(e.properties, :interaction_type_name, default_itname))
        ro_uri = string(get(e.properties, :ro_uri, default_ro))

        s_tid = string(get(s_ent.properties, :taxon_id, String(s_ent.id)))
        s_tnm = string(get(s_ent.properties, :taxon_name, get(s_ent.properties, :latin_name, s_ent.label)))
        s_trk = string(get(s_ent.properties, :taxon_rank, ""))
        s_tpt = _format_tsv_value(get(s_ent.properties, :taxon_path_names, ""))

        o_tid = string(get(o_ent.properties, :taxon_id, String(o_ent.id)))
        o_tnm = string(get(o_ent.properties, :taxon_name, get(o_ent.properties, :latin_name, o_ent.label)))
        o_trk = string(get(o_ent.properties, :taxon_rank, ""))
        o_tpt = _format_tsv_value(get(o_ent.properties, :taxon_path_names, ""))

        p = e.provenance
        ref_cit_val = get(e.properties, :reference_citation, nothing)
        if ref_cit_val === nothing && p !== nothing
            ref_cit_val = p.citation_key
        end
        ref_doi_val = get(e.properties, :reference_doi, nothing)
        if ref_doi_val === nothing && p !== nothing
            ref_doi_val = p.doi
        end
        src_cit_val = get(e.properties, :source_citation, nothing)
        if src_cit_val === nothing && p !== nothing
            src_cit_val = p.source
        end

        fields = String[
            _escape_tsv_field(s_tid),
            _escape_tsv_field(s_tnm),
            _escape_tsv_field(s_trk),
            s_tpt,
            _escape_tsv_field(itname),
            _escape_tsv_field(ro_uri),
            _escape_tsv_field(o_tid),
            _escape_tsv_field(o_tnm),
            _escape_tsv_field(o_trk),
            o_tpt,
            _format_tsv_value(get(e.properties, :locality_name, "")),
            _format_tsv_value(get(e.properties, :decimal_latitude, "")),
            _format_tsv_value(get(e.properties, :decimal_longitude, "")),
            _format_tsv_value(get(e.properties, :event_date, "")),
            _format_tsv_value(ref_cit_val === nothing ? "" : ref_cit_val),
            _format_tsv_value(ref_doi_val === nothing ? "" : ref_doi_val),
            _format_tsv_value(src_cit_val === nothing ? "" : src_cit_val),
            _format_tsv_value(get(e.properties, :source_archive_uri, "")),
        ]
        if has_prov
            if p === nothing
                append!(fields, String["", "", "", "", ""])
            else
                push!(fields, _escape_tsv_field(String(p.grade)))
                push!(fields, _escape_tsv_field(String(p.uncertainty_axis)))
                push!(
                    fields,
                    p.gap_class === nothing ? "" : _escape_tsv_field(String(p.gap_class)),
                )
                push!(fields, _escape_tsv_field(p.citation_key))
                push!(fields, _escape_tsv_field(p.note))
            end
        end
        println(io, join(fields, '\t'))
    end

    return String(take!(io))
end
