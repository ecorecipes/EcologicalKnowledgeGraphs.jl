# Native Stafford et al. (2015) `bbnet` compatibility, KG/ProbLog lowering (sign-fixed!),
# cycle analysis, and EcologicalInterfaces model-to-decision adapter verbs.

"""
    BBNetModel(name::Symbol,
               node_ids::AbstractVector{Symbol},
               node_labels::AbstractVector{<:AbstractString},
               node_kinds::AbstractVector{Symbol},
               interaction_matrix::AbstractMatrix{<:Union{Nothing, Integer}};
               entry_provenance::Union{Nothing, EntryProvenance} = nothing)

Structured representation of a Stafford et al. (2015) `bbnet` ecological interaction
network with integer interaction weights strictly in `-4:4` (negative = suppression,
positive = facilitation, `0` = confirmed neutral, `nothing` = absent link), optionally
carrying per-entry [`EntryProvenance`](@ref) metadata propagated by [`bbnet_to_kg`](@ref).

`interaction_matrix[i, j]` encodes the directed effect of source node `i` on target node
`j`, matching the `[src, dst]` convention of Stafford et al. (2015) and
`CausalLoopDiagrams.polarity_matrix`.
"""
struct BBNetModel
    name::Symbol
    node_ids::Vector{Symbol}
    node_labels::Vector{String}
    node_kinds::Vector{Symbol}
    interaction_matrix::Matrix{Union{Nothing, Int}}
    entry_provenance::Union{Nothing, EntryProvenance}

    function BBNetModel(
            name::Symbol,
            node_ids::AbstractVector{Symbol},
            node_labels::AbstractVector{<:AbstractString},
            node_kinds::AbstractVector{Symbol},
            interaction_matrix::AbstractMatrix;
            entry_provenance::Union{Nothing, EntryProvenance} = nothing,
        )
        ids = Symbol[id for id in node_ids]
        labels = String[String(l) for l in node_labels]
        kinds = Symbol[k for k in node_kinds]
        n = length(ids)
        n >= 1 || throw(KGValidationError("BBNetModel requires at least one node"))
        allunique(ids) || throw(KGValidationError("BBNetModel node_ids must be distinct"))
        length(labels) == n ||
            throw(KGValidationError("node_labels length ($(length(labels))) != length(node_ids) ($(n))"))
        length(kinds) == n ||
            throw(KGValidationError("node_kinds length ($(length(kinds))) != length(node_ids) ($(n))"))
        size(interaction_matrix) == (n, n) || throw(
            KGValidationError(
                "interaction_matrix size $(size(interaction_matrix)) must be ($(n), $(n))",
            ),
        )
        mat = Matrix{Union{Nothing, Int}}(nothing, n, n)
        for i in 1:n, j in 1:n
            raw = interaction_matrix[i, j]
            if raw === nothing
                mat[i, j] = nothing
            elseif raw isa Integer && !(raw isa Bool)
                w = Int(raw)
                (-4 <= w <= 4) || throw(
                    KGValidationError(
                        "BBNetModel weight at ($(ids[i]) -> $(ids[j])) = $(w) lies outside -4:4",
                    ),
                )
                mat[i, j] = w
            else
                throw(
                    KGValidationError(
                        "BBNetModel matrix entry at ($(ids[i]) -> $(ids[j])) must be an Int in -4:4 or nothing; got $(typeof(raw))",
                    ),
                )
            end
        end
        return new(name, ids, labels, kinds, mat, entry_provenance)
    end
end

function Base.show(io::IO, m::BBNetModel)
    n_edges = count(!isnothing, m.interaction_matrix)
    print(
        io,
        "BBNetModel(:",
        m.name,
        ", ",
        length(m.node_ids),
        " nodes, ",
        n_edges,
        " interactions)",
    )
    return nothing
end

