# Zero-overwrite weak-dependency extension dispatch stubs (`Base.get_extension`).

"""
    kg_decision_problem(prog::ProbLog.ProbLogProgram, actions, outcome_utilities;
                        exact::Bool = false,
                        evidence = nothing,
                        states = nothing,
                        action_costs = nothing,
                        baseline = nothing,
                        kwargs...) -> DecisionAnalysis.DecisionProblem
    kg_decision_problem(g::EcoKnowledgeGraph, actions, outcome_utilities;
                        rules::AbstractString = "",
                        relation_probs = Dict{Symbol, Float64}(),
                        entity_priors = Dict{Symbol, Float64}(),
                        exact::Bool = false,
                        evidence = nothing,
                        states = nothing,
                        action_costs = nothing,
                        baseline = nothing,
                        kwargs...) -> DecisionAnalysis.DecisionProblem

Compile a knowledge-graph `ProbLog.ProbLogProgram` (or an [`EcoKnowledgeGraph`](@ref)
lowered via [`to_problog`](@ref)) directly into a `DecisionAnalysis.DecisionProblem` for
exact `decide`, `evpi`, `evsi`, and `ChanceGuardrail` audits.

Requires `using DecisionAnalysis` (extension `EcologicalKnowledgeGraphsDecisionAnalysisExt`).
"""
function kg_decision_problem(args...; kwargs...)
    ext = Base.get_extension(
        EcologicalKnowledgeGraphs, :EcologicalKnowledgeGraphsDecisionAnalysisExt
    )
    ext === nothing &&
        throw(MissingKGExtensionError(:kg_decision_problem, :DecisionAnalysis))
    return ext._kg_decision_problem(args...; kwargs...)
end

"""
    to_causal_loop_diagram(model::BBNetModel) -> CausalLoopDiagrams.CausalLoopDiagram
    to_causal_loop_diagram(g::EcoKnowledgeGraph;
                           positive_relations = (:facilitates,),
                           negative_relations = (:suppresses, :feeds_on),
                           indeterminate_relations = (:competes_with,),
                           kind::Union{Nothing, Symbol} = nothing)
        -> CausalLoopDiagrams.CausalLoopDiagram

Project a [`BBNetModel`](@ref) (or an [`EcoKnowledgeGraph`](@ref)) onto a
`CausalLoopDiagrams.CausalLoopDiagram` in the six-element `Polarity` rig (`w > 0 => POSITIVE`,
`w < 0 => NEGATIVE`, `w == 0 => NO_EFFECT`).

Requires `using CausalLoopDiagrams` (extension
`EcologicalKnowledgeGraphsCausalLoopDiagramsExt`).
"""
function to_causal_loop_diagram(args...; kwargs...)
    ext = Base.get_extension(
        EcologicalKnowledgeGraphs, :EcologicalKnowledgeGraphsCausalLoopDiagramsExt
    )
    ext === nothing &&
        throw(MissingKGExtensionError(:to_causal_loop_diagram, :CausalLoopDiagrams))
    return ext._to_causal_loop_diagram(args...; kwargs...)
end

"""
    to_ranked_causal_loop_diagram(model::BBNetModel;
                                  scale_to_3::Bool = false,
                                  scope::Symbol = :target)
        -> CausalLoopDiagrams.RankedCausalLoopDiagram

Project a [`BBNetModel`](@ref) onto a `CausalLoopDiagrams.RankedCausalLoopDiagram`
preserving signed ordinal link strengths for order-polytope magnitude sampling.

- By default (`scale_to_3 = false`), retains the native `-4..+4` ordinal scale with
  `max_rank = 4`.
- When `scale_to_3 = true`, maps `±1 => ±1`, `±2 => ±2`, and `±3, ±4 => ±3` on the
  standard `-3..+3` ordinal scale (`max_rank = 3`).

Requires `using CausalLoopDiagrams` (extension
`EcologicalKnowledgeGraphsCausalLoopDiagramsExt`).
"""
function to_ranked_causal_loop_diagram(args...; kwargs...)
    ext = Base.get_extension(
        EcologicalKnowledgeGraphs, :EcologicalKnowledgeGraphsCausalLoopDiagramsExt
    )
    ext === nothing &&
        throw(MissingKGExtensionError(:to_ranked_causal_loop_diagram, :CausalLoopDiagrams))
    return ext._to_ranked_causal_loop_diagram(args...; kwargs...)
end

