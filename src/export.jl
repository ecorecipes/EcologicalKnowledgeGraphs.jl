# Zero-dependency W3C Turtle, N-Triples, JSON-LD, PROV-O, and GraphViz DOT exporters.

function _resolve_base_iri(g::EcoKnowledgeGraph, base_iri::Union{Nothing, AbstractString})::String
    s = g.schema
    raw = if base_iri !== nothing
        string(base_iri)::String
    elseif s !== nothing
        s.base_iri
    else
        "https://ecorecipes.org/kg/$(g.name)/"
    end
    return (endswith(raw, '/') || endswith(raw, '#')) ? raw : raw * "/"
end

function _iri_local(s::Symbol)::String
    raw = String(s)
    io = IOBuffer()
    for c in raw
        if isletter(c) || isdigit(c) || c == '_' || c == '-'
            write(io, c)
        else
            write(io, '_')
        end
    end
    out = String(take!(io))
    return isempty(out) ? "node" : out
end

function _escape_rdf_string(s::AbstractString)::String
    io = IOBuffer()
    for c in s
        if c == '\\'
            write(io, "\\\\")
        elseif c == '"'
            write(io, "\\\"")
        elseif c == '\n'
            write(io, "\\n")
        elseif c == '\r'
            write(io, "\\r")
        elseif c == '\t'
            write(io, "\\t")
        else
            write(io, c)
        end
    end
    return String(take!(io))
end

function _escape_json_string(s::AbstractString)::String
    io = IOBuffer()
    for c in s
        if c == '\\'
            write(io, "\\\\")
        elseif c == '"'
            write(io, "\\\"")
        elseif c == '\n'
            write(io, "\\n")
        elseif c == '\r'
            write(io, "\\r")
        elseif c == '\t'
            write(io, "\\t")
        elseif c == '\b'
            write(io, "\\b")
        elseif c == '\f'
            write(io, "\\f")
        else
            write(io, c)
        end
    end
    return String(take!(io))
end

function _turtle_literal(val)::String
    if val isa Bool
        return val ? "\"true\"^^xsd:boolean" : "\"false\"^^xsd:boolean"
    elseif val isa Integer
        return "\"$(val)\"^^xsd:integer"
    elseif val isa AbstractFloat
        return "\"$(Float64(val))\"^^xsd:double"
    else
        return "\"$(_escape_rdf_string(string(val)))\""
    end
end

function _ntriples_literal(val)::String
    if val isa Bool
        return val ?
            "\"true\"^^<http://www.w3.org/2001/XMLSchema#boolean>" :
            "\"false\"^^<http://www.w3.org/2001/XMLSchema#boolean>"
    elseif val isa Integer
        return "\"$(val)\"^^<http://www.w3.org/2001/XMLSchema#integer>"
    elseif val isa AbstractFloat
        return "\"$(Float64(val))\"^^<http://www.w3.org/2001/XMLSchema#double>"
    else
        return "\"$(_escape_rdf_string(string(val)))\""
    end
end

function _json_scalar(val)::String
    if val isa Bool
        return val ? "true" : "false"
    elseif val isa Integer
        return string(val)
    elseif val isa AbstractFloat
        return isfinite(val) ? string(Float64(val)) : "\"$(val)\""
    else
        return "\"" * _escape_json_string(string(val)) * "\""
    end
end

function _append_turtle_prov_predicates!(
        preds::Vector{String},
        prov_curie::String,
        p::EntryProvenance,
    )::Nothing
    push!(preds, "prov:wasDerivedFrom " * prov_curie)
    push!(preds, "eco:evidenceGrade \"" * _escape_rdf_string(String(p.grade)) * "\"")
    push!(
        preds,
        "eco:uncertaintyAxis \"" * _escape_rdf_string(String(p.uncertainty_axis)) * "\"",
    )
    if p.gap_class !== nothing
        push!(preds, "eco:gapClass \"" * _escape_rdf_string(String(p.gap_class)) * "\"")
    end
    if !isempty(p.citation_key)
        push!(preds, "eco:citationKey \"" * _escape_rdf_string(p.citation_key) * "\"")
    end
    if !isempty(p.doi)
        push!(preds, "eco:doi \"" * _escape_rdf_string(p.doi) * "\"")
    end
    if !isempty(p.source)
        push!(preds, "eco:source \"" * _escape_rdf_string(p.source) * "\"")
    end
    if !isempty(p.note)
        push!(preds, "eco:note \"" * _escape_rdf_string(p.note) * "\"")
    end
    return nothing