"""
    bbnet_scale_to_prob(w::Integer) -> Float64

Convert a Stafford et al. (2015) `bbnet` integer scale value `w ∈ -4:4` to probability
`0.5 + 0.1 * w ∈ [0.1, 0.9]`, where `0` maps to `0.5` (no change). Throws
[`KGValidationError`](@ref) if `w ∉ -4:4`.
"""
function bbnet_scale_to_prob(w::Integer)::Float64
    wi = Int(w)
    (-4 <= wi <= 4) ||
        throw(KGValidationError("bbnet scale value must lie in -4:4, got $(wi)"))
    return round(0.5 + 0.1 * wi; digits = 10)
end

"""
    bbnet_prob_to_scale(p::Real) -> Float64

Convert a `bbnet` posterior probability `p ∈ [0, 1]` to the Stafford et al. (2015)
display change scale `(p - 0.5) / 0.05` (so `0.5 -> 0.0`, `0.1 -> -8.0`, `0.9 -> +8.0`).
Throws [`KGValidationError`](@ref) if `p ∉ [0, 1]`.
"""
function bbnet_prob_to_scale(p::Real)::Float64
    pf = Float64(p)
    (isfinite(pf) && 0.0 <= pf <= 1.0) ||
        throw(KGValidationError("probability must lie in [0, 1], got $(p)"))
    isapprox(pf, 0.5; atol = 1.0e-12) && return 0.0
    return (pf - 0.5) / 0.05
end

function _bbnet_combine_posteriors(posteriors::Vector{Float64})::Float64
    isempty(posteriors) && return 0.5
    all_neutral = true
    for p in posteriors
        if !isapprox(p, 0.5; atol = 1.0e-12)
            all_neutral = false
            break
        end
    end
    all_neutral && return 0.5

    mu = sum(posteriors) / length(posteriors)
    if mu >= 0.5
        sorted = sort(posteriors; rev = true)
        res = sorted[1]
        for i in 2:length(sorted)
            res = res + (sorted[i] - 0.5) * (1.0 - res)
        end
        return clamp(res, 0.0, 1.0)
    else
        sorted = sort(posteriors)
        res = sorted[1]
        for i in 2:length(sorted)
            res = res - (0.5 - sorted[i]) * res
        end
        return clamp(res, 0.0, 1.0)
    end
end

"""
    BBNetPropagationResult

Result of running Stafford et al. (2015) heuristic perturbation propagation via
[`bbnet_propagate`](@ref).

# Fields
- `model_name::Symbol`: name of the source [`BBNetModel`](@ref).
- `node_ids::Vector{Symbol}`: ordered node identifiers.
- `node_labels::Vector{String}`: ordered node display labels.
- `priors::Vector{Int}`: initial integer perturbations on `-4:4`.
- `final_probs::Vector{Float64}`: terminal probabilities after `iterations` steps.
- `delta_scale::Vector{Float64}`: terminal change scores from [`bbnet_prob_to_scale`](@ref).
- `trajectory::Matrix{Float64}`: `(n_nodes, iterations)` matrix of step-by-step
  probabilities.
"""
struct BBNetPropagationResult
    model_name::Symbol
    node_ids::Vector{Symbol}
    node_labels::Vector{String}
    priors::Vector{Int}
    final_probs::Vector{Float64}
    delta_scale::Vector{Float64}
    trajectory::Matrix{Float64}
end

function Base.getindex(r::BBNetPropagationResult, node::Symbol)::Float64
    idx = findfirst(==(node), r.node_ids)
    idx === nothing && throw(KeyError(node))
    return r.final_probs[idx]
end

function Base.show(io::IO, r::BBNetPropagationResult)
    print(
        io,
        "BBNetPropagationResult(:",
        r.model_name,
        ", ",
        length(r.node_ids),
        " nodes, ",
        size(r.trajectory, 2),
        " iterations)",
    )
    return nothing
end

