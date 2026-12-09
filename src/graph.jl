# Ecological knowledge graph schema, entities, edges, and indexed graph store.

# ─── Schema Specifications ────────────────────────────────────────────────────

"""
    EntitySpec(kind::Symbol; description::AbstractString = "")

Declaration of a typed entity class (`kind`) within an [`EcoSchema`](@ref).
"""
struct EntitySpec
    kind::Symbol
    description::String
    function EntitySpec(kind::Symbol; description::AbstractString = "")
        return new(kind, String(description))
    end
end

function Base.:(==)(a::EntitySpec, b::EntitySpec)
    return a.kind === b.kind && a.description == b.description
end

function Base.hash(e::EntitySpec, h::UInt)
    return hash(e.description, hash(e.kind, hash(:EntitySpec, h)))
end

function Base.show(io::IO, e::EntitySpec)
    print(io, "EntitySpec(:", e.kind, ")")
    return nothing
end

"""
    RelationSpec(name::Symbol, domain::Symbol, range::Symbol;
                 symmetric::Bool = false,
                 transitive::Bool = false,
                 description::AbstractString = "")

Declaration of a typed directed relation `domain --name--> range` within an
[`EcoSchema`](@ref). Use `:Any` for `domain` or `range` to permit arbitrary entity kinds.
"""
struct RelationSpec
    name::Symbol
    domain::Symbol
    range::Symbol
    symmetric::Bool
    transitive::Bool
    description::String
    function RelationSpec(
            name::Symbol,
            domain::Symbol,
            range::Symbol;
            symmetric::Bool = false,
            transitive::Bool = false,
            description::AbstractString = "",
        )
        return new(name, domain, range, symmetric, transitive, String(description))
    end
end

function Base.:(==)(a::RelationSpec, b::RelationSpec)
    return a.name === b.name &&
        a.domain === b.domain &&
        a.range === b.range &&
        a.symmetric == b.symmetric &&
        a.transitive == b.transitive &&
        a.description == b.description
end

function Base.hash(r::RelationSpec, h::UInt)
    h = hash(:RelationSpec, h)
    h = hash(r.name, h)
    h = hash(r.domain, h)
    h = hash(r.range, h)
    h = hash(r.symmetric, h)
    h = hash(r.transitive, h)
    return hash(r.description, h)
end

function Base.show(io::IO, r::RelationSpec)
    print(io, "RelationSpec(:", r.name, ": :", r.domain, " => :", r.range)
    r.symmetric && print(io, ", symmetric=true")
    r.transitive && print(io, ", transitive=true")
    print(io, ")")
    return nothing
end

"""
    PropertySpec(name::Symbol, domain::Symbol, value_type::Type = Any;
                 required::Bool = false,
                 min_value::Union{Nothing, Real} = nothing,
                 max_value::Union{Nothing, Real} = nothing,
                 allowed_values = nothing,
                 description::AbstractString = "")

Declaration of a typed scalar property on entities of kind `domain` within an
[`EcoSchema`](@ref), optionally constraining presence (`required`), value type
(`value_type`), inclusive numeric range (`min_value`, `max_value`), and an allowed
vocabulary (`allowed_values`).
"""
struct PropertySpec
    name::Symbol
    domain::Symbol
    value_type::Type
    required::Bool
    min_value::Union{Nothing, Float64}
    max_value::Union{Nothing, Float64}
    allowed_values::Union{Nothing, Vector{Any}}
    description::String
    function PropertySpec(
            name::Symbol,
            domain::Symbol,
            value_type::Type = Any;
            required::Bool = false,
            min_value::Union{Nothing, Real} = nothing,
            max_value::Union{Nothing, Real} = nothing,
            allowed_values = nothing,
            description::AbstractString = "",
        )
        lo = min_value === nothing ? nothing : Float64(min_value)
        hi = max_value === nothing ? nothing : Float64(max_value)
        if lo !== nothing && !isfinite(lo)
            throw(KGSchemaError("PropertySpec :$(name) min_value must be finite"))
        end
        if hi !== nothing && !isfinite(hi)
            throw(KGSchemaError("PropertySpec :$(name) max_value must be finite"))
        end
        if lo !== nothing && hi !== nothing && lo > hi
            throw(
                KGSchemaError(
                    "PropertySpec :$(name) requires min_value ($(lo)) <= max_value ($(hi))",
                ),
            )
        end
        allowed = if allowed_values === nothing
            nothing
        else
            vec = Any[v for v in allowed_values]
            isempty(vec) &&
                throw(KGSchemaError("PropertySpec :$(name) allowed_values cannot be empty"))
            vec
        end
        return new(name, domain, value_type, required, lo, hi, allowed, String(description))
    end
end

function Base.:(==)(a::PropertySpec, b::PropertySpec)
    return a.name === b.name &&
        a.domain === b.domain &&
        a.value_type == b.value_type &&
        a.required == b.required &&
        a.min_value == b.min_value &&
        a.max_value == b.max_value &&
        a.allowed_values == b.allowed_values &&
        a.description == b.description
