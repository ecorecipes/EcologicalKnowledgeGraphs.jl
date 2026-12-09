```@meta
CurrentModule = EcologicalKnowledgeGraphs
```

# User Guide

## 1. Typed Ecological Knowledge Graphs & Contracts

Every [`EcoKnowledgeGraph`](@ref) stores typed [`EcoEntity`](@ref) nodes, directed
[`EcoEdge`](@ref) links, optional [`EcoSchema`](@ref) constraints, and optional
`ModelProvenance.EvidenceLedger` and `ModelProvenance.CommitmentLedger` provenance
records. Call [`validate_graph`](@ref) to enforce missing-link, cardinality, target-kind,
type, numeric-range, and allowed-vocabulary contracts before downstream analysis.

## 2. Tabular Survey Ingestion & Multi-Hop Queries

Field survey tables in any `Tables.jl` format (vectors of `NamedTuple`s, column tables, or
`DataFrame`s) are ingested declaratively via [`TableMapping`](@ref) and
[`ingest_table!`](@ref). Multi-hop queries compose forward [`EdgeStep`](@ref), inverse
[`InvStep`](@ref), transitive [`PlusPath`](@ref) / [`StarPath`](@ref), sequential `/`, and
alternation `|` operators safely even on cyclic interaction networks.

## 3. Datalog Reasoning & Exact ProbLog Cascades

- [`reason_datalog`](@ref) lowers entities, relations, and properties directly into
  `Datalog.jl`'s stratified semi-naive engine, producing minimal-depth derivation proof
  trees via [`explain_derivation`](@ref) and optional materialization back into the graph
  via [`materialize_datalog!`](@ref).
- [`to_problog`](@ref), [`evaluate_cascade`](@ref), and [`compare_policy_scenarios`](@ref)
  run exact `Float64` or `Rational{BigInt}` ROBDD weighted model counting in `ProbLog.jl`,
  keeping observational `evidence` strictly separate from causal `do`-`interventions`.

## 4. Stafford et al. (2015) `bbnet` Triangulation

[`BBNetModel`](@ref) encodes signed `-4..+4` ecological interaction matrices and supports
faithful Stafford et al. (2015) perturbation propagation ([`bbnet_propagate`](@ref)),
schema-validated knowledge-graph lowering ([`bbnet_to_kg`](@ref)), and sign-corrected
probabilistic logic lowering ([`bbnet_to_problog`](@ref)) where positive facilitation
(`w > 0`) and negative suppression (`w < 0`) map monotonically by `abs(w) // 5` rather
than inverting negative weights.

When the corresponding companion packages are loaded with `using`, the same `BBNetModel`
triangulates seamlessly across:

- `DecisionAnalysis.jl` via [`kg_decision_problem`](@ref),
- `CausalLoopDiagrams.jl` via [`to_causal_loop_diagram`](@ref) and
  [`to_ranked_causal_loop_diagram`](@ref),
- `LogicalEcologicalNetworks.jl` via [`to_boolean_network`](@ref) and
  [`to_signed_ranked_network`](@ref), and
- `BayesianNetworks.jl` via [`to_bayesian_network`](@ref) (with fail-closed acyclicity
  checking and explicit [`acyclic_bbnet`](@ref) cycle breaking).