function _normalize_bbnet_priors(model::BBNetModel, priors)::Vector{Int}
    n = length(model.node_ids)
    if priors isa AbstractVector{<:Integer}
        length(priors) == n || throw(
            KGValidationError(
                "priors length ($(length(priors))) must equal number of nodes ($(n))",
            ),
        )
        out = Int[Int(x) for x in priors]
        for (i, w) in enumerate(out)
            (-4 <= w <= 4) || throw(
                KGValidationError(
                    "Prior for :$(model.node_ids[i]) = $(w) lies outside -4:4",
                ),
            )
        end
        return out
    elseif priors isa AbstractDict || priors isa AbstractVector{<:Pair}
        out = zeros(Int, n)
        for (k, v) in priors
            sym = Symbol(k)
            idx = findfirst(==(sym), model.node_ids)
            idx === nothing &&
                throw(KGSchemaError("Unknown node :$(sym) in priors for BBNetModel :$(model.name)"))
            w = Int(v)
            (-4 <= w <= 4) ||
                throw(KGValidationError("Prior for :$(sym) = $(w) lies outside -4:4"))
            out[idx] = w
        end
        return out
    else
        throw(
            KGValidationError(
                "priors must be a Vector{Int}, Dict, or Vector{Pair}; got $(typeof(priors))",
            ),
        )
    end
end

"""
    bbnet_propagate(model::BBNetModel, priors; iterations::Int = 4) -> BBNetPropagationResult

Run faithful Stafford et al. (2015) `bbnet` perturbation propagation on `model` from
initial perturbation `priors` (either a length-`n` `Vector{Int}` on `-4:4` or a
`Dict`/`Vector{Pair}` mapping node `Symbol`s to `-4:4` values, with omitted nodes set to
`0`).
"""
function bbnet_propagate(
        model::BBNetModel,
        priors;
        iterations::Int = 4,
    )::BBNetPropagationResult
    iterations >= 1 || throw(KGValidationError("iterations must be >= 1, got $(iterations)"))
    p_vec = _normalize_bbnet_priors(model, priors)
    n = length(model.node_ids)

    prob_matrix = Matrix{Union{Nothing, Float64}}(nothing, n, n)
    for i in 1:n, j in 1:n
        w = model.interaction_matrix[i, j]
        if w !== nothing
            prob_matrix[i, j] = bbnet_scale_to_prob(w)
        end
    end

    state = Float64[bbnet_scale_to_prob(w) for w in p_vec]
    trajectory = Matrix{Float64}(undef, n, iterations)
    trajectory[:, 1] = state

    for iter in 2:iterations
        new_state = copy(state)
        for j in 1:n
            posteriors = Float64[]
            for i in 1:n
                p_inc = prob_matrix[i, j]
                if p_inc !== nothing
                    p_dec = 1.0 - p_inc
                    push!(posteriors, p_inc * state[i] + p_dec * (1.0 - state[i]))
                end
            end
            if isempty(posteriors)
                new_state[j] = state[j]
            else
                combined = _bbnet_combine_posteriors(posteriors)
                if state[j] > 0.5 && combined > state[j]
                    new_state[j] = combined
                elseif state[j] < 0.5 && combined < state[j]
                    new_state[j] = combined
                elseif isapprox(state[j], 0.5; atol = 1.0e-12)
                    new_state[j] = combined
                else
                    new_state[j] = state[j]
                end
            end
        end
        state = new_state
        trajectory[:, iter] = state
    end

    deltas = Float64[bbnet_prob_to_scale(p) for p in state]
    return BBNetPropagationResult(
        model.name,
        copy(model.node_ids),
        copy(model.node_labels),
        p_vec,
        state,
        deltas,
        trajectory,
    )
end

# ─── EcologicalInterfaces Adapter Verbs for BBNetProblem ─────────────────────

"""
    BBNetProblem(model::BBNetModel, priors = zeros(Int, length(model.node_ids));
                 iterations::Int = 4)

Simulation problem wrapper pairing a [`BBNetModel`](@ref) with initial perturbation
`priors` and step count `iterations`, implementing the `EcologicalInterfaces.jl` adapter
verbs (`EcologicalInterfaces.with_parameters`, `EcologicalInterfaces.apply_action`,
`EcologicalInterfaces.simulate`, and `EcologicalInterfaces.outcome`).
"""
struct BBNetProblem
    model::BBNetModel
    priors::Vector{Int}
    iterations::Int
    function BBNetProblem(
            model::BBNetModel,
            priors = zeros(Int, length(model.node_ids));
            iterations::Int = 4,
        )
        iterations >= 1 || throw(KGValidationError("iterations must be >= 1, got $(iterations)"))
        return new(model, _normalize_bbnet_priors(model, priors), iterations)
    end