end

function Base.hash(p::PropertySpec, h::UInt)
    h = hash(:PropertySpec, h)
    h = hash(p.name, h)
    h = hash(p.domain, h)
    h = hash(p.value_type, h)
    h = hash(p.required, h)
    h = hash(p.min_value, h)
    h = hash(p.max_value, h)
    h = hash(p.allowed_values, h)
    return hash(p.description, h)
end

function Base.show(io::IO, p::PropertySpec)
    print(io, "PropertySpec(:", p.name, " on :", p.domain, "::", p.value_type)
    p.required && print(io, ", required=true")
    print(io, ")")
    return nothing
end

"""
    EcoSchema(name::Symbol,
              entities::AbstractVector{EntitySpec},
              relations::AbstractVector{RelationSpec},
              properties::AbstractVector{PropertySpec};
              base_iri::AbstractString = "https://ecorecipes.org/kg/",
              require_provenance::Bool = false)

Schema defining the entity kinds, typed relations, and typed properties of an
[`EcoKnowledgeGraph`](@ref). Enforces unique entity kinds, unique relation names, unique
`(domain, property)` pairs, and declared domain/range kinds (or `:Any`). When
`require_provenance == true`, [`validation_schema`](@ref) derives a
[`ValidationSchema`](@ref) requiring non-`nothing` [`EntryProvenance`](@ref) on every
entity and edge.
"""
struct EcoSchema
    name::Symbol
    base_iri::String
    entities::Vector{EntitySpec}
    relations::Vector{RelationSpec}
    properties::Vector{PropertySpec}
    entity_index::Dict{Symbol, EntitySpec}
    relation_index::Dict{Symbol, RelationSpec}
    property_index::Dict{Tuple{Symbol, Symbol}, PropertySpec}
    require_provenance::Bool

    function EcoSchema(
            name::Symbol,
            entities::AbstractVector{EntitySpec},
            relations::AbstractVector{RelationSpec},
            properties::AbstractVector{PropertySpec};
            base_iri::AbstractString = "https://ecorecipes.org/kg/",
            require_provenance::Bool = false,
        )
        e_vec = EntitySpec[e for e in entities]
        r_vec = RelationSpec[r for r in relations]
        p_vec = PropertySpec[p for p in properties]

        e_idx = Dict{Symbol, EntitySpec}()
        for e in e_vec
            haskey(e_idx, e.kind) &&
                throw(KGSchemaError("Duplicate EntitySpec kind :$(e.kind) in schema :$(name)"))
            e_idx[e.kind] = e
        end

        r_idx = Dict{Symbol, RelationSpec}()
        for r in r_vec
            haskey(r_idx, r.name) &&
                throw(KGSchemaError("Duplicate RelationSpec :$(r.name) in schema :$(name)"))
            if r.domain !== :Any && !haskey(e_idx, r.domain)
                throw(
                    KGSchemaError(
                        "RelationSpec :$(r.name) references undeclared domain :$(r.domain)",
                    ),
                )
            end
            if r.range !== :Any && !haskey(e_idx, r.range)
                throw(
                    KGSchemaError(
                        "RelationSpec :$(r.name) references undeclared range :$(r.range)",
                    ),
                )
            end
            r_idx[r.name] = r
        end

        p_idx = Dict{Tuple{Symbol, Symbol}, PropertySpec}()
        for p in p_vec
            if p.domain !== :Any && !haskey(e_idx, p.domain)
                throw(
                    KGSchemaError(
                        "PropertySpec :$(p.name) references undeclared domain :$(p.domain)",
                    ),
                )
            end
            key = (p.domain, p.name)
            haskey(p_idx, key) && throw(
                KGSchemaError(
                    "Duplicate PropertySpec :$(p.name) on domain :$(p.domain) in schema :$(name)",
                ),
            )
            p_idx[key] = p
        end

        return new(
            name,
            String(base_iri),
            e_vec,
            r_vec,
            p_vec,
            e_idx,
            r_idx,
            p_idx,
            require_provenance,
        )
    end
end

function Base.show(io::IO, s::EcoSchema)
    print(
        io,
        "EcoSchema(:",
        s.name,
        ", ",
        length(s.entities),
        " entities, ",
        length(s.relations),
        " relations, ",
        length(s.properties),
        " properties)",
    )
    return nothing
end

# ─── Entity, Edge & Knowledge Graph Types ─────────────────────────────────────

function _to_prop_dict(props)::Dict{Symbol, Any}
    props === nothing && return Dict{Symbol, Any}()
    out = Dict{Symbol, Any}()
    if props isa NamedTuple
        for k in keys(props)
            out[k] = getproperty(props, k)
        end
    elseif props isa AbstractDict
        for (k, v) in props
            out[Symbol(k)] = v
        end
    elseif props isa AbstractVector{<:Pair}
        for p in props
            out[Symbol(first(p))] = last(p)
        end
    else
        throw(
            KGSchemaError(
                "properties must be nothing, a Dict, NamedTuple, or Vector{Pair}; got $(typeof(props))",
            ),
        )
    end
    return out
