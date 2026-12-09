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
- **Tabular Survey Ingestion & Open-Interchange I/O:** [`TableMapping`](@ref),
  [`EntityRefCol`](@ref), [`PropertyCol`](@ref), [`ingest_table!`](@ref),
  [`export_entity_table`](@ref), [`export_relation_table`](@ref), [`import_kgx`](@ref),
  [`export_kgx`](@ref), [`import_globi`](@ref), and [`export_globi`](@ref) (pure-Julia
  Biolink KGX and GloBI interchange with zero `CSV.jl`/`DataFrames.jl` dependency).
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
- **ARIA TA1-Aligned Ecological Knowledge Graphs:** [`oak_woodland_kg`](@ref),
  [`oak_rnai_safety_rules`](@ref), [`oak_impulsa_problog`](@ref),
  [`flowering_and_seed_kg`](@ref), [`flowering_regulatory_bbnet`](@ref),
  [`seed_priming_problog`](@ref), [`shield_amphibian_holobiont_kg`](@ref),
  [`shield_probiotic_triage_rules`](@ref), [`shield_holobiont_problog`](@ref),
  [`pollinator_multistressor_kg`](@ref), [`pollinator_spillover_rules`](@ref),
  [`pollinator_resilience_problog`](@ref), [`futuremoss_peatland_kg`](@ref),
  [`futuremoss_screening_rules`](@ref), [`futuremoss_drought_problog`](@ref),
  [`marram_dune_kg`](@ref), [`marram_biosafety_rules`](@ref), and
  [`marram_dune_problog`](@ref).
- **Zero-Dep Semantic Web, Provenance & DOT Export:** [`export_turtle`](@ref),
  [`export_ntriples`](@ref), [`export_jsonld`](@ref), [`export_prov_o`](@ref), and
  [`to_dot`](@ref).
- **Four Optional Ecosystem Extensions:** [`kg_decision_problem`](@ref)
  (`DecisionAnalysis`), [`to_causal_loop_diagram`](@ref) and
  [`to_ranked_causal_loop_diagram`](@ref) (`CausalLoopDiagrams`),
  [`to_boolean_network`](@ref) and [`to_signed_ranked_network`](@ref)
  (`LogicalEcologicalNetworks`), and [`to_bayesian_network`](@ref) (`BayesianNetworks`).