"""
    to_boolean_network(model::BBNetModel;
                       threshold::Real = 0.0,
                       state_meaning::Symbol = :functional_level,
                       boundary_mode::Symbol = :open_immigration)
        -> LogicalEcologicalNetworks.BooleanNetwork
    to_boolean_network(g::EcoKnowledgeGraph, relation::Symbol;
                       polarity::Symbol = :positive,
                       combinator::Symbol = :or,
                       kind::Union{Nothing, Symbol} = nothing,
                       state_meaning::Symbol = :functional_level,
                       boundary_mode::Symbol = :open_immigration)
        -> LogicalEcologicalNetworks.BooleanNetwork

Compile a [`BBNetModel`](@ref) or a relation subgraph of an [`EcoKnowledgeGraph`](@ref)
into a `LogicalEcologicalNetworks.BooleanNetwork` (with exact truth tables and canonical
DNF AST expressions) for discrete attractor analysis, trap spaces, and continuous ODE
realizations (`hill_cube`, `boole_cube`, `netflux_hill`, `simulate_realization`).

Requires `using LogicalEcologicalNetworks` (extension
`EcologicalKnowledgeGraphsLogicalNetworksExt`).
"""
function to_boolean_network(args...; kwargs...)
    ext = Base.get_extension(
        EcologicalKnowledgeGraphs, :EcologicalKnowledgeGraphsLogicalNetworksExt
    )
    ext === nothing &&
        throw(MissingKGExtensionError(:to_boolean_network, :LogicalEcologicalNetworks))
    return ext._to_boolean_network(args...; kwargs...)
end

"""
    to_signed_ranked_network(model::BBNetModel;
                             scale_to_3::Bool = false,
                             scope::Symbol = :target)
        -> LogicalEcologicalNetworks.SignedRankedNetwork

Compile a [`BBNetModel`](@ref) directly into a
`LogicalEcologicalNetworks.SignedRankedNetwork` (`semantics = :edge_rank`) for signed
sigmoid, generalized Lotka–Volterra, and Gross–Feudel generalized-model ODE ensembles.

Requires `using LogicalEcologicalNetworks` (extension
`EcologicalKnowledgeGraphsLogicalNetworksExt`).
"""
function to_signed_ranked_network(args...; kwargs...)
    ext = Base.get_extension(
        EcologicalKnowledgeGraphs, :EcologicalKnowledgeGraphsLogicalNetworksExt
    )
    ext === nothing &&
        throw(MissingKGExtensionError(:to_signed_ranked_network, :LogicalEcologicalNetworks))
    return ext._to_signed_ranked_network(args...; kwargs...)
end

"""
    to_bayesian_network(model::BBNetModel;
                        priors = nothing,
                        break_cycles::Bool = false,
                        drop_edges = nothing,
                        cpt_mode::Symbol = :bbnet_logodds,
                        beta::Real = 1.0,
                        base_logit::Real = 0.0,
                        states::Tuple{Symbol, Symbol} = (:low, :high))
        -> BayesianNetworks.BayesModel

Compile an acyclic [`BBNetModel`](@ref) into a genuine `BayesianNetworks.BayesModel` with
binary ordered states (`states`, default `(:low, :high)`) and monotone logistic-odds
conditional probability tables:

- `cpt_mode = :bbnet_logodds` (default): calibrates each parent weight `w` using its exact
  Stafford et al. (2015) single-parent log-odds `log(p(w) / (1 - p(w)))` scaled by `beta`,
  reproducing `bbnet_scale_to_prob(w)` identically on every single-parent edge while
  combining multiple parents via true Bayesian conditional probability tables.
- `cpt_mode = :logistic`: linear logistic-odds `base_logit + beta * sum(w_r * s_r / 4.0)`.

If `model` contains directed cycles, throws [`KGValidationError`](@ref) unless
`break_cycles = true` or explicit `drop_edges` are supplied (delegating to
[`acyclic_bbnet`](@ref)).

Requires `using BayesianNetworks` (extension
`EcologicalKnowledgeGraphsBayesianNetworksExt`).
"""
function to_bayesian_network(args...; kwargs...)
    ext = Base.get_extension(
        EcologicalKnowledgeGraphs, :EcologicalKnowledgeGraphsBayesianNetworksExt
    )
    ext === nothing &&
        throw(MissingKGExtensionError(:to_bayesian_network, :BayesianNetworks))
    return ext._to_bayesian_network(args...; kwargs...)
end