end

"""
    EcoEntity(id::Symbol, kind::Symbol, label::String, properties::Dict{Symbol, Any},
              provenance::Union{Nothing, EntryProvenance} = nothing)
    EcoEntity(id::Symbol, kind::Symbol;
              label::AbstractString = String(id),
              properties = nothing,
              provenance::Union{Nothing, EntryProvenance} = nothing)

A typed node in an [`EcoKnowledgeGraph`](@ref) carrying a unique identifier `id`, entity
class `kind`, human-readable `label`, mutable property map `properties`, and optional
per-entry [`EntryProvenance`](@ref) annotation `provenance`.
"""
struct EcoEntity
    id::Symbol
    kind::Symbol
    label::String
    properties::Dict{Symbol, Any}
    provenance::Union{Nothing, EntryProvenance}
end

function EcoEntity(
        id::Symbol,
        kind::Symbol,
        label::String,
        properties::Dict{Symbol, Any},
    )
    return EcoEntity(id, kind, label, properties, nothing)
end

function EcoEntity(
        id::Symbol,
        kind::Symbol;
        label::AbstractString = String(id),
        properties = nothing,
        provenance::Union{Nothing, EntryProvenance} = nothing,
    )
    return EcoEntity(id, kind, String(label), _to_prop_dict(properties), provenance)
end

Base.copy(e::EcoEntity) = EcoEntity(e.id, e.kind, e.label, copy(e.properties), e.provenance)

function Base.:(==)(a::EcoEntity, b::EcoEntity)
    return a.id === b.id &&
        a.kind === b.kind &&
        a.label == b.label &&
        a.properties == b.properties &&
        a.provenance == b.provenance
end

function Base.show(io::IO, e::EcoEntity)
    print(
        io,
        "EcoEntity(:",
        e.id,
        ", :",
        e.kind,
        ", ",
        repr(e.label),
        ", ",
        length(e.properties),
        " props",
    )
    if e.provenance !== nothing
        print(io, ", grade=:", e.provenance.grade)
    end
    print(io, ")")
    return nothing
end

"""
    EcoEdge(subject::Symbol, relation::Symbol, object::Symbol,
            properties::Dict{Symbol, Any},
            provenance::Union{Nothing, EntryProvenance} = nothing)
    EcoEdge(subject::Symbol, relation::Symbol, object::Symbol;
            properties = nothing,
            provenance::Union{Nothing, EntryProvenance} = nothing)

A directed typed relation `subject --relation--> object` in an [`EcoKnowledgeGraph`](@ref),
optionally annotated with edge properties (such as interaction weights or dates) and
per-entry [`EntryProvenance`](@ref) `provenance`.
"""
struct EcoEdge
    subject::Symbol
    relation::Symbol
    object::Symbol
    properties::Dict{Symbol, Any}
    provenance::Union{Nothing, EntryProvenance}
end

function EcoEdge(
        subject::Symbol,
        relation::Symbol,
        object::Symbol,
        properties::Dict{Symbol, Any},
    )
    return EcoEdge(subject, relation, object, properties, nothing)
end

function EcoEdge(
        subject::Symbol,
        relation::Symbol,
        object::Symbol;
        properties = nothing,
        provenance::Union{Nothing, EntryProvenance} = nothing,
    )
    return EcoEdge(subject, relation, object, _to_prop_dict(properties), provenance)
end

Base.copy(e::EcoEdge) =
    EcoEdge(e.subject, e.relation, e.object, copy(e.properties), e.provenance)

function Base.:(==)(a::EcoEdge, b::EcoEdge)
    return a.subject === b.subject &&
        a.relation === b.relation &&
        a.object === b.object &&
        a.properties == b.properties &&
        a.provenance == b.provenance
end

function Base.show(io::IO, e::EcoEdge)
    print(io, "EcoEdge(:", e.subject, " --:", e.relation, "--> :", e.object)
    isempty(e.properties) || print(io, ", ", length(e.properties), " props")
    if e.provenance !== nothing
        print(io, ", grade=:", e.provenance.grade)
    end
    print(io, ")")
    return nothing
end

