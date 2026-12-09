module EcologicalKnowledgeGraphsLogicalNetworksExt

using EcologicalKnowledgeGraphs: BBNetModel, EcoKnowledgeGraph, KGValidationError, entities
using LogicalEcologicalNetworks: BooleanExpr, BooleanNetwork, BooleanRule,
    SignedRankedNetwork, band, bconst, bnot, bor, bvar, dnf_expr

function _build_weighted_boolean_rule(
        target::Symbol,
        regs::Vector{Symbol},
        weights::Vector{Int},
        threshold::Float64,
    )::BooleanRule
    d = length(regs)
    if d == 0
        # Exogenous / root node maintains its own state.
        return BooleanRule(target, bvar(target))
    end
    has_pos = any(>(0), weights)
    has_neg = any(<(0), weights)

    if d <= 12
        nrows = 1 << d
        tbl = Vector{Bool}(undef, nrows)
        for mask in 0:(nrows - 1)
            score = 0.0
            for k in 1:d
                bit = ((mask >> (k - 1)) & 1) == 1
                if weights[k] > 0
                    score += bit ? Float64(weights[k]) : 0.0
                else
                    # Suppressors pull downward when active
                    score += bit ? Float64(weights[k]) : 0.0
                end
            end
            if has_pos
                # Needs net positive activation strictly above threshold (or >= threshold)
                tbl[mask + 1] = score > threshold
            elseif has_neg
                # Purely suppressed node (e.g. prey/algae with intrinsic persistence):
                # active unless total suppression overwhelms intrinsic persistence threshold.
                eff_thresh = threshold == 0.0 ? -0.5 * sum(abs, weights) : threshold
                tbl[mask + 1] = score >= eff_thresh
            else
                tbl[mask + 1] = true
            end
        end
        ex = dnf_expr(tbl, regs)
        return BooleanRule(target, regs, tbl, ex)
    end

    # High in-degree fallback preserving exact monotone signs.
    pos_lits = BooleanExpr[bvar(regs[k]) for k in 1:d if weights[k] > 0]
    neg_lits = BooleanExpr[bnot(bvar(regs[k])) for k in 1:d if weights[k] < 0]
    expr = if !isempty(pos_lits) && !isempty(neg_lits)
        band(BooleanExpr[bor(pos_lits), band(neg_lits)])
    elseif !isempty(pos_lits)
        bor(pos_lits)
    elseif !isempty(neg_lits)
        band(neg_lits)
    else
        bconst(true)
    end
    return BooleanRule(target, expr; regulators = regs)
end

function _to_boolean_network(
        model::BBNetModel;
        threshold::Real = 0.0,
        state_meaning::Symbol = :functional_level,
        boundary_mode::Symbol = :open_immigration,
    )::BooleanNetwork
    n = length(model.node_ids)
    th = Float64(threshold)
    rules = Vector{BooleanRule}(undef, n)
    for j in 1:n
        regs = Symbol[]
        weights = Int[]
        for i in 1:n
            w = model.interaction_matrix[i, j]
            if w !== nothing && w != 0
                push!(regs, model.node_ids[i])
                push!(weights, w)
            end
        end
        rules[j] = _build_weighted_boolean_rule(model.node_ids[j], regs, weights, th)
    end
    return BooleanNetwork(
        model.node_ids,
        Symbol[],
        rules;
        state_meaning = state_meaning,
        boundary_mode = boundary_mode,
        name = String(model.name),
    )
end

function _to_boolean_network(
        g::EcoKnowledgeGraph,
        relation::Symbol;
        polarity::Symbol = :positive,
        combinator::Symbol = :or,
        kind::Union{Nothing, Symbol} = nothing,
        state_meaning::Symbol = :functional_level,
        boundary_mode::Symbol = :open_immigration,
    )::BooleanNetwork
    polarity in (:positive, :negative) ||
        throw(KGValidationError("polarity must be :positive or :negative, got :$(polarity)"))
    combinator in (:or, :and) ||
        throw(KGValidationError("combinator must be :or or :and, got :$(combinator)"))

    ents = entities(g; kind = kind)
    isempty(ents) && throw(KGValidationError("No entities found for BooleanNetwork conversion"))
    vars = Symbol[e.id for e in ents]
    var_set = Set{Symbol}(vars)
    incoming = Dict{Symbol, Vector{Symbol}}(v => Symbol[] for v in vars)

    for e in g.edges
        e.relation === relation || continue
        if (e.subject in var_set) && (e.object in var_set)
            push!(incoming[e.object], e.subject)
        end
    end

    rules = Vector{BooleanRule}(undef, length(vars))
    for (idx, v) in enumerate(vars)
        regs = unique(incoming[v])
        if isempty(regs)
            rules[idx] = BooleanRule(v, bvar(v))
        else
            lits = BooleanExpr[
                polarity === :positive ? bvar(r) : bnot(bvar(r)) for r in regs
            ]
            expr = combinator === :or ? bor(lits) : band(lits)
            rules[idx] = BooleanRule(v, expr; regulators = regs)
        end
    end

    return BooleanNetwork(
        vars,
        Symbol[],
        rules;
        state_meaning = state_meaning,
        boundary_mode = boundary_mode,
        name = "$(g.name)_$(relation)",
    )
end

@inline function _scale_rank_to_3(w::Int)::Int
    w == 0 && return 0
    a = abs(w)
    r = a >= 3 ? 3 : a
    return w > 0 ? r : -r
end

function _to_signed_ranked_network(
        model::BBNetModel;
        scale_to_3::Bool = false,
        scope::Symbol = :target,
    )::SignedRankedNetwork
    n = length(model.node_ids)
    S = zeros(Int, n, n)
    ind = falses(n, n)
    R = Matrix{Union{Nothing, Int}}(nothing, n, n)
    for i in 1:n, j in 1:n
        w = model.interaction_matrix[i, j]
        w === nothing && continue
        S[i, j] = sign(w)
        R[i, j] = scale_to_3 ? _scale_rank_to_3(w) : w
    end
    return SignedRankedNetwork(
        model.node_ids,
        S;
        semantics = :edge_rank,
        indeterminate = ind,
        ranks = R,
        scope = scope,
        max_rank = scale_to_3 ? 3 : 4,
        name = String(model.name),
    )
end

end # module EcologicalKnowledgeGraphsLogicalNetworksExt
