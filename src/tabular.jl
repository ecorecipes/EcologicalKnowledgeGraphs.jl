# Tables.jl survey ingestion and tabular knowledge-graph exports.

"""
    ColumnBinding

Abstract supertype for column-to-graph mapping directives ([`EntityRefCol`](@ref) and
[`PropertyCol`](@ref)) used in [`TableMapping`](@ref).
"""
abstract type ColumnBinding end

"""
    EntityRefCol(relation::Symbol, column::Symbol;
                 prefix::AbstractString = "",
                 target_kind::Union{Nothing, Symbol} = nothing,
                 create_missing::Bool = false) <: ColumnBinding

Bind tabular column `column` to an outgoing relation `relation` linking each ingested row
entity to the referenced entity `Symbol(prefix, cell_value)`.

When `create_missing == true` and `target_kind !== nothing`, referenced target entities
that do not yet exist in the graph are automatically created with kind `target_kind`.
"""
struct EntityRefCol <: ColumnBinding
    relation::Symbol
    column::Symbol
    prefix::String
    target_kind::Union{Nothing, Symbol}
    create_missing::Bool
    function EntityRefCol(
            relation::Symbol,
            column::Symbol;
            prefix::AbstractString = "",
            target_kind::Union{Nothing, Symbol} = nothing,
            create_missing::Bool = false,
        )
        if create_missing && target_kind === nothing
            throw(
                KGSchemaError(
                    "EntityRefCol :$(relation) requires target_kind when create_missing = true",
                ),
            )
        end
        return new(relation, column, String(prefix), target_kind, create_missing)
    end
end

"""
    PropertyCol(property::Symbol, column::Symbol; transform = nothing) <: ColumnBinding

Bind tabular column `column` to entity property `property`, optionally applying callable
`transform(cell_value)` before storing.
"""
struct PropertyCol{F} <: ColumnBinding
    property::Symbol
    column::Symbol
    transform::F
end

function PropertyCol(property::Symbol, column::Symbol; transform = nothing)
    return PropertyCol{typeof(transform)}(property, column, transform)
end

"""
    TableMapping(entity_kind::Symbol, id_col::Symbol;
                 id_prefix::AbstractString = "",
                 label_col::Union{Nothing, Symbol} = nothing,
                 relations::AbstractVector{EntityRefCol} = EntityRefCol[],
                 properties::AbstractVector{<:PropertyCol} = PropertyCol[])

Declarative mapping specifying how rows of any `Tables.jl`-compatible table are ingested
into an [`EcoKnowledgeGraph`](@ref) via [`ingest_table!`](@ref).
"""
struct TableMapping
    entity_kind::Symbol
    id_col::Symbol
    id_prefix::String
    label_col::Union{Nothing, Symbol}
    relations::Vector{EntityRefCol}
    properties::Vector{PropertyCol}
    function TableMapping(
            entity_kind::Symbol,
            id_col::Symbol;
            id_prefix::AbstractString = "",
            label_col::Union{Nothing, Symbol} = nothing,
            relations::AbstractVector{EntityRefCol} = EntityRefCol[],
            properties::AbstractVector{<:PropertyCol} = PropertyCol[],
        )
        return new(
            entity_kind,
            id_col,
            String(id_prefix),
            label_col,
            EntityRefCol[r for r in relations],
            PropertyCol[p for p in properties],
        )
    end
end

"""
    IngestionReport

Provenance and count summary returned by [`ingest_table!`](@ref).

# Fields
- `entity_kind::Symbol`: entity class created or updated for each row.
- `rows_processed::Int`: total number of input rows processed.
- `entities_added::Int`: number of newly created entities (excluding updates).
- `relations_added::Int`: number of newly created directed relations.
- `properties_set::Int`: total number of property assignments performed.
- `skipped_missing::Int`: count of `missing`/`nothing` cell values skipped.
"""
struct IngestionReport
    entity_kind::Symbol
    rows_processed::Int
    entities_added::Int
    relations_added::Int
    properties_set::Int
    skipped_missing::Int
end

function Base.show(io::IO, r::IngestionReport)
    print(
        io,
        "IngestionReport(:",
        r.entity_kind,
        ", rows=",
        r.rows_processed,
        ", entities+=",
        r.entities_added,
        ", relations+=",
        r.relations_added,
        ", properties=",
        r.properties_set,
        ")",
    )
    return nothing
end

function _normalize_id_symbol(prefix::String, val)::Symbol
    return Symbol(prefix, string(val))
end