"""
    EcoKnowledgeGraph(name::Symbol;
                      schema::Union{Nothing, EcoSchema} = nothing,
                      evidence_ledger::Union{Nothing, EvidenceLedger} = nothing,
                      commitment_ledger::Union{Nothing, CommitmentLedger} = nothing)

An indexed, typed ecological knowledge graph storing [`EcoEntity`](@ref) nodes,
[`EcoEdge`](@ref) directed relations, fast forward/reverse adjacency indices, an optional
[`EcoSchema`](@ref), and optional `ModelProvenance.EvidenceLedger` and
`ModelProvenance.CommitmentLedger` attachments.
"""
mutable struct EcoKnowledgeGraph
    name::Symbol
    schema::Union{Nothing, EcoSchema}
    entities::Dict{Symbol, EcoEntity}
    entity_order::Vector{Symbol}
    by_kind::Dict{Symbol, Vector{Symbol}}
    edges::Vector{EcoEdge}
    edge_index::Dict{Tuple{Symbol, Symbol, Symbol}, Int}
    out_adj::Dict{Symbol, Dict{Symbol, Vector{Symbol}}}
    in_adj::Dict{Symbol, Dict{Symbol, Vector{Symbol}}}
    evidence_ledger::Union{Nothing, EvidenceLedger}
    commitment_ledger::Union{Nothing, CommitmentLedger}
end

function EcoKnowledgeGraph(
        name::Symbol;
        schema::Union{Nothing, EcoSchema} = nothing,
        evidence_ledger::Union{Nothing, EvidenceLedger} = nothing,
        commitment_ledger::Union{Nothing, CommitmentLedger} = nothing,
    )
    return EcoKnowledgeGraph(
        name,
        schema,
        Dict{Symbol, EcoEntity}(),
        Symbol[],
        Dict{Symbol, Vector{Symbol}}(),
        EcoEdge[],
        Dict{Tuple{Symbol, Symbol, Symbol}, Int}(),
        Dict{Symbol, Dict{Symbol, Vector{Symbol}}}(),
        Dict{Symbol, Dict{Symbol, Vector{Symbol}}}(),
        evidence_ledger,
        commitment_ledger,
    )
end

function EcoKnowledgeGraph(
        name::AbstractString;
        schema::Union{Nothing, EcoSchema} = nothing,
        evidence_ledger::Union{Nothing, EvidenceLedger} = nothing,
        commitment_ledger::Union{Nothing, CommitmentLedger} = nothing,
    )
    return EcoKnowledgeGraph(
        Symbol(name);
        schema = schema,
        evidence_ledger = evidence_ledger,
        commitment_ledger = commitment_ledger,
    )
end

function Base.copy(g::EcoKnowledgeGraph)::EcoKnowledgeGraph
    out = EcoKnowledgeGraph(
        g.name;
        schema = g.schema,
        evidence_ledger = g.evidence_ledger,
        commitment_ledger = g.commitment_ledger,
    )
    for id in g.entity_order
        add_entity!(out, copy(g.entities[id]))
    end
    for e in g.edges
        _insert_directed_edge!(
            out,
            e.subject,
            e.relation,
            e.object,
            copy(e.properties),
            e.provenance,
        )
    end
    return out
end

function Base.show(io::IO, g::EcoKnowledgeGraph)
    print(
        io,
        "EcoKnowledgeGraph(:",
        g.name,
        ", ",
        length(g.entity_order),
        " entities, ",
        length(g.edges),
        " relations)",
    )
    return nothing
end

# ─── Mutators & Accessors ─────────────────────────────────────────────────────

"""
    add_entity!(g::EcoKnowledgeGraph, id::Symbol, kind::Symbol;
                label::AbstractString = String(id),
                properties = nothing,
                provenance::Union{Nothing, EntryProvenance} = nothing,
                strict::Bool = false) -> EcoEntity
    add_entity!(g::EcoKnowledgeGraph, e::EcoEntity; strict::Bool = false) -> EcoEntity

Insert (or idempotently update properties and provenance of) an entity in `g`. Throws
[`KGSchemaError`](@ref) if an entity with the same `id` already exists with a different
`kind`, or if `strict == true` and `kind` is not declared in `g.schema`.
"""
function add_entity!(
        g::EcoKnowledgeGraph,
        e::EcoEntity;
        strict::Bool = false,
    )::EcoEntity
    if strict && g.schema !== nothing && !haskey(g.schema.entity_index, e.kind)
        throw(
            KGSchemaError(
                "Entity :$(e.id) has undeclared kind :$(e.kind) under schema :$(g.schema.name)",
            ),
        )
    end
    existing = get(g.entities, e.id, nothing)
    if existing !== nothing
        if existing.kind !== e.kind
            throw(
                KGSchemaError(
                    "Entity :$(e.id) already exists with kind :$(existing.kind); cannot re-add as :$(e.kind)",
                ),
            )
        end
        merged = copy(existing.properties)
        for (k, v) in e.properties
            merged[k] = v
        end
        resolved_prov = e.provenance !== nothing ? e.provenance : existing.provenance
        updated = EcoEntity(e.id, e.kind, e.label, merged, resolved_prov)
        g.entities[e.id] = updated
        return updated
    end
    stored = copy(e)
    g.entities[stored.id] = stored
    push!(g.entity_order, stored.id)
    push!(get!(Vector{Symbol}, g.by_kind, stored.kind), stored.id)
    g.out_adj[stored.id] = Dict{Symbol, Vector{Symbol}}()
    g.in_adj[stored.id] = Dict{Symbol, Vector{Symbol}}()
    return stored