end

function _write_turtle_prov_record!(
        io::IO,
        prov_curie::String,
        p::EntryProvenance,
    )::Nothing
    preds = String[
        "a prov:Entity, eco:EntryProvenance",
        "eco:evidenceGrade \"" * _escape_rdf_string(String(p.grade)) * "\"",
        "eco:uncertaintyAxis \"" * _escape_rdf_string(String(p.uncertainty_axis)) * "\"",
    ]
    if p.gap_class !== nothing
        push!(preds, "eco:gapClass \"" * _escape_rdf_string(String(p.gap_class)) * "\"")
    end
    if !isempty(p.citation_key)
        push!(preds, "eco:citationKey \"" * _escape_rdf_string(p.citation_key) * "\"")
    end
    if !isempty(p.doi)
        push!(preds, "eco:doi \"" * _escape_rdf_string(p.doi) * "\"")
    end
    if !isempty(p.source)
        push!(preds, "eco:source \"" * _escape_rdf_string(p.source) * "\"")
    end
    if !isempty(p.note)
        push!(preds, "eco:note \"" * _escape_rdf_string(p.note) * "\"")
    end
    println(io, prov_curie, " ", join(preds, " ;\n    "), " .")
    println(io)
    return nothing
end

function _append_jsonld_prov_fields!(
        fields::Vector{String},
        prov_curie::String,
        p::EntryProvenance,
    )::Nothing
    push!(fields, "      \"prov:wasDerivedFrom\": {\"@id\": \"" * prov_curie * "\"}")
    push!(
        fields,
        "      \"eco:evidenceGrade\": \"" * _escape_json_string(String(p.grade)) * "\"",
    )
    push!(
        fields,
        "      \"eco:uncertaintyAxis\": \"" *
            _escape_json_string(String(p.uncertainty_axis)) * "\"",
    )
    if p.gap_class !== nothing
        push!(
            fields,
            "      \"eco:gapClass\": \"" * _escape_json_string(String(p.gap_class)) * "\"",
        )
    end
    if !isempty(p.citation_key)
        push!(
            fields,
            "      \"eco:citationKey\": \"" * _escape_json_string(p.citation_key) * "\"",
        )
    end
    if !isempty(p.doi)
        push!(fields, "      \"eco:doi\": \"" * _escape_json_string(p.doi) * "\"")
    end
    if !isempty(p.source)
        push!(fields, "      \"eco:source\": \"" * _escape_json_string(p.source) * "\"")
    end
    if !isempty(p.note)
        push!(fields, "      \"eco:note\": \"" * _escape_json_string(p.note) * "\"")
    end
    return nothing
end

"""
    export_turtle(g::EcoKnowledgeGraph; base_iri::Union{Nothing, AbstractString} = nothing) -> String

Serialize `g` to valid W3C Turtle 1.1 with `@prefix` declarations (`ekg:`, `eco:`, `prov:`,
`rdf:`, `rdfs:`, `xsd:`), typed XSD literals, entity labels, properties, relations, and
per-entity / per-edge W3C PROV-O annotations when [`EntryProvenance`](@ref) is attached.
"""
function export_turtle(
        g::EcoKnowledgeGraph;
        base_iri::Union{Nothing, AbstractString} = nothing,
    )::String
    base = _resolve_base_iri(g, base_iri)
    io = IOBuffer()
    println(io, "@prefix ekg: <", base, "> .")
    println(io, "@prefix eco: <https://ecorecipes.org/vocab/> .")
    println(io, "@prefix prov: <http://www.w3.org/ns/prov#> .")
    println(io, "@prefix rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#> .")
    println(io, "@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .")
    println(io, "@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .")
    println(io)

    for id in g.entity_order
        ent = g.entities[id]
        subj = "ekg:" * _iri_local(ent.id)
        preds = String[
            "rdf:type ekg:" * _iri_local(ent.kind),
            "rdfs:label \"" * _escape_rdf_string(ent.label) * "\"",
        ]
        for prop in sort!(collect(keys(ent.properties)))
            push!(preds, "ekg:" * _iri_local(prop) * " " * _turtle_literal(ent.properties[prop]))
        end
        out_map = g.out_adj[ent.id]
        for rel in sort!(collect(keys(out_map)))
            r_curie = "ekg:" * _iri_local(rel)
            for dst in out_map[rel]
                push!(preds, r_curie * " ekg:" * _iri_local(dst))
            end
        end
        if ent.provenance !== nothing
            _append_turtle_prov_predicates!(
                preds,
                "ekg:prov_entity_" * _iri_local(ent.id),
                ent.provenance,
            )
        end
        println(io, subj, " ", join(preds, " ;\n    "), " .")
        println(io)
    end

    for (idx, e) in enumerate(g.edges)
        e.provenance === nothing && continue
        eid = "ekg:edge_$(idx)"
        preds = String[
            "rdf:type rdf:Statement",
            "rdf:type prov:Entity",
            "rdf:subject ekg:" * _iri_local(e.subject),
            "rdf:predicate ekg:" * _iri_local(e.relation),
            "rdf:object ekg:" * _iri_local(e.object),
        ]
        _append_turtle_prov_predicates!(preds, "ekg:prov_edge_$(idx)", e.provenance)
        println(io, eid, " ", join(preds, " ;\n    "), " .")
        println(io)
    end

    return String(take!(io))