end

function EcologicalInterfaces.with_parameters(prob::BBNetProblem, theta)::BBNetProblem
    new_iters = prob.iterations
    new_mat = copy(prob.model.interaction_matrix)
    new_priors = copy(prob.priors)
    if theta isa NamedTuple
        if haskey(theta, :iterations)
            new_iters = Int(theta.iterations)
        end
        if haskey(theta, :interaction_matrix)
            new_mat = copy(theta.interaction_matrix)
        end
        if haskey(theta, :priors)
            new_priors = _normalize_bbnet_priors(prob.model, theta.priors)
        end
    elseif theta isa AbstractDict
        for (k, v) in theta
            if k === :iterations
                new_iters = Int(v)
            elseif k isa Tuple{Symbol, Symbol}
                s = findfirst(==(k[1]), prob.model.node_ids)
                t = findfirst(==(k[2]), prob.model.node_ids)
                (s === nothing || t === nothing) &&
                    throw(KGSchemaError("Unknown edge $(k) for BBNetModel :$(prob.model.name)"))
                new_mat[s, t] = v === nothing ? nothing : Int(v)
            end
        end
    end
    new_model = BBNetModel(
        prob.model.name,
        prob.model.node_ids,
        prob.model.node_labels,
        prob.model.node_kinds,
        new_mat;
        entry_provenance = prob.model.entry_provenance,
    )
    return BBNetProblem(new_model, new_priors; iterations = new_iters)
end

function EcologicalInterfaces.apply_action(
        prob::BBNetProblem,
        ::EcologicalInterfaces.NoIntervention,
    )::BBNetProblem
    return prob
end

function EcologicalInterfaces.apply_action(
        prob::BBNetProblem,
        action::Union{AbstractDict, AbstractVector{<:Pair}, AbstractVector{<:Integer}},
    )::BBNetProblem
    updated = if action isa AbstractVector{<:Integer}
        _normalize_bbnet_priors(prob.model, action)
    else
        p = copy(prob.priors)
        for (k, v) in action
            sym = Symbol(k)
            idx = findfirst(==(sym), prob.model.node_ids)
            idx === nothing &&
                throw(KGSchemaError("Unknown node :$(sym) in action for BBNetModel :$(prob.model.name)"))
            w = Int(v)
            (-4 <= w <= 4) ||
                throw(KGValidationError("Action prior for :$(sym) = $(w) lies outside -4:4"))
            p[idx] = w
        end
        p
    end
    return BBNetProblem(prob.model, updated; iterations = prob.iterations)
end

function EcologicalInterfaces.simulate(prob::BBNetProblem; rng = nothing)::BBNetPropagationResult
    return bbnet_propagate(prob.model, prob.priors; iterations = prob.iterations)
end

function EcologicalInterfaces.outcome(
        ::BBNetProblem,
        sol::BBNetPropagationResult,
    )::NamedTuple
    return NamedTuple{Tuple(sol.node_ids)}(Tuple(sol.final_probs))
end

# ─── Acyclicity & Cycle-Breaking Helper ──────────────────────────────────────

function _find_cycle_edges(mat::Matrix{Union{Nothing, Int}})::Vector{Tuple{Int, Int}}
    n = size(mat, 1)
    # Identify all edges belonging to non-trivial SCCs via reachability.
    reach = falses(n, n)
    for i in 1:n, j in 1:n
        if mat[i, j] !== nothing && mat[i, j] != 0
            reach[i, j] = true
        end
    end
    for k in 1:n, i in 1:n
        reach[i, k] || continue
        for j in 1:n
            if reach[k, j]
                reach[i, j] = true
            end
        end
    end
    cyc = Tuple{Int, Int}[]
    for i in 1:n, j in 1:n
        if mat[i, j] !== nothing && mat[i, j] != 0 && (i == j || reach[j, i])
            push!(cyc, (i, j))
        end
    end
    return cyc