end

function add_entity!(
        g::EcoKnowledgeGraph,
        id::Symbol,
        kind::Symbol;
        label::AbstractString = String(id),
        properties = nothing,
        provenance::Union{Nothing, EntryProvenance} = nothing,
        strict::Bool = false,
    )::EcoEntity
    return add_entity!(
        g,
        EcoEntity(id, kind; label = label, properties = properties, provenance = provenance);
        strict = strict,
    )
end

"""
    add_entities!(g::EcoKnowledgeGraph, items;
                  provenance::Union{Nothing, EntryProvenance} = nothing,
                  strict::Bool = false) -> Vector{EcoEntity}

Batch-insert an iterable of [`EcoEntity`](@ref) values or `(id, kind)`, `(id, kind, label)`,
`(id, kind, label, properties)`, or `(id, kind, label, properties, provenance)` tuples into
`g`, optionally applying default `provenance` to entries without per-item provenance.
"""
function add_entities!(
        g::EcoKnowledgeGraph,
        items;
        provenance::Union{Nothing, EntryProvenance} = nothing,
        strict::Bool = false,
    )::Vector{EcoEntity}
    added = EcoEntity[]
    for item in items
        if item isa EcoEntity
            e_to_add = (item.provenance === nothing && provenance !== nothing) ?
                EcoEntity(item.id, item.kind, item.label, item.properties, provenance) :
                item
            push!(added, add_entity!(g, e_to_add; strict = strict))
        elseif item isa Tuple
            n = length(item)
            if n == 2
                push!(
                    added,
                    add_entity!(
                        g,
                        Symbol(item[1]),
                        Symbol(item[2]);
                        provenance = provenance,
                        strict = strict,
                    ),
                )
            elseif n == 3
                push!(
                    added,
                    add_entity!(
                        g,
                        Symbol(item[1]),
                        Symbol(item[2]);
                        label = String(item[3]),
                        provenance = provenance,
                        strict = strict,
                    ),
                )
            elseif n == 4
                push!(
                    added,
                    add_entity!(
                        g,
                        Symbol(item[1]),
                        Symbol(item[2]);
                        label = String(item[3]),
                        properties = item[4],
                        provenance = provenance,
                        strict = strict,
                    ),
                )
            elseif n == 5
                item_prov = item[5] === nothing ? provenance : item[5]::EntryProvenance
                push!(
                    added,
                    add_entity!(
                        g,
                        Symbol(item[1]),
                        Symbol(item[2]);
                        label = String(item[3]),
                        properties = item[4],
                        provenance = item_prov,
                        strict = strict,
                    ),
                )
            else
                throw(KGSchemaError("Tuple in add_entities! must have 2, 3, 4, or 5 elements"))
            end
        else
            throw(
                KGSchemaError(
                    "add_entities! expects EcoEntity or Tuple items; got $(typeof(item))",
                ),
            )
        end
    end
    return added
end

function _insert_directed_edge!(
        g::EcoKnowledgeGraph,
        subject::Symbol,
        relation::Symbol,
        object::Symbol,
        props::Dict{Symbol, Any},
        prov::Union{Nothing, EntryProvenance} = nothing,
    )::EcoEdge
    key = (subject, relation, object)
    existing_idx = get(g.edge_index, key, 0)
    if existing_idx != 0
        old = g.edges[existing_idx]
        merged = copy(old.properties)
        for (k, v) in props
            merged[k] = v
        end
        resolved_prov = prov !== nothing ? prov : old.provenance
        updated = EcoEdge(subject, relation, object, merged, resolved_prov)
        g.edges[existing_idx] = updated
        return updated
    end
    edge = EcoEdge(subject, relation, object, props, prov)
    push!(g.edges, edge)
    g.edge_index[key] = length(g.edges)
    out_map = get!(Dict{Symbol, Vector{Symbol}}, g.out_adj, subject)
    push!(get!(Vector{Symbol}, out_map, relation), object)
    in_map = get!(Dict{Symbol, Vector{Symbol}}, g.in_adj, object)
    push!(get!(Vector{Symbol}, in_map, relation), subject)
    return edge
end

