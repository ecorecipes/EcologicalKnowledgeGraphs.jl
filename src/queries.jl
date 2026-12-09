# Multi-hop SPARQL-style property-path expressions, entity filtering, and aggregation.

"""
    PathExpr

Abstract supertype for compositional multi-hop path expressions evaluated on an
[`EcoKnowledgeGraph`](@ref) via [`path_query`](@ref) and [`path_pairs`](@ref):

- [`EdgeStep`](@ref): single forward edge step (`rel`)
- [`InvStep`](@ref): single inverse edge step (`^rel`)
- [`PlusPath`](@ref): one or more repetitions (`expr+`)
- [`StarPath`](@ref): zero or more repetitions (`expr*`)
- [`SeqPath`](@ref): sequential composition (`a / b`)
- [`AltPath`](@ref): alternation / union (`a | b`)
"""
abstract type PathExpr end

"""
    EdgeStep(relation::Symbol) <: PathExpr

Single forward relation traversal `u --relation--> v`.
"""
struct EdgeStep <: PathExpr
    relation::Symbol
end

"""
    InvStep(relation::Symbol) <: PathExpr

Single inverse relation traversal `u <--relation-- v` (SPARQL `^relation`).
"""
struct InvStep <: PathExpr
    relation::Symbol
end

"""
    PlusPath(inner::PathExpr) <: PathExpr

Cycle-safe one-or-more repetition (`inner+`) of a [`PathExpr`](@ref).
"""
struct PlusPath <: PathExpr
    inner::PathExpr
end

"""
    StarPath(inner::PathExpr) <: PathExpr

Cycle-safe zero-or-more repetition (`inner*`) of a [`PathExpr`](@ref).
"""
struct StarPath <: PathExpr
    inner::PathExpr
end

"""
    SeqPath(steps::AbstractVector{<:PathExpr}) <: PathExpr
    SeqPath(steps::PathExpr...) <: PathExpr

Sequential path composition (`step_1 / step_2 / ...`).
"""
struct SeqPath <: PathExpr
    steps::Vector{PathExpr}
    function SeqPath(steps::AbstractVector{<:PathExpr})
        isempty(steps) && throw(KGValidationError("SeqPath requires at least one step"))
        return new(PathExpr[s for s in steps])
    end
end

SeqPath(steps::PathExpr...) = SeqPath(PathExpr[s for s in steps])

"""
    AltPath(branches::AbstractVector{<:PathExpr}) <: PathExpr
    AltPath(branches::PathExpr...) <: PathExpr

Path alternation / union (`branch_1 | branch_2 | ...`).
"""
struct AltPath <: PathExpr
    branches::Vector{PathExpr}
    function AltPath(branches::AbstractVector{<:PathExpr})
        isempty(branches) && throw(KGValidationError("AltPath requires at least one branch"))
        return new(PathExpr[b for b in branches])
    end
end

AltPath(branches::PathExpr...) = AltPath(PathExpr[b for b in branches])

@inline _as_path_expr(e::PathExpr)::PathExpr = e
@inline _as_path_expr(rel::Symbol)::PathExpr = EdgeStep(rel)

"""
    inv_step(relation::Symbol) -> InvStep

Ergonomic constructor for an inverse relation step (`^relation`).
"""
inv_step(relation::Symbol)::InvStep = InvStep(relation)

"""
    one_or_more(step::Union{PathExpr, Symbol}) -> PlusPath

Ergonomic constructor for one-or-more path repetition (`step+`).
"""
one_or_more(step::Union{PathExpr, Symbol})::PlusPath = PlusPath(_as_path_expr(step))

"""
    zero_or_more(step::Union{PathExpr, Symbol}) -> StarPath

Ergonomic constructor for zero-or-more path repetition (`step*`).
"""
zero_or_more(step::Union{PathExpr, Symbol})::StarPath = StarPath(_as_path_expr(step))

"""
    path_seq(steps::Union{PathExpr, Symbol}...) -> SeqPath

Construct a [`SeqPath`](@ref) from two or more [`PathExpr`](@ref) or relation `Symbol`s.
"""
function path_seq(steps::Union{PathExpr, Symbol}...)::SeqPath
    return SeqPath(PathExpr[_as_path_expr(s) for s in steps])
end

