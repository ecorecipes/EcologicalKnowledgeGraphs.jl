module EcologicalKnowledgeGraphsBayesianNetworksExt

using BayesianNetworks: BayesModel, bayesnet, bind_cpt
using EcologicalKnowledgeGraphs: BBNetModel, KGValidationError, _find_cycle_edges,
    _normalize_bbnet_priors, acyclic_bbnet, bbnet_scale_to_prob

@inline _logistic(x::Float64)::Float64 = 1.0 / (1.0 + exp(-x))

@inline function _weight_logit(w::Int, cpt_mode::Symbol, beta::Float64)::Float64
    if cpt_mode === :bbnet_logodds
        p = bbnet_scale_to_prob(w)
        return beta * log(p / (1.0 - p))
    else
        return beta * (Float64(w) / 4.0)
    end
end

function _build_binary_cpt(
        parent_weights::Vector{Int},
        cpt_mode::Symbol,
        beta::Float64,
        base_logit::Float64,
    )::Array{Float64}
    k = length(parent_weights)
    dims = ntuple(i -> 2, k + 1)
    tbl = Array{Float64}(undef, dims)
    parent_dims = ntuple(_ -> 2, k)
    for ci in CartesianIndices(parent_dims)
        eta = base_logit
        for r in 1:k
            # state 1 = :low (-1), state 2 = :high (+1)
            s_r = ci[r] == 2 ? 1.0 : -1.0
            eta += s_r * _weight_logit(parent_weights[r], cpt_mode, beta)
        end
        p_high = _logistic(eta)
        tbl[ci, 1] = 1.0 - p_high
        tbl[ci, 2] = p_high
    end
    return tbl
end

function _to_bayesian_network(
        model::BBNetModel;
        priors = nothing,
        break_cycles::Bool = false,
        drop_edges = nothing,
        cpt_mode::Symbol = :bbnet_logodds,
        beta::Real = 1.0,
        base_logit::Real = 0.0,
        states::Tuple{Symbol, Symbol} = (:low, :high),
    )::BayesModel
    cpt_mode in (:bbnet_logodds, :logistic) ||
        throw(
        KGValidationError(
            "cpt_mode must be :bbnet_logodds or :logistic; got :$(cpt_mode)",
        ),
    )
    bf = Float64(beta)
    bl = Float64(base_logit)
    (isfinite(bf) && bf > 0.0) ||
        throw(KGValidationError("beta must be positive and finite, got $(beta)"))
    isfinite(bl) ||
        throw(KGValidationError("base_logit must be finite, got $(base_logit)"))

    cyc = _find_cycle_edges(model.interaction_matrix)
    work_model = if !isempty(cyc)
        if !break_cycles && drop_edges === nothing
            witness = join(
                ["$(model.node_ids[i])->$(model.node_ids[j])" for (i, j) in cyc],
                ", ",
            )
            throw(
                KGValidationError(
                    "BBNetModel :$(model.name) contains directed cycles ($(witness)); " *
                        "a static Bayesian network must be acyclic. Pass `break_cycles = true`, " *
                        "supply explicit `drop_edges`, or call `acyclic_bbnet(model)` first.",
                ),
            )
        end
        first(acyclic_bbnet(model; drop_edges = drop_edges))
    elseif drop_edges !== nothing
        first(acyclic_bbnet(model; drop_edges = drop_edges))
    else
        model
    end

    n = length(work_model.node_ids)
    prior_ints = priors === nothing ? zeros(Int, n) : _normalize_bbnet_priors(work_model, priors)
    st_vec = Symbol[states[1], states[2]]

    var_specs = Pair{Symbol, Vector{Symbol}}[id => st_vec for id in work_model.node_ids]
    mechs = Pair{Symbol, Tuple}[]
    parent_weights_map = Dict{Symbol, Vector{Int}}()

    for j in 1:n
        dst = work_model.node_ids[j]
        p_syms = Symbol[]
        p_ws = Int[]
        for i in 1:n
            w = work_model.interaction_matrix[i, j]
            if w !== nothing && w != 0
                push!(p_syms, work_model.node_ids[i])
                push!(p_ws, w)
            end
        end
        if !isempty(p_syms)
            push!(mechs, dst => Tuple(p_syms))
            parent_weights_map[dst] = p_ws
        end
    end

    bn = bayesnet(var_specs...; mechanisms = mechs)
    bm = BayesModel(bn)

    cpt_pairs = Pair{Symbol, AbstractArray}[]
    for j in 1:n
        node = work_model.node_ids[j]
        if haskey(parent_weights_map, node)
            tbl = _build_binary_cpt(parent_weights_map[node], cpt_mode, bf, bl)
            push!(cpt_pairs, node => tbl)
        else
            p_high = bbnet_scale_to_prob(prior_ints[j])
            push!(cpt_pairs, node => Float64[1.0 - p_high, p_high])
        end
    end

    return bind_cpt(bm, cpt_pairs)
end

end # module EcologicalKnowledgeGraphsBayesianNetworksExt