"""
    add_relation!(g::EcoKnowledgeGraph, subject::Symbol, relation::Symbol, object::Symbol;
                  properties = nothing,
                  provenance::Union{Nothing, EntryProvenance} = nothing,
                  strict::Bool = false) -> EcoEdge

Add a directed relation `subject --relation--> object` between existing entities in `g`,
optionally attaching per-entry [`EntryProvenance`](@ref) `provenance`. If `g.schema`
marks `relation` as `symmetric = true`, the reverse edge `object --relation--> subject`
is inserted automatically with the same properties and provenance. Throws
[`KGSchemaError`](@ref) if either endpoint is absent or (when `strict == true`) if the
relation violates `g.schema`.
"""
function add_relation!(
        g::EcoKnowledgeGraph,
        subject::Symbol,
        relation::Symbol,
        object::Symbol;
        properties = nothing,
        provenance::Union{Nothing, EntryProvenance} = nothing,
        strict::Bool = false,
    )::EcoEdge
    haskey(g.entities, subject) ||
        throw(KGSchemaError("Cannot add relation :$(relation): unknown subject :$(subject)"))
    haskey(g.entities, object) ||
        throw(KGSchemaError("Cannot add relation :$(relation): unknown object :$(object)"))

    is_sym = false
    if g.schema !== nothing
        rspec = get(g.schema.relation_index, relation, nothing)
        if rspec === nothing
            if strict
                throw(
                    KGSchemaError(
                        "Relation :$(relation) is not declared in schema :$(g.schema.name)",
                    ),
                )
            end
        else
            is_sym = rspec.symmetric
            if strict
                sk = g.entities[subject].kind
                ok = g.entities[object].kind
                if rspec.domain !== :Any && sk !== rspec.domain
                    throw(
                        KGSchemaError(
                            "Relation :$(relation) expects domain :$(rspec.domain), got :$(sk) for :$(subject)",
                        ),
                    )
                end
                if rspec.range !== :Any && ok !== rspec.range
                    throw(
                        KGSchemaError(
                            "Relation :$(relation) expects range :$(rspec.range), got :$(ok) for :$(object)",
                        ),
                    )
                end
            end
        end
    end

    pdict = _to_prop_dict(properties)
    edge = _insert_directed_edge!(g, subject, relation, object, pdict, provenance)
    if is_sym && subject !== object
        _insert_directed_edge!(g, object, relation, subject, copy(pdict), provenance)
    end
    return edge
end

"""
    set_property!(g::EcoKnowledgeGraph, entity_id::Symbol, prop::Symbol, value) -> EcoEntity

Set scalar or metadata property `prop => value` on entity `entity_id` in `g`. Throws
[`KGSchemaError`](@ref) if `entity_id` does not exist in `g`.
"""
function set_property!(
        g::EcoKnowledgeGraph,
        entity_id::Symbol,
        prop::Symbol,
        value,
    )::EcoEntity
    ent = get(g.entities, entity_id, nothing)
    ent === nothing && throw(KGSchemaError("Unknown entity :$(entity_id) in graph :$(g.name)"))
    ent.properties[prop] = value
    return ent
end

function _rebuild_edge_indices!(g::EcoKnowledgeGraph)::Nothing
    empty!(g.edge_index)
    for id in g.entity_order
        g.out_adj[id] = Dict{Symbol, Vector{Symbol}}()
        g.in_adj[id] = Dict{Symbol, Vector{Symbol}}()
    end
    for (idx, e) in enumerate(g.edges)
        g.edge_index[(e.subject, e.relation, e.object)] = idx
        out_map = get!(Dict{Symbol, Vector{Symbol}}, g.out_adj, e.subject)
        push!(get!(Vector{Symbol}, out_map, e.relation), e.object)
        in_map = get!(Dict{Symbol, Vector{Symbol}}, g.in_adj, e.object)
        push!(get!(Vector{Symbol}, in_map, e.relation), e.subject)
    end
    return nothing
end

"""
    remove_entity!(g::EcoKnowledgeGraph, entity_id::Symbol) -> Bool

Remove entity `entity_id` and all incident relations from `g`. Returns `true` if the
entity was present and removed, `false` otherwise.
"""
function remove_entity!(g::EcoKnowledgeGraph, entity_id::Symbol)::Bool
    ent = get(g.entities, entity_id, nothing)
    ent === nothing && return false
    delete!(g.entities, entity_id)
    filter!(!=(entity_id), g.entity_order)
    kind_vec = get(g.by_kind, ent.kind, nothing)
    if kind_vec !== nothing
        filter!(!=(entity_id), kind_vec)
        isempty(kind_vec) && delete!(g.by_kind, ent.kind)
    end
    delete!(g.out_adj, entity_id)
    delete!(g.in_adj, entity_id)
    new_edges = EcoEdge[]
    for e in g.edges
        if e.subject !== entity_id && e.object !== entity_id
            push!(new_edges, e)
        end
    end
    g.edges = new_edges
    _rebuild_edge_indices!(g)
    return true
end

"""
    remove_relation!(g::EcoKnowledgeGraph, subject::Symbol, relation::Symbol, object::Symbol) -> Bool

Remove the directed relation `(subject, relation, object)` from `g`. Returns `true` if the
edge existed and was removed, `false` otherwise.
"""
function remove_relation!(
        g::EcoKnowledgeGraph,
        subject::Symbol,
        relation::Symbol,
        object::Symbol,
    )::Bool
    key = (subject, relation, object)
    idx = get(g.edge_index, key, 0)
    idx == 0 && return false
    deleteat!(g.edges, idx)
    _rebuild_edge_indices!(g)
    return true
