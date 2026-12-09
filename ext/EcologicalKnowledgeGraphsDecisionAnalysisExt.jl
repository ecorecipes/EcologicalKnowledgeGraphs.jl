module EcologicalKnowledgeGraphsDecisionAnalysisExt

using DecisionAnalysis: DecisionProblem
using EcologicalKnowledgeGraphs: EcoKnowledgeGraph, to_problog
using ProbLog: ProbLogProgram, problog_decision_problem

function _kg_decision_problem(
        prog::ProbLogProgram,
        actions,
        outcome_utilities;
        exact::Bool = false,
        evidence = nothing,
        states = nothing,
        action_costs = nothing,
        baseline = nothing,
        max_auto_state_vars::Int = 8,
        max_iterations::Int = 1000,
        max_bdd_nodes::Int = 500_000,
        max_ground_clauses::Int = 100_000,
    )::DecisionProblem
    return problog_decision_problem(
        prog,
        actions,
        outcome_utilities;
        exact = exact,
        evidence = evidence,
        states = states,
        action_costs = action_costs,
        baseline = baseline,
        max_auto_state_vars = max_auto_state_vars,
        max_iterations = max_iterations,
        max_bdd_nodes = max_bdd_nodes,
        max_ground_clauses = max_ground_clauses,
    )
end

function _kg_decision_problem(
        g::EcoKnowledgeGraph,
        actions,
        outcome_utilities;
        rules::AbstractString = "",
        relation_probs = Dict{Symbol, Float64}(),
        entity_priors = Dict{Symbol, Float64}(),
        include_relations = nothing,
        include_kinds::Bool = false,
        weight_property::Union{Nothing, Symbol} = nothing,
        weight_to_prob = nothing,
        exact::Bool = false,
        evidence = nothing,
        states = nothing,
        action_costs = nothing,
        baseline = nothing,
        max_auto_state_vars::Int = 8,
        max_iterations::Int = 1000,
        max_bdd_nodes::Int = 500_000,
        max_ground_clauses::Int = 100_000,
    )::DecisionProblem
    prog = to_problog(
        g;
        relation_probs = relation_probs,
        entity_priors = entity_priors,
        include_relations = include_relations,
        include_kinds = include_kinds,
        weight_property = weight_property,
        weight_to_prob = weight_to_prob,
        rules = rules,
    )
    return _kg_decision_problem(
        prog,
        actions,
        outcome_utilities;
        exact = exact,
        evidence = evidence,
        states = states,
        action_costs = action_costs,
        baseline = baseline,
        max_auto_state_vars = max_auto_state_vars,
        max_iterations = max_iterations,
        max_bdd_nodes = max_bdd_nodes,
        max_ground_clauses = max_ground_clauses,
    )
end

end # module EcologicalKnowledgeGraphsDecisionAnalysisExt