end

"""
    acyclic_bbnet(model::BBNetModel;
                  drop_edges = nothing) -> Tuple{BBNetModel, Vector{Tuple{Symbol, Symbol, Int}}}

Produce a strictly acyclic [`BBNetModel`](@ref) together with the list of removed feedback
edges `(src, dst, weight)`.

- If `drop_edges` is supplied (an iterable of `(src, dst)` tuples or `src => dst` pairs),
  those edges are removed and acyclicity is strictly verified (throwing
  [`KGValidationError`](@ref) if any cycle remains).
- If `drop_edges === nothing`, deterministically removes the weakest feedback-arc edge
  (smallest `abs(weight)`, tie-broken by `(src, dst)` lexicographic order) until no cycles
  remain.
"""
function acyclic_bbnet(
        model::BBNetModel;
        drop_edges = nothing,
    )::Tuple{BBNetModel, Vector{Tuple{Symbol, Symbol, Int}}}
    mat = copy(model.interaction_matrix)
    dropped = Tuple{Symbol, Symbol, Int}[]

    if drop_edges !== nothing
        for edge in drop_edges
            s_sym = edge isa Pair ? Symbol(first(edge)) : Symbol(edge[1])
            t_sym = edge isa Pair ? Symbol(last(edge)) : Symbol(edge[2])
            si = findfirst(==(s_sym), model.node_ids)
            ti = findfirst(==(t_sym), model.node_ids)
            (si === nothing || ti === nothing) &&
                throw(KGSchemaError("Unknown edge ($(s_sym), $(t_sym)) in drop_edges"))
            w = mat[si, ti]
            if w !== nothing
                push!(dropped, (s_sym, t_sym, w))
                mat[si, ti] = nothing
            end
        end
        rem = _find_cycle_edges(mat)
        if !isempty(rem)
            witness = join(["$(model.node_ids[i])->$(model.node_ids[j])" for (i, j) in rem], ", ")
            throw(
                KGValidationError(
                    "Model :$(model.name) still contains cycle edges after drop_edges: $(witness)",
                ),
            )
        end
    else
        while true
            cyc = _find_cycle_edges(mat)
            isempty(cyc) && break
            best_i, best_j = cyc[1]
            best_abs = abs(mat[best_i, best_j]::Int)
            best_pair = (model.node_ids[best_i], model.node_ids[best_j])
            for k in 2:length(cyc)
                ci, cj = cyc[k]
                ca = abs(mat[ci, cj]::Int)
                cp = (model.node_ids[ci], model.node_ids[cj])
                if ca < best_abs || (ca == best_abs && cp > best_pair)
                    best_i, best_j = ci, cj
                    best_abs = ca
                    best_pair = cp
                end
            end
            push!(dropped, (model.node_ids[best_i], model.node_ids[best_j], mat[best_i, best_j]::Int))
            mat[best_i, best_j] = nothing
        end
    end

    out_model = BBNetModel(
        Symbol(model.name, :_dag),
        model.node_ids,
        model.node_labels,
        model.node_kinds,
        mat;
        entry_provenance = model.entry_provenance,
    )
    return out_model, dropped
end

# ─── KG & Sign-Corrected ProbLog Lowering ─────────────────────────────────────