end

"""
    export_ntriples(g::EcoKnowledgeGraph; base_iri::Union{Nothing, AbstractString} = nothing) -> String

Serialize `g` to valid W3C N-Triples 1.1 (one ground `<subject> <predicate> <object> .`
triple per line).
"""
function export_ntriples(
        g::EcoKnowledgeGraph;
        base_iri::Union{Nothing, AbstractString} = nothing,
    )::String
    base = _resolve_base_iri(g, base_iri)
    rdf_type = "<http://www.w3.org/1999/02/22-rdf-syntax-ns#type>"
    rdfs_label = "<http://www.w3.org/2000/01/rdf-schema#label>"
    io = IOBuffer()

    for id in g.entity_order
        ent = g.entities[id]
        s_iri = "<" * base * _iri_local(ent.id) * ">"
        k_iri = "<" * base * _iri_local(ent.kind) * ">"
        println(io, s_iri, " ", rdf_type, " ", k_iri, " .")
        println(io, s_iri, " ", rdfs_label, " \"", _escape_rdf_string(ent.label), "\" .")
        for prop in sort!(collect(keys(ent.properties)))
            p_iri = "<" * base * _iri_local(prop) * ">"
            println(io, s_iri, " ", p_iri, " ", _ntriples_literal(ent.properties[prop]), " .")
        end
    end

    for e in g.edges
        s_iri = "<" * base * _iri_local(e.subject) * ">"
        p_iri = "<" * base * _iri_local(e.relation) * ">"
        o_iri = "<" * base * _iri_local(e.object) * ">"
        println(io, s_iri, " ", p_iri, " ", o_iri, " .")
    end

    return String(take!(io))
end

"""
    export_jsonld(g::EcoKnowledgeGraph; base_iri::Union{Nothing, AbstractString} = nothing) -> String

Serialize `g` to valid JSON-LD 1.1 (`@context` + `@graph`) with zero external JSON
dependencies, including per-entity and per-edge W3C PROV-O annotations when
[`EntryProvenance`](@ref) is attached.
"""
function export_jsonld(
        g::EcoKnowledgeGraph;
        base_iri::Union{Nothing, AbstractString} = nothing,
    )::String
    base = _resolve_base_iri(g, base_iri)
    io = IOBuffer()
    println(io, "{")
    println(io, "  \"@context\": {")
    println(io, "    \"ekg\": \"", _escape_json_string(base), "\",")
    println(io, "    \"eco\": \"https://ecorecipes.org/vocab/\",")
    println(io, "    \"prov\": \"http://www.w3.org/ns/prov#\",")
    println(io, "    \"rdf\": \"http://www.w3.org/1999/02/22-rdf-syntax-ns#\",")
    println(io, "    \"rdfs\": \"http://www.w3.org/2000/01/rdf-schema#\"")
    println(io, "  },")
    println(io, "  \"@graph\": [")

    nodes_json = String[]
    for id in g.entity_order
        ent = g.entities[id]
        fields = String[
            "      \"@id\": \"ekg:" * _iri_local(ent.id) * "\"",
            "      \"@type\": \"ekg:" * _iri_local(ent.kind) * "\"",
            "      \"rdfs:label\": \"" * _escape_json_string(ent.label) * "\"",
        ]
        for prop in sort!(collect(keys(ent.properties)))
            push!(
                fields,
                "      \"ekg:" * _iri_local(prop) * "\": " * _json_scalar(ent.properties[prop]),
            )
        end
        out_map = g.out_adj[ent.id]
        for rel in sort!(collect(keys(out_map)))
            tgts = out_map[rel]
            isempty(tgts) && continue
            if length(tgts) == 1
                push!(
                    fields,
                    "      \"ekg:" * _iri_local(rel) * "\": {\"@id\": \"ekg:" *
                        _iri_local(tgts[1]) * "\"}",
                )
            else
                refs = String["{\"@id\": \"ekg:" * _iri_local(t) * "\"}" for t in tgts]
                push!(
                    fields,
                    "      \"ekg:" * _iri_local(rel) * "\": [" * join(refs, ", ") * "]",
                )
            end
        end
        if ent.provenance !== nothing
            _append_jsonld_prov_fields!(
                fields,
                "ekg:prov_entity_" * _iri_local(ent.id),
                ent.provenance,
            )
        end
        push!(nodes_json, "    {\n" * join(fields, ",\n") * "\n    }")
    end

    for (idx, e) in enumerate(g.edges)
        e.provenance === nothing && continue
        fields = String[
            "      \"@id\": \"ekg:edge_$(idx)\"",
            "      \"@type\": [\"rdf:Statement\", \"prov:Entity\"]",
            "      \"rdf:subject\": {\"@id\": \"ekg:" * _iri_local(e.subject) * "\"}",
            "      \"rdf:predicate\": {\"@id\": \"ekg:" * _iri_local(e.relation) * "\"}",
            "      \"rdf:object\": {\"@id\": \"ekg:" * _iri_local(e.object) * "\"}",
        ]
        _append_jsonld_prov_fields!(fields, "ekg:prov_edge_$(idx)", e.provenance)
        push!(nodes_json, "    {\n" * join(fields, ",\n") * "\n    }")
    end

    if !isempty(nodes_json)
        println(io, join(nodes_json, ",\n"))
    end

    println(io, "  ]")
    println(io, "}")
    return String(take!(io))