"""
    path_alt(branches::Union{PathExpr, Symbol}...) -> AltPath

Construct an [`AltPath`](@ref) from two or more [`PathExpr`](@ref) or relation `Symbol`s.
"""
function path_alt(branches::Union{PathExpr, Symbol}...)::AltPath
    return AltPath(PathExpr[_as_path_expr(b) for b in branches])
end

function Base.:/(a::PathExpr, b::PathExpr)::SeqPath
    left = a isa SeqPath ? a.steps : PathExpr[a]
    right = b isa SeqPath ? b.steps : PathExpr[b]
    return SeqPath(vcat(left, right))
end

function Base.:|(a::PathExpr, b::PathExpr)::AltPath
    left = a isa AltPath ? a.branches : PathExpr[a]
    right = b isa AltPath ? b.branches : PathExpr[b]
    return AltPath(vcat(left, right))
end

function _eval_path_set(
        g::EcoKnowledgeGraph,
        starts::Vector{Symbol},
        expr::EdgeStep,
    )::Vector{Symbol}
    seen = Set{Symbol}()
    out = Symbol[]
    for u in starts
        out_map = get(g.out_adj, u, nothing)
        out_map === nothing && continue
        tgts = get(out_map, expr.relation, nothing)
        tgts === nothing && continue
        for v in tgts
            if v ∉ seen
                push!(seen, v)
                push!(out, v)
            end
        end
    end
    return out
end

function _eval_path_set(
        g::EcoKnowledgeGraph,
        starts::Vector{Symbol},
        expr::InvStep,
    )::Vector{Symbol}
    seen = Set{Symbol}()
    out = Symbol[]
    for u in starts
        in_map = get(g.in_adj, u, nothing)
        in_map === nothing && continue
        srcs = get(in_map, expr.relation, nothing)
        srcs === nothing && continue
        for v in srcs
            if v ∉ seen
                push!(seen, v)
                push!(out, v)
            end
        end
    end
    return out
end

function _eval_path_set(
        g::EcoKnowledgeGraph,
        starts::Vector{Symbol},
        expr::SeqPath,
    )::Vector{Symbol}
    cur = starts
    for step in expr.steps
        isempty(cur) && return Symbol[]
        cur = _eval_path_set(g, cur, step)
    end
    return cur
end

function _eval_path_set(
        g::EcoKnowledgeGraph,
        starts::Vector{Symbol},
        expr::AltPath,
    )::Vector{Symbol}
    seen = Set{Symbol}()
    out = Symbol[]
    for branch in expr.branches
        for v in _eval_path_set(g, starts, branch)
            if v ∉ seen
                push!(seen, v)
                push!(out, v)
            end
        end
    end
    return out
end

function _eval_path_set(
        g::EcoKnowledgeGraph,
        starts::Vector{Symbol},
        expr::PlusPath,
    )::Vector{Symbol}
    visited = Set{Symbol}()
    out = Symbol[]
    frontier = _eval_path_set(g, starts, expr.inner)
    while !isempty(frontier)
        next_batch = Symbol[]
        for v in frontier
            if v ∉ visited
                push!(visited, v)
                push!(out, v)
                push!(next_batch, v)
            end
        end
        isempty(next_batch) && break
        frontier = _eval_path_set(g, next_batch, expr.inner)
    end
    return out
end

function _eval_path_set(
        g::EcoKnowledgeGraph,
        starts::Vector{Symbol},
        expr::StarPath,
    )::Vector{Symbol}
    visited = Set{Symbol}()
    out = Symbol[]
    frontier = Symbol[]
    for u in starts
        if u ∉ visited
            push!(visited, u)
            push!(out, u)
            push!(frontier, u)
        end
    end
    while !isempty(frontier)
        stepped = _eval_path_set(g, frontier, expr.inner)
        next_batch = Symbol[]
        for v in stepped
            if v ∉ visited
                push!(visited, v)
                push!(out, v)
                push!(next_batch, v)
            end
        end
        frontier = next_batch
    end
    return out
end

