```@meta
CurrentModule = EcologicalKnowledgeGraphs
```

# EcologicalKnowledgeGraphs.jl

`EcologicalKnowledgeGraphs.jl` is a pure-Julia, MIT-licensed, `Catlab`-free Julia 1.13
package for building, auditing, validating, querying, reasoning over, and exporting
**typed ecological knowledge graphs**.

## Overview

- **Typed Knowledge Graphs & Schemas:** [`EcoSchema`](@ref), [`EntitySpec`](@ref),
  [`RelationSpec`](@ref), [`PropertySpec`](@ref), [`EcoEntity`](@ref), [`EcoEdge`](@ref),
  and [`EcoKnowledgeGraph`](@ref) with fast forward/reverse adjacency indices and concise
  bounded entity profiles ([`entity_profile`](@ref)).
- **Per-Entry Scientific Provenance & Auditing:** [`EntryProvenance`](@ref),
  [`ProvenanceAudit`](@ref), [`entity_provenance`](@ref), [`edge_provenance`](@ref),
  [`set_entity_provenance!`](@ref), [`set_edge_provenance!`](@ref),
  [`provenance_audit`](@ref), [`assert_complete_provenance`](@ref), and
  [`provenance_summary_table`](@ref) grounded in `ModelProvenance`'s controlled
  five-grade evidence taxonomy (`:empirical`, `:meta_analysis`, `:proxy_taxon`,
  `:expert_elicitation`, `:knowledge_gap`), with 100% coverage across all 10 built-in
  ecological knowledge graphs (1,127 entities and directed edges).
- **Tabular Survey Ingestion & Lossless Open-Interchange I/O:** [`TableMapping`](@ref),
  [`EntityRefCol`](@ref), [`PropertyCol`](@ref), [`ingest_table!`](@ref),
  [`export_entity_table`](@ref), [`export_relation_table`](@ref), [`import_kgx`](@ref),
  [`export_kgx`](@ref), [`import_globi`](@ref), and [`export_globi`](@ref) (pure-Julia
  Biolink KGX and GloBI interchange preserving per-entry provenance with zero
  `CSV.jl`/`DataFrames.jl` dependency).
- **SHACL-Inspired Validation:** [`ValidationSchema`](@ref), [`NodeShape`](@ref),
  [`RelationConstraint`](@ref), [`PropertyConstraint`](@ref), [`validation_schema`](@ref),
  and [`validate_graph`](@ref) with opt-in `require_provenance = true` completeness
  enforcement.
- **Multi-Hop Property Paths:** [`EdgeStep`](@ref), [`InvStep`](@ref), [`PlusPath`](@ref),
  [`StarPath`](@ref), [`SeqPath`](@ref), [`AltPath`](@ref), [`path_query`](@ref),
  [`path_pairs`](@ref), [`filter_entities`](@ref), and [`aggregate_by`](@ref).
- **Stratified Datalog & Exact ProbLog Reasoning:** [`to_datalog`](@ref),
  [`reason_datalog`](@ref), [`materialize_datalog!`](@ref) (with conservative
  weakest-premise provenance propagation), [`explain_derivation`](@ref),
  [`to_problog`](@ref), [`evaluate_cascade`](@ref), and
  [`compare_policy_scenarios`](@ref).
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
  [`export_ntriples`](@ref), [`export_jsonld`](@ref), [`export_prov_o`](@ref) (including
  per-entity and per-edge W3C PROV-O triples), and [`to_dot`](@ref).
- **Four Optional Ecosystem Extensions:** [`kg_decision_problem`](@ref)
  (`DecisionAnalysis`), [`to_causal_loop_diagram`](@ref) and
  [`to_ranked_causal_loop_diagram`](@ref) (`CausalLoopDiagrams`),
  [`to_boolean_network`](@ref) and [`to_signed_ranked_network`](@ref)
  (`LogicalEcologicalNetworks`), and [`to_bayesian_network`](@ref) (`BayesianNetworks`).

## Epistemic Positioning & Standalone Vignettes

Every knowledge graph in `EcologicalKnowledgeGraphs.jl` represents **one transparent,
falsifiable rule/graph model class** rather than an authoritative ecological forecast or
regulatory clearance. All 10 built-in knowledge graphs are documented in individual
executed vignettes (see the **Vignettes** sidebar), each auditing per-entry evidence
grades, performing sensitivity analyses over uncalibrated priors, and naming omitted
biophysical mechanisms alongside complementary packages across the `ecorecipes`
open-set multi-model ecosystem.