end

"""
    export_prov_o(g::EcoKnowledgeGraph; base_iri::Union{Nothing, AbstractString} = nothing) -> String

Export W3C PROV-O provenance metadata for `g` in Turtle format, integrating per-entity and
per-edge [`EntryProvenance`](@ref) annotations (`prov:wasDerivedFrom`, `eco:evidenceGrade`,
`eco:uncertaintyAxis`, `eco:gapClass`, `eco:doi`, `eco:citationKey`) alongside all attached
`ModelProvenance.EvidenceLedger` parameters, knowledge gaps, and citation keys as well as
all `ModelProvenance.CommitmentLedger` substantive, representational, and technical
commitments.
"""
function export_prov_o(
        g::EcoKnowledgeGraph;
        base_iri::Union{Nothing, AbstractString} = nothing,
    )::String
    base = _resolve_base_iri(g, base_iri)
    io = IOBuffer()
    println(io, "@prefix ekg: <", base, "> .")
    println(io, "@prefix eco: <https://ecorecipes.org/vocab/> .")
    println(io, "@prefix prov: <http://www.w3.org/ns/prov#> .")
    println(io, "@prefix rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#> .")
    println(io, "@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .")
    println(io, "@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .")
    println(io)

    gid = "ekg:graph_" * _iri_local(g.name)
    act_id = "ekg:activity_build_" * _iri_local(g.name)
    println(io, gid, " a prov:Entity ;")
    println(io, "    rdfs:label \"", _escape_rdf_string(String(g.name)), "\" ;")
    println(io, "    ekg:entityCount \"", length(g.entity_order), "\"^^xsd:integer ;")
    println(io, "    ekg:relationCount \"", length(g.edges), "\"^^xsd:integer ;")
    println(io, "    prov:wasGeneratedBy ", act_id, " ;")
    println(io, "    prov:wasAttributedTo ekg:agent_EcologicalKnowledgeGraphs .")
    println(io)

    println(io, act_id, " a prov:Activity ;")
    println(io, "    rdfs:label \"Knowledge graph assembly for ", _escape_rdf_string(String(g.name)), "\" .")
    println(io)

    println(io, "ekg:agent_EcologicalKnowledgeGraphs a prov:SoftwareAgent ;")
    println(io, "    rdfs:label \"EcologicalKnowledgeGraphs.jl\" .")
    println(io)

    ev = g.evidence_ledger
    if ev !== nothing
        lid = "ekg:evidence_ledger_" * _iri_local(ev.id)
        println(io, gid, " prov:wasDerivedFrom ", lid, " .")
        println(io, lid, " a prov:Collection, prov:Entity ;")
        println(io, "    rdfs:label \"", _escape_rdf_string(ev.title), "\" ;")
        println(io, "    ekg:studySystem \"", _escape_rdf_string(ev.system), "\" .")
        println(io)

        for p in ev.parameters
            pid = "ekg:param_" * _iri_local(p.name)
            println(io, lid, " prov:hadMember ", pid, " .")
            println(io, pid, " a prov:Entity, ekg:LiteratureParameter ;")
            println(io, "    rdfs:label \"", _escape_rdf_string(p.label), "\" ;")
            println(io, "    ekg:value \"", p.value, "\"^^xsd:double ;")
            println(io, "    ekg:lowerBound \"", p.lower, "\"^^xsd:double ;")
            println(io, "    ekg:upperBound \"", p.upper, "\"^^xsd:double ;")
            println(io, "    ekg:units \"", _escape_rdf_string(p.units), "\" ;")
            println(io, "    ekg:evidenceGrade \"", _escape_rdf_string(String(p.grade)), "\" ;")
            println(io, "    ekg:uncertaintyAxis \"", _escape_rdf_string(String(p.uncertainty_axis)), "\" ;")
            println(io, "    ekg:sourceSystem \"", _escape_rdf_string(p.source_system), "\"")
            if !isempty(p.citation_keys)
                cites = String["\"" * _escape_rdf_string(k) * "\"" for k in p.citation_keys]
                println(io, "    ; prov:hadPrimarySource ", join(cites, ", "))
            end
            println(io, "    .")
            println(io)
        end

        for kgap in ev.knowledge_gaps
            kgid = "ekg:gap_" * _iri_local(kgap.id)
            println(io, lid, " prov:hadMember ", kgid, " .")
            println(io, kgid, " a prov:Entity, ekg:KnowledgeGap ;")
            println(io, "    rdfs:label \"", _escape_rdf_string(String(kgap.id)), "\" ;")
            println(io, "    ekg:gapClass \"", _escape_rdf_string(String(kgap.gap_class)), "\" ;")
            println(io, "    ekg:priority \"", _escape_rdf_string(String(kgap.priority)), "\" ;")
            println(io, "    ekg:description \"", _escape_rdf_string(kgap.description), "\" ;")
            println(io, "    ekg:closureStudy \"", _escape_rdf_string(kgap.closure_study), "\" .")
            println(io)
        end
    end

    cl = g.commitment_ledger
    if cl !== nothing
        cid = "ekg:commitment_ledger_" * _iri_local(g.name)
        println(io, gid, " prov:wasInfluencedBy ", cid, " .")
        println(io, cid, " a prov:Collection, prov:Entity ;")
        println(io, "    rdfs:label \"", _escape_rdf_string(cl.model_name), "\" ;")
        println(io, "    prov:generatedAtTime \"", _escape_rdf_string(string(cl.created_at)), "\"^^xsd:dateTime .")
        println(io)

        for c in cl.commitments
            ccid = "ekg:commitment_" * _iri_local(c.id)
            println(io, cid, " prov:hadMember ", ccid, " .")
            println(io, ccid, " a prov:Entity, ekg:ConceptualCommitment ;")
            println(io, "    rdfs:label \"", _escape_rdf_string(String(c.id)), "\" ;")
            println(io, "    ekg:concept \"", _escape_rdf_string(String(c.concept)), "\" ;")
            println(io, "    ekg:commitmentLayer \"", _escape_rdf_string(String(c.layer)), "\" ;")
            println(io, "    ekg:contestationDimension \"", _escape_rdf_string(String(c.dimension)), "\" ;")
            println(io, "    ekg:chosen \"", _escape_rdf_string(c.chosen), "\" ;")
            println(io, "    ekg:justification \"", _escape_rdf_string(c.justification), "\" ;")
            println(io, "    ekg:dataResolvable ", _turtle_literal(c.data_resolvable), " .")
            println(io)
        end
    end

    for id in g.entity_order
        ent = g.entities[id]
        p = ent.provenance
        p === nothing && continue
        ent_curie = "ekg:" * _iri_local(ent.id)
        prov_curie = "ekg:prov_entity_" * _iri_local(ent.id)
        preds = String[
            "a prov:Entity",
            "rdfs:label \"" * _escape_rdf_string(ent.label) * "\"",
        ]
        _append_turtle_prov_predicates!(preds, prov_curie, p)
        println(io, ent_curie, " ", join(preds, " ;\n    "), " .")
        println(io)
        _write_turtle_prov_record!(io, prov_curie, p)
    end

    for (idx, e) in enumerate(g.edges)
        p = e.provenance
        p === nothing && continue
        edge_curie = "ekg:edge_$(idx)"
        prov_curie = "ekg:prov_edge_$(idx)"
        preds = String[
            "a prov:Entity, rdf:Statement",
            "rdf:subject ekg:" * _iri_local(e.subject),
            "rdf:predicate ekg:" * _iri_local(e.relation),
            "rdf:object ekg:" * _iri_local(e.object),
        ]
        _append_turtle_prov_predicates!(preds, prov_curie, p)
        println(io, edge_curie, " ", join(preds, " ;\n    "), " .")
        println(io)
        _write_turtle_prov_record!(io, prov_curie, p)
    end

    return String(take!(io))