"""
    bbnet_to_kg(model::BBNetModel;
                entry_provenance::Union{Nothing, EntryProvenance} = nothing)
        -> EcoKnowledgeGraph

Convert a [`BBNetModel`](@ref) into a schema-validated [`EcoKnowledgeGraph`](@ref) with:
- `:Node` entities carrying `:role` properties,
- reified `:Interaction` entities carrying `:weight ∈ -4:4` and `:direction` (`"facilitation"`,
  `"suppression"`, or `"neutral"`), linked via `:from_node` and `:to_node`, AND
- direct `:interacts_with`, `:facilitates` (`w > 0`), and `:suppresses` (`w < 0`) edges so
  multi-hop path queries and Datalog rules run directly without boilerplate.

Every entity and edge receives `entry_provenance` (falling back to `model.entry_provenance`,
or an explicit `:expert_elicitation` Stafford et al. (2015) `-4..+4` provenance record).
The attached [`EcoSchema`](@ref) enforces `-4 <= weight <= 4` and complete per-entry
provenance (`require_provenance = true`) via [`validate_graph`](@ref).
"""
function bbnet_to_kg(
        model::BBNetModel;
        entry_provenance::Union{Nothing, EntryProvenance} = nothing,
    )::EcoKnowledgeGraph
    prov = if entry_provenance !== nothing
        entry_provenance
    elseif model.entry_provenance !== nothing
        model.entry_provenance
    else
        EntryProvenance(;
            grade = :expert_elicitation,
            uncertainty_axis = :epistemic,
            citation_key = "StaffordEtAl2015",
            doi = "10.1111/2041-210X.12411",
            source = "BBNetModel :$(model.name) (-4..+4 qualitative interaction matrix)",
            note = "Expert-elicited qualitative interaction scores on Stafford et al. (2015) -4..+4 ordinal scale",
        )
    end

    schema = EcoSchema(
        Symbol(model.name, :_schema),
        EntitySpec[
            EntitySpec(:Node; description = "Ecological or management node in a bbnet model"),
            EntitySpec(:Interaction; description = "Reified directed weighted interaction (-4..+4)"),
        ],
        RelationSpec[
            RelationSpec(:from_node, :Interaction, :Node; description = "Interaction source node"),
            RelationSpec(:to_node, :Interaction, :Node; description = "Interaction target node"),
            RelationSpec(:interacts_with, :Node, :Node; description = "Direct weighted interaction"),
            RelationSpec(:facilitates, :Node, :Node; description = "Positive facilitation (w > 0)"),
            RelationSpec(:suppresses, :Node, :Node; description = "Negative suppression (w < 0)"),
        ],
        PropertySpec[
            PropertySpec(:role, :Node, Symbol; required = true),
            PropertySpec(:weight, :Interaction, Int; required = true, min_value = -4, max_value = 4),
            PropertySpec(
                :direction,
                :Interaction,
                String;
                required = true,
                allowed_values = Any["facilitation", "suppression", "neutral"],
            ),
        ];
        base_iri = "https://ecorecipes.org/kg/$(model.name)/",
        require_provenance = true,
    )

    g = EcoKnowledgeGraph(model.name; schema = schema)
    n = length(model.node_ids)
    for i in 1:n
        add_entity!(
            g,
            model.node_ids[i],
            :Node;
            label = model.node_labels[i],
            properties = Dict{Symbol, Any}(:role => model.node_kinds[i]),
            provenance = prov,
        )
    end

    int_idx = 0
    for i in 1:n, j in 1:n
        w = model.interaction_matrix[i, j]
        w === nothing && continue
        int_idx += 1
        src = model.node_ids[i]
        dst = model.node_ids[j]
        dir_str = w > 0 ? "facilitation" : (w < 0 ? "suppression" : "neutral")
        iid = Symbol(:interaction_, int_idx)
        add_entity!(
            g,
            iid,
            :Interaction;
            label = "$(model.node_labels[i]) -> $(model.node_labels[j]) ($(w))",
            properties = Dict{Symbol, Any}(:weight => w, :direction => dir_str),
            provenance = prov,
        )
        add_relation!(g, iid, :from_node, src; provenance = prov)
        add_relation!(g, iid, :to_node, dst; provenance = prov)
        add_relation!(
            g,
            src,
            :interacts_with,
            dst;
            properties = Dict{Symbol, Any}(:weight => w, :direction => dir_str),
            provenance = prov,
        )
        if w > 0
            add_relation!(
                g,
                src,
                :facilitates,
                dst;
                properties = Dict{Symbol, Any}(:weight => w),
                provenance = prov,
            )
        elseif w < 0
            add_relation!(
                g,
                src,
                :suppresses,
                dst;
                properties = Dict{Symbol, Any}(:weight => w),
                provenance = prov,
            )
        end
    end

    return g