end

"""
    has_entity(g::EcoKnowledgeGraph, entity_id::Symbol) -> Bool

Return `true` if `entity_id` exists in `g`.
"""
@inline has_entity(g::EcoKnowledgeGraph, entity_id::Symbol)::Bool =
    haskey(g.entities, entity_id)

"""
    has_relation(g::EcoKnowledgeGraph, subject::Symbol, relation::Symbol, object::Symbol) -> Bool

Return `true` if directed relation `subject --relation--> object` exists in `g`.
"""
@inline function has_relation(
        g::EcoKnowledgeGraph,
        subject::Symbol,
        relation::Symbol,
        object::Symbol,
    )::Bool
    return haskey(g.edge_index, (subject, relation, object))
end

"""
    entity(g::EcoKnowledgeGraph, entity_id::Symbol) -> EcoEntity

Retrieve the [`EcoEntity`](@ref) with identifier `entity_id` from `g`, throwing
[`KGSchemaError`](@ref) if absent.
"""
function entity(g::EcoKnowledgeGraph, entity_id::Symbol)::EcoEntity
    ent = get(g.entities, entity_id, nothing)
    ent === nothing && throw(KGSchemaError("Unknown entity :$(entity_id) in graph :$(g.name)"))
    return ent
end

"""
    entities(g::EcoKnowledgeGraph; kind::Union{Nothing, Symbol} = nothing) -> Vector{EcoEntity}

Return all entities in `g` in deterministic insertion order, optionally filtered to
entity class `kind`.
"""
function entities(
        g::EcoKnowledgeGraph;
        kind::Union{Nothing, Symbol} = nothing,
    )::Vector{EcoEntity}
    if kind === nothing
        return EcoEntity[g.entities[id] for id in g.entity_order]
    end
    ids = get(g.by_kind, kind, nothing)
    ids === nothing && return EcoEntity[]
    return EcoEntity[g.entities[id] for id in ids]
end

"""
    relations(g::EcoKnowledgeGraph;
              relation::Union{Nothing, Symbol} = nothing,
              subject::Union{Nothing, Symbol} = nothing,
              object::Union{Nothing, Symbol} = nothing) -> Vector{EcoEdge}

Return all [`EcoEdge`](@ref)s in `g` matching the optional `relation`, `subject`, and
`object` filters.
"""
function relations(
        g::EcoKnowledgeGraph;
        relation::Union{Nothing, Symbol} = nothing,
        subject::Union{Nothing, Symbol} = nothing,
        object::Union{Nothing, Symbol} = nothing,
    )::Vector{EcoEdge}
    out = EcoEdge[]
    for e in g.edges
        relation !== nothing && e.relation !== relation && continue
        subject !== nothing && e.subject !== subject && continue
        object !== nothing && e.object !== object && continue
        push!(out, e)
    end
    return out
end

"""
    neighbors(g::EcoKnowledgeGraph, entity_id::Symbol,
              relation::Union{Nothing, Symbol} = nothing) -> Vector{Symbol}

Return outgoing target entity IDs linked from `entity_id`, optionally restricted to
`relation`. Throws [`KGSchemaError`](@ref) if `entity_id` is absent from `g`.
"""
function neighbors(
        g::EcoKnowledgeGraph,
        entity_id::Symbol,
        relation::Union{Nothing, Symbol} = nothing,
    )::Vector{Symbol}
    haskey(g.entities, entity_id) ||
        throw(KGSchemaError("Unknown entity :$(entity_id) in graph :$(g.name)"))
    out_map = g.out_adj[entity_id]
    if relation !== nothing
        vec = get(out_map, relation, nothing)
        return vec === nothing ? Symbol[] : copy(vec)
    end
    seen = Set{Symbol}()
    res = Symbol[]
    for rel in sort!(collect(keys(out_map)))
        for dst in out_map[rel]
            if dst ∉ seen
                push!(seen, dst)
                push!(res, dst)
            end
        end
    end
    return res
end

"""
    predecessors(g::EcoKnowledgeGraph, entity_id::Symbol,
                 relation::Union{Nothing, Symbol} = nothing) -> Vector{Symbol}

Return incoming source entity IDs linking to `entity_id`, optionally restricted to
`relation`. Throws [`KGSchemaError`](@ref) if `entity_id` is absent from `g`.
"""
function predecessors(
        g::EcoKnowledgeGraph,
        entity_id::Symbol,
        relation::Union{Nothing, Symbol} = nothing,
    )::Vector{Symbol}
    haskey(g.entities, entity_id) ||
        throw(KGSchemaError("Unknown entity :$(entity_id) in graph :$(g.name)"))
    in_map = g.in_adj[entity_id]
    if relation !== nothing
        vec = get(in_map, relation, nothing)
        return vec === nothing ? Symbol[] : copy(vec)
    end
    seen = Set{Symbol}()
    res = Symbol[]
    for rel in sort!(collect(keys(in_map)))
        for src in in_map[rel]
            if src ∉ seen
                push!(seen, src)
                push!(res, src)
            end
        end
    end
    return res
