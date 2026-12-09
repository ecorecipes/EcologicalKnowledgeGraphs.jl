```@meta
CurrentModule = EcologicalKnowledgeGraphs
```

# EcologicalKnowledgeGraphs.jl

`EcologicalKnowledgeGraphs.jl` is a pure-Julia, MIT-licensed, `Catlab`-free Julia 1.13
package for building, validating, querying, reasoning over, and exporting **typed
ecological knowledge graphs**.

## Overview

- **Typed Knowledge Graphs & Schemas:** [`EcoSchema`](@ref), [`EntitySpec`](@ref),
  [`RelationSpec`](@ref), [`PropertySpec`](@ref), [`EcoEntity`](@ref), [`EcoEdge`](@ref),
  and [`EcoKnowledgeGraph`](@ref) with fast forward/reverse adjacency indices and concise
  bounded entity profiles ([`entity_profile`](@ref)).
- **Tabular Field-Survey Ingestion:** [`TableMapping`](@ref), [`EntityRefCol`](@ref),
  [`PropertyCol`](@ref), [`ingest_table!`](@ref), [`export_entity_table`](@ref), and
  [`export_relation_table`](@ref) consuming and producing `Tables.jl`-compatible tables.
- **SHACL-Inspired Validation:** [`ValidationSchema`](@ref), [`NodeShape`](@ref),
  [`RelationConstraint`](@ref), [`PropertyConstraint`](@ref), [`validation_schema`](@ref),
  and [`validate_graph`](@ref).
- **Multi-Hop Property Paths:** [`EdgeStep`](@ref), [`InvStep`](@ref), [`PlusPath`](@ref),
  [`StarPath`](@ref), [`SeqPath`](@ref), [`AltPath`](@ref), [`path_query`](@ref),
  [`path_pairs`](@ref), [`filter_entities`](@ref), and [`aggregate_by`](@ref).
- **Stratified Datalog & Exact ProbLog Reasoning:** [`to_datalog`](@ref),
  [`reason_datalog`](@ref), [`materialize_datalog!`](@ref), [`explain_derivation`](@ref),
  [`to_problog`](@ref), [`evaluate_cascade`](@ref), and [`compare_policy_scenarios`](@ref).
- **Stafford et al. (2015) `bbnet` & Flagship Datasets:** [`BBNetModel`](@ref),
  [`bbnet_propagate`](@ref), [`bbnet_to_kg`](@ref), sign-corrected
  [`bbnet_to_problog`](@ref), [`rocky_shore_bbnet`](@ref), [`mpa_bbnet`](@ref),
  [`marine_food_web_kg`](@ref), and [`ash_dieback_kg`](@ref).
- **Zero-Dep Semantic Web, Provenance & DOT Export:** [`export_turtle`](@ref),
  [`export_ntriples`](@ref), [`export_jsonld`](@ref), [`export_prov_o`](@ref), and
  [`to_dot`](@ref).
- **Four Optional Ecosystem Extensions:** [`kg_decision_problem`](@ref)
  (`DecisionAnalysis`), [`to_causal_loop_diagram`](@ref) and
  [`to_ranked_causal_loop_diagram`](@ref) (`CausalLoopDiagrams`),
  [`to_boolean_network`](@ref) and [`to_signed_ranked_network`](@ref)
  (`LogicalEcologicalNetworks`), and [`to_bayesian_network`](@ref) (`BayesianNetworks`).