"""
    path_query(g::EcoKnowledgeGraph, start_entity::Symbol, expr::PathExpr) -> Vector{Symbol}

Evaluate multi-hop property-path expression `expr` starting from `start_entity` in `g`,
returning all reachable entity IDs sorted canonically. Throws [`KGSchemaError`](@ref) if
`start_entity` does not exist in `g`.
"""
function path_query(
        g::EcoKnowledgeGraph,
        start_entity::Symbol,
        expr::PathExpr,
    )::Vector{Symbol}
    has_entity(g, start_entity) ||
        throw(KGSchemaError("Unknown start entity :$(start_entity) in graph :$(g.name)"))
    res = _eval_path_set(g, Symbol[start_entity], expr)
    sort!(res)
    return res
end

"""
    path_pairs(g::EcoKnowledgeGraph, expr::PathExpr;
               start_kind::Union{Nothing, Symbol} = nothing,
               end_kind::Union{Nothing, Symbol} = nothing) -> Vector{Tuple{Symbol, Symbol}}

Return all canonically sorted `(source, target)` entity-ID pairs in `g` connected by
[`PathExpr`](@ref) `expr`, optionally restricted to `start_kind` and `end_kind`.
"""
function path_pairs(
        g::EcoKnowledgeGraph,
        expr::PathExpr;
        start_kind::Union{Nothing, Symbol} = nothing,
        end_kind::Union{Nothing, Symbol} = nothing,
    )::Vector{Tuple{Symbol, Symbol}}
    starts = start_kind === nothing ? g.entity_order :
        get(g.by_kind, start_kind, Symbol[])
    pairs_out = Tuple{Symbol, Symbol}[]
    for u in starts
        targets = _eval_path_set(g, Symbol[u], expr)
        for v in targets
            if end_kind === nothing || g.entities[v].kind === end_kind
                push!(pairs_out, (u, v))
            end
        end
    end
    sort!(pairs_out)
    return pairs_out
end

"""
    filter_entities(g::EcoKnowledgeGraph, kind::Union{Nothing, Symbol} = nothing;
                    predicates...) -> Vector{EcoEntity}

Filter entities in `g` (optionally restricted to `kind`) by property predicates supplied
as keyword arguments. For each `prop = cond`:
- if `cond` is a `Function`, retains entities possessing `prop` where `cond(val) == true`;
- otherwise retains entities possessing `prop` with `val == cond`.
"""
function filter_entities(
        g::EcoKnowledgeGraph,
        kind::Union{Nothing, Symbol} = nothing;
        predicates...,
    )::Vector{EcoEntity}
    candidates = entities(g; kind = kind)
    isempty(predicates) && return candidates
    out = EcoEntity[]
    for ent in candidates
        matched = true
        for (prop, cond) in pairs(predicates)
            if !haskey(ent.properties, prop)
                matched = false
                break
            end
            val = ent.properties[prop]
            ok = cond isa Function ? Bool(cond(val)) : (val == cond)
            if !ok
                matched = false
                break
            end
        end
        matched && push!(out, ent)
    end
    return out
end

function _entity_group_keys(g::EcoKnowledgeGraph, ent::EcoEntity, group_prop::Symbol)::Vector{Any}
    if haskey(ent.properties, group_prop)
        return Any[ent.properties[group_prop]]
    end
    tgts = neighbors(g, ent.id, group_prop)
    isempty(tgts) && return Any[]
    return Any[t for t in tgts]
end

"""
    aggregate_by(g::EcoKnowledgeGraph, kind::Symbol, group_prop::Symbol, value_prop::Symbol;
                 agg = sum) -> Dict{Any, Any}

Group entities of class `kind` by `group_prop` (matching either a scalar property or an
outgoing relation name such as `:observed_species` or `:observed_at`), collect their
`value_prop` values, and reduce each group with `agg` (default `sum`).
"""
function aggregate_by(
        g::EcoKnowledgeGraph,
        kind::Symbol,
        group_prop::Symbol,
        value_prop::Symbol;
        agg = sum,
    )::Dict{Any, Any}
    buckets = Dict{Any, Vector{Any}}()
    for ent in entities(g; kind = kind)
        haskey(ent.properties, value_prop) || continue
        v = ent.properties[value_prop]
        gkeys = _entity_group_keys(g, ent, group_prop)
        for gk in gkeys
            push!(get!(Vector{Any}, buckets, gk), v)
        end
    end
    out = Dict{Any, Any}()
    for (gk, vals) in buckets
        out[gk] = agg(vals)
    end
    return out
end