"""
    ingest_table!(g::EcoKnowledgeGraph, table, mapping::TableMapping;
                  strict::Bool = false) -> IngestionReport

Ingest any `Tables.jl`-compatible `table` (such as a `Vector{<:NamedTuple}`, column
`NamedTuple`, or `DataFrame`) into `g` according to `mapping`.

Cell values equal to `missing` or `nothing` are skipped gracefully (and counted in
`skipped_missing`) so incomplete survey rows can be audited downstream by
[`validate_graph`](@ref).
"""
function ingest_table!(
        g::EcoKnowledgeGraph,
        table,
        mapping::TableMapping;
        strict::Bool = false,
    )::IngestionReport
    rows_iter = Tables.rows(table)
    n_rows = 0
    n_ent_before = length(g.entity_order)
    n_rel_before = length(g.edges)
    props_set = 0
    skipped = 0

    for row in rows_iter
        n_rows += 1
        raw_id = Tables.getcolumn(row, mapping.id_col)
        if raw_id === missing || raw_id === nothing
            throw(
                KGSchemaError(
                    "Row $(n_rows) has missing identifier in column :$(mapping.id_col)",
                ),
            )
        end
        eid = _normalize_id_symbol(mapping.id_prefix, raw_id)
        lbl = if mapping.label_col !== nothing
            raw_lbl = Tables.getcolumn(row, mapping.label_col)
            (raw_lbl === missing || raw_lbl === nothing) ? String(eid) : string(raw_lbl)
        else
            String(eid)
        end

        add_entity!(g, eid, mapping.entity_kind; label = lbl, strict = strict)

        for pcol in mapping.properties
            val = Tables.getcolumn(row, pcol.column)
            if val === missing || val === nothing
                skipped += 1
                continue
            end
            final_val = pcol.transform === nothing ? val : pcol.transform(val)
            set_property!(g, eid, pcol.property, final_val)
            props_set += 1
        end

        for rcol in mapping.relations
            val = Tables.getcolumn(row, rcol.column)
            if val === missing || val === nothing
                skipped += 1
                continue
            end
            target_id = _normalize_id_symbol(rcol.prefix, val)
            if !has_entity(g, target_id)
                if rcol.create_missing && rcol.target_kind !== nothing
                    add_entity!(
                        g,
                        target_id,
                        rcol.target_kind;
                        label = string(val),
                        strict = strict,
                    )
                else
                    throw(
                        KGSchemaError(
                            "Row $(n_rows) relation :$(rcol.relation) references unknown entity :$(target_id)",
                        ),
                    )
                end
            end
            add_relation!(g, eid, rcol.relation, target_id; strict = strict)
        end
    end

    return IngestionReport(
        mapping.entity_kind,
        n_rows,
        length(g.entity_order) - n_ent_before,
        length(g.edges) - n_rel_before,
        props_set,
        skipped,
    )
end

"""
    export_entity_table(g::EcoKnowledgeGraph, kind::Symbol;
                        properties::Union{Nothing, AbstractVector{Symbol}} = nothing)
        -> Vector{NamedTuple}

Export all entities of class `kind` in `g` as a `Tables.jl`-compatible vector of
`NamedTuple`s with columns `(:id, :kind, :label, properties...)`. Missing properties are
represented as `missing`.
"""
function export_entity_table(
        g::EcoKnowledgeGraph,
        kind::Symbol;
        properties::Union{Nothing, AbstractVector{Symbol}} = nothing,
    )::Vector{NamedTuple}
    ents = entities(g; kind = kind)
    prop_names = if properties !== nothing
        Symbol[p for p in properties]
    else
        pset = Set{Symbol}()
        for e in ents
            for k in keys(e.properties)
                push!(pset, k)
            end
        end
        sort!(collect(pset))
    end

    col_names = Tuple(vcat(Symbol[:id, :kind, :label], prop_names))
    rows = Vector{NamedTuple}(undef, length(ents))
    for (i, e) in enumerate(ents)
        vals = Vector{Any}(undef, 3 + length(prop_names))
        vals[1] = e.id
        vals[2] = e.kind
        vals[3] = e.label
        for (j, pname) in enumerate(prop_names)
            vals[3 + j] = get(e.properties, pname, missing)
        end
        rows[i] = NamedTuple{col_names}(Tuple(vals))
    end
    return rows
end

"""
    export_relation_table(g::EcoKnowledgeGraph,
                          relation::Union{Nothing, Symbol} = nothing;
                          properties::Union{Nothing, AbstractVector{Symbol}} = nothing)
        -> Vector{NamedTuple}

Export edges of `g` (optionally filtered to `relation`) as a `Tables.jl`-compatible vector
of `NamedTuple`s with columns `(:subject, :subject_label, :relation, :object, :object_label, properties...)`.
"""
function export_relation_table(
        g::EcoKnowledgeGraph,
        relation::Union{Nothing, Symbol} = nothing;
        properties::Union{Nothing, AbstractVector{Symbol}} = nothing,
    )::Vector{NamedTuple}
    edges = relations(g; relation = relation)
    prop_names = if properties !== nothing
        Symbol[p for p in properties]
    else
        pset = Set{Symbol}()
        for e in edges
            for k in keys(e.properties)
                push!(pset, k)
            end
        end
        sort!(collect(pset))
    end

    col_names = Tuple(
        vcat(Symbol[:subject, :subject_label, :relation, :object, :object_label], prop_names),
    )
    rows = Vector{NamedTuple}(undef, length(edges))
    for (i, e) in enumerate(edges)
        s_ent = g.entities[e.subject]
        o_ent = g.entities[e.object]
        vals = Vector{Any}(undef, 5 + length(prop_names))
        vals[1] = e.subject
        vals[2] = s_ent.label
        vals[3] = e.relation
        vals[4] = e.object
        vals[5] = o_ent.label
        for (j, pname) in enumerate(prop_names)
            vals[5 + j] = get(e.properties, pname, missing)
        end
        rows[i] = NamedTuple{col_names}(Tuple(vals))
    end
    return rows
end