end

"""
    subgraph(g::EcoKnowledgeGraph;
             entity_ids = nothing,
             kinds = nothing,
             relations = nothing,
             include_isolated::Bool = true,
             name::Symbol = Symbol(g.name, :_sub)) -> EcoKnowledgeGraph

Extract an induced or relation-filtered subgraph from `g`.

- If `entity_ids` is supplied, restricts nodes to those IDs.
- If `kinds` is supplied, restricts nodes to those entity kinds.
- If `relations` is supplied, retains only edges whose `relation` is in `relations` (and
  when `include_isolated == false`, retains only endpoints participating in those edges).
"""
function subgraph(
        g::EcoKnowledgeGraph;
        entity_ids = nothing,
        kinds = nothing,
        relations = nothing,
        include_isolated::Bool = true,
        name::Symbol = Symbol(g.name, :_sub),
    )::EcoKnowledgeGraph
    id_filter = entity_ids === nothing ? nothing : Set{Symbol}(Symbol(x) for x in entity_ids)
    kind_filter = kinds === nothing ? nothing : Set{Symbol}(Symbol(x) for x in kinds)
    rel_filter = relations === nothing ? nothing : Set{Symbol}(Symbol(x) for x in relations)

    kept_nodes = Set{Symbol}()
    for id in g.entity_order
        id_filter !== nothing && !(id in id_filter) && continue
        ent = g.entities[id]
        kind_filter !== nothing && !(ent.kind in kind_filter) && continue
        push!(kept_nodes, id)
    end

    kept_edges = EcoEdge[]
    edge_endpoints = Set{Symbol}()
    for e in g.edges
        rel_filter !== nothing && !(e.relation in rel_filter) && continue
        if (e.subject in kept_nodes) && (e.object in kept_nodes)
            push!(kept_edges, copy(e))
            push!(edge_endpoints, e.subject)
            push!(edge_endpoints, e.object)
        end
    end

    final_nodes = if include_isolated || rel_filter === nothing
        kept_nodes
    else
        edge_endpoints
    end

    sub = EcoKnowledgeGraph(
        name;
        schema = g.schema,
        evidence_ledger = g.evidence_ledger,
        commitment_ledger = g.commitment_ledger,
    )
    for id in g.entity_order
        id in final_nodes && add_entity!(sub, copy(g.entities[id]))
    end
    for e in kept_edges
        if has_entity(sub, e.subject) && has_entity(sub, e.object)
            _insert_directed_edge!(
                sub,
                e.subject,
                e.relation,
                e.object,
                e.properties,
                e.provenance,
            )
        end
    end
    return sub
end

"""
    graph_summary(g::EcoKnowledgeGraph) -> NamedTuple

Return a structured summary of `g`, including entity and relation counts, total property
assertions, per-kind entity counts, per-relation edge counts, and attached schema/ledger
flags.
"""
function graph_summary(g::EcoKnowledgeGraph)
    ecounts = Dict{Symbol, Int}()
    n_props = 0
    for id in g.entity_order
        ent = g.entities[id]
        ecounts[ent.kind] = get(ecounts, ent.kind, 0) + 1
        n_props += length(ent.properties)
    end
    rcounts = Dict{Symbol, Int}()
    for e in g.edges
        rcounts[e.relation] = get(rcounts, e.relation, 0) + 1
    end
    return (;
        name = g.name,
        n_entities = length(g.entity_order),
        n_relations = length(g.edges),
        n_properties = n_props,
        entity_counts = ecounts,
        relation_counts = rcounts,
        has_schema = g.schema !== nothing,
        has_evidence_ledger = g.evidence_ledger !== nothing,
        has_commitment_ledger = g.commitment_ledger !== nothing,
    )
end

"""
    entity_profile(g::EcoKnowledgeGraph, entity_id::Symbol) -> NamedTuple

Return a concise bounded description (CBD) for `entity_id`, containing:
- `entity::EcoEntity`: the entity record,
- `properties::Dict{Symbol, Any}`: shallow copy of scalar properties,
- `outgoing::Vector{EcoEdge}`: all outgoing edges from `entity_id`,
- `incoming::Vector{EcoEdge}`: all incoming edges to `entity_id`.
"""
function entity_profile(g::EcoKnowledgeGraph, entity_id::Symbol)
    ent = entity(g, entity_id)
    outgoing = relations(g; subject = entity_id)
    incoming = relations(g; object = entity_id)
    return (;
        entity = ent,
        properties = copy(ent.properties),
        outgoing = outgoing,
        incoming = incoming,
    )
end
