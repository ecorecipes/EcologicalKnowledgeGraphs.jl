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

## 2. Tabular Survey Ingestion, Open KGX/GloBI Interchange & Multi-Hop Queries

Field survey tables in any `Tables.jl` format (vectors of `NamedTuple`s, column tables, or
`DataFrame`s) are ingested declaratively via [`TableMapping`](@ref) and
[`ingest_table!`](@ref). Open biodiversity and microbiome knowledge graphs in Biolink KGX
format (KG-Hub / KG-Microbe) or GloBI interaction tables can be imported and exported
losslessly with zero heavy dependencies via [`import_kgx`](@ref), [`export_kgx`](@ref),
[`import_globi`](@ref), and [`export_globi`](@ref). Multi-hop queries compose forward
[`EdgeStep`](@ref), inverse [`InvStep`](@ref), transitive [`PlusPath`](@ref) /
[`StarPath`](@ref), sequential `/`, and alternation `|` operators safely even on cyclic
interaction networks.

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

## 5. Literature-Grounded ARIA TA1 Ecological Knowledge Graph Packs

Six self-contained, schema-validated ecological knowledge graphs pair primary-DOI
`ModelProvenance.EvidenceLedger` records with companion `Datalog` biosafety/triage
rulesets and exact `Rational{BigInt}` `ProbLog` intervention models:

- [`oak_woodland_kg`](@ref), [`oak_rnai_safety_rules`](@ref), and
  [`oak_impulsa_problog`](@ref) (OakEcol + PHI-base + FungalTraits RNAi off-target audit);
- [`flowering_and_seed_kg`](@ref), [`flowering_regulatory_bbnet`](@ref), and
  [`seed_priming_problog`](@ref) (FLOR-ID / KnetMiner regulatory dynamics + Kew/SER SID);
- [`shield_amphibian_holobiont_kg`](@ref), [`shield_probiotic_triage_rules`](@ref), and
  [`shield_holobiont_problog`](@ref) (AmphiBIO + Woodhams DB + MIBiG 4.0 +
  AmphibianDisease.org);
- [`pollinator_multistressor_kg`](@ref), [`pollinator_spillover_rules`](@ref), and
  [`pollinator_resilience_problog`](@ref) (DoPI + Virus-Host DB + PPDB/ECOTOX + DRAMP 4.0);
- [`futuremoss_peatland_kg`](@ref), [`futuremoss_screening_rules`](@ref), and
  [`futuremoss_drought_problog`](@ref) (BRYOATT + Bengtsson et al. + ENVO);
- [`marram_dune_kg`](@ref), [`marram_biosafety_rules`](@ref), and
  [`marram_dune_problog`](@ref) (PLANTATT + LEDA + TRY v5 + IUCN GISD TA5 containment).
