# Changelog

All notable changes to `EcologicalKnowledgeGraphs.jl` are documented in this file.
This project follows [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-09

### Added

- Typed ecological knowledge graph core (`EcoSchema`, `EntitySpec`, `RelationSpec`,
  `PropertySpec`, `EcoEntity`, `EcoEdge`, `EcoKnowledgeGraph`) with forward/reverse
  adjacency indexing, subgraph extraction, graph summary, and concise bounded entity
  profiles (`entity_profile`).
- `Tables.jl` survey ingestion (`EntityRefCol`, `PropertyCol`, `TableMapping`,
  `IngestionReport`, `ingest_table!`) and tabular exports (`export_entity_table`,
  `export_relation_table`).
- Declarative SHACL-inspired data-contract validation (`RelationConstraint`,
  `PropertyConstraint`, `NodeShape`, `ValidationSchema`, `validation_schema`,
  `ValidationViolation`, `ValidationReport`, `validate_graph`).
- Multi-hop property-path and pattern queries (`EdgeStep`, `InvStep`, `PlusPath`,
  `StarPath`, `SeqPath`, `AltPath`, `path_query`, `path_pairs`, `filter_entities`,
  `aggregate_by`).
- First-class `Datalog.jl` reasoning (`to_datalog`, `reason_datalog`,
  `materialize_datalog!`, `explain_derivation`) and `ProbLog.jl` probabilistic cascades
  and causal `do`-interventions (`to_problog`, `evaluate_cascade`,
  `compare_policy_scenarios`).
- Native Stafford et al. (2015) `bbnet` compatibility (`BBNetModel`, `BBNetProblem`,
  `BBNetPropagationResult`, `bbnet_scale_to_prob`, `bbnet_prob_to_scale`,
  `bbnet_propagate`, `acyclic_bbnet`, `bbnet_to_kg`, and sign-corrected
  `bbnet_to_problog`), plus `EcologicalInterfaces` adapter verb methods.
- Built-in verified ecological datasets: `marine_food_web_kg`, `ash_dieback_kg`,
  `rocky_shore_bbnet`, `rocky_shore_scenarios`, `mpa_bbnet`, and `mpa_scenarios`.
- Zero-dependency semantic-web, provenance, and visual exports (`export_turtle`,
  `export_ntriples`, `export_jsonld`, `export_prov_o`, `to_dot`).
- Four optional zero-overwrite weak-dependency extensions: `DecisionAnalysis.jl`
  (`kg_decision_problem`), `CausalLoopDiagrams.jl` (`to_causal_loop_diagram`,
  `to_ranked_causal_loop_diagram`), `LogicalEcologicalNetworks.jl`
  (`to_boolean_network`, `to_signed_ranked_network`), and `BayesianNetworks.jl`
  (`to_bayesian_network`).
- Three executed Quarto vignettes covering the NE Atlantic marine food web, UK ash
  dieback, and Stafford et al. (2015) rocky shore & MPA triangulation.