end

const _DOT_PALETTE = String[
    "#DCEAF7",
    "#E3F2E1",
    "#FCE8D5",
    "#F6DFEB",
    "#FFF4CC",
    "#E4E0F5",
    "#D9F0EC",
    "#F2E2D9",
]

function _escape_dot(s::AbstractString)::String
    return replace(replace(String(s), "\\" => "\\\\"), "\"" => "\\\"")
end

"""
    to_dot(g::EcoKnowledgeGraph;
           relations = nothing,
           title::AbstractString = String(g.name),
           color_by_kind::Bool = true,
           edge_weight_prop::Symbol = :weight) -> String

Export `g` as a pure-Julia GraphViz DOT `digraph` string (requiring zero external
GraphViz binary dependency). Nodes are tinted by entity kind and weighted edges are
coloured by sign (`#1F6AA5` for positive/facilitation, `#C0392B` for negative/suppression,
`#4A5568` for neutral).
"""
function to_dot(
        g::EcoKnowledgeGraph;
        relations = nothing,
        title::AbstractString = String(g.name),
        color_by_kind::Bool = true,
        edge_weight_prop::Symbol = :weight,
    )::String
    rel_filter = relations === nothing ? nothing : Set{Symbol}(Symbol(r) for r in relations)
    edges_to_draw = EcoEdge[]
    active_nodes = Set{Symbol}()
    for e in g.edges
        rel_filter !== nothing && !(e.relation in rel_filter) && continue
        push!(edges_to_draw, e)
        push!(active_nodes, e.subject)
        push!(active_nodes, e.object)
    end
    nodes_to_draw = rel_filter === nothing ? g.entity_order :
        Symbol[id for id in g.entity_order if id in active_nodes]

    kind_colors = Dict{Symbol, String}()
    for id in nodes_to_draw
        k = g.entities[id].kind
        if !haskey(kind_colors, k)
            idx = mod1(length(kind_colors) + 1, length(_DOT_PALETTE))
            kind_colors[k] = _DOT_PALETTE[idx]
        end
    end

    io = IOBuffer()
    println(io, "digraph ", _iri_local(g.name), " {")
    println(io, "  label=\"", _escape_dot(title), "\";")
    println(io, "  labelloc=t;")
    println(io, "  fontsize=13;")
    println(io, "  node [shape=box, style=\"rounded,filled\", fontname=\"Helvetica\"];")
    println(io, "  edge [fontname=\"Helvetica\", fontsize=10];")

    for id in nodes_to_draw
        ent = g.entities[id]
        fill = color_by_kind ? kind_colors[ent.kind] : "#F8FAFC"
        println(
            io,
            "  \"",
            _escape_dot(String(ent.id)),
            "\" [label=\"",
            _escape_dot(ent.label),
            "\", fillcolor=\"",
            fill,
            "\"];",
        )
    end

    for e in edges_to_draw
        w = get(e.properties, edge_weight_prop, nothing)
        color = "#4A5568"
        penwidth = 1.4
        elbl = String(e.relation)
        if w isa Real && !(w isa Bool)
            wf = Float64(w)
            color = wf < 0 ? "#C0392B" : (wf > 0 ? "#1F6AA5" : "#4A5568")
            penwidth = max(1.0, abs(wf) * 0.75)
            elbl = string(w)
        elseif e.relation === :suppresses
            color = "#C0392B"
        elseif e.relation === :facilitates
            color = "#1F6AA5"
        end
        println(
            io,
            "  \"",
            _escape_dot(String(e.subject)),
            "\" -> \"",
            _escape_dot(String(e.object)),
            "\" [label=\"",
            _escape_dot(elbl),
            "\", color=\"",
            color,
            "\", penwidth=",
            round(penwidth; digits = 2),
            "];",
        )
    end

    println(io, "}")
    return String(take!(io))
end