end

function _default_bbnet_mag_prob(w::Int)::Rational{BigInt}
    return Rational{BigInt}(BigInt(abs(w)), BigInt(5))
end

"""
    bbnet_to_problog(model::BBNetModel;
                     magnitude_to_prob = w -> Rational{BigInt}(abs(w), 5),
                     include_cascade_rules::Bool = true,
                     queries::Union{Nothing, AbstractVector{<:AbstractString}} = nothing)
        -> ProbLog.ProbLogProgram

Compile a [`BBNetModel`](@ref) into a sign-faithful `ProbLog.ProbLogProgram`, explicitly
fixing the sign-inversion bug in naive `scale_to_prob` encodings:

- Positive interactions (`w > 0`) emit `p::facilitates(src, dst).` with
  `p = magnitude_to_prob(w)` (by default `1 => 1//5`, `2 => 2//5`, `3 => 3//5`, `4 => 4//5`).
- Negative interactions (`w < 0`) emit `p::suppresses(src, dst).` with
  `p = magnitude_to_prob(w)` — so strong suppression `w = -4` receives high suppression
  probability `4//5 = 0.8` rather than an inverted `0.1`!
- Zero weights (`w == 0`) emit neither fact.

When `include_cascade_rules == true`, adds exact signed two-step and three-step cascade
rules (`indirect_facilitation`, `indirect_suppression`, `two_step_cascade`,
`three_step_facilitation`, `three_step_suppression`) enforcing proper sign multiplication
(`(+)(+) = +`, `(-)(-) = +`, `(+)(-) = -`, `(-)(+) = -`).
"""
function bbnet_to_problog(
        model::BBNetModel;
        magnitude_to_prob = _default_bbnet_mag_prob,
        include_cascade_rules::Bool = true,
        queries::Union{Nothing, AbstractVector{<:AbstractString}} = nothing,
    )::ProbLog.ProbLogProgram
    prog = ProbLog.ProbLogProgram()
    n = length(model.node_ids)

    for i in 1:n, j in 1:n
        w = model.interaction_matrix[i, j]
        (w === nothing || w == 0) && continue
        p = magnitude_to_prob(w)
        src = _problog_const(model.node_ids[i])
        dst = _problog_const(model.node_ids[j])
        pred = w > 0 ? :facilitates : :suppresses
        ProbLog.add_fact!(prog, p, ProbLog.ProbAtom(pred, String[src, dst]))
    end

    if include_cascade_rules
        cascade_rules = """
        indirect_facilitation(X, Z) :- facilitates(X, Y), facilitates(Y, Z), X \\== Z.
        indirect_facilitation(X, Z) :- suppresses(X, Y), suppresses(Y, Z), X \\== Z.
        indirect_suppression(X, Z) :- facilitates(X, Y), suppresses(Y, Z), X \\== Z.
        indirect_suppression(X, Z) :- suppresses(X, Y), facilitates(Y, Z), X \\== Z.
        two_step_cascade(X, Z) :- indirect_facilitation(X, Z).
        two_step_cascade(X, Z) :- indirect_suppression(X, Z).
        three_step_facilitation(X, W) :- indirect_facilitation(X, Z), facilitates(Z, W), X \\== W.
        three_step_facilitation(X, W) :- indirect_suppression(X, Z), suppresses(Z, W), X \\== W.
        three_step_suppression(X, W) :- indirect_facilitation(X, Z), suppresses(Z, W), X \\== W.
        three_step_suppression(X, W) :- indirect_suppression(X, Z), facilitates(Z, W), X \\== W.
        """
        _append_parsed_problog!(prog, ProbLog.parse_problog(cascade_rules))
    end

    if queries !== nothing
        for q in queries
            ProbLog.add_query!(prog, q)
        end
    end

    return prog
end
