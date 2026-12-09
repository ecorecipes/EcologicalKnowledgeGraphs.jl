"""
    EcologicalKnowledgeGraphs

Pure-Julia, MIT-licensed, `Catlab`-free Julia 1.13 package for typed ecological knowledge
graphs, declarative SHACL-inspired data-contract validation, multi-hop path queries,
stratified semi-naive `Datalog.jl` reasoning with derivation proof trees, exact ROBDD
`ProbLog.jl` cascades and causal `do`-interventions, Stafford et al. (2015) `bbnet`
triangulation, and zero-dependency W3C Turtle / N-Triples / JSON-LD / PROV-O / GraphViz
DOT export.

# Core Components

- **Typed Knowledge Graph & Schema:** [`EntitySpec`](@ref), [`RelationSpec`](@ref),
  [`PropertySpec`](@ref), [`EcoSchema`](@ref), [`EcoEntity`](@ref), [`EcoEdge`](@ref),
  [`EcoKnowledgeGraph`](@ref), [`add_entity!`](@ref), [`add_entities!`](@ref),
  [`add_relation!`](@ref), [`set_property!`](@ref), [`remove_entity!`](@ref),
  [`remove_relation!`](@ref), [`entity`](@ref), [`entities`](@ref), [`relations`](@ref),
  [`has_entity`](@ref), [`has_relation`](@ref), [`neighbors`](@ref),
  [`predecessors`](@ref), [`subgraph`](@ref), [`graph_summary`](@ref),
  [`entity_profile`](@ref).
- **Per-Entry Scientific Provenance & Auditing:** [`EntryProvenance`](@ref),
  [`ProvenanceAudit`](@ref), [`entity_provenance`](@ref), [`edge_provenance`](@ref),
  [`set_entity_provenance!`](@ref), [`set_edge_provenance!`](@ref),
  [`provenance_audit`](@ref), [`assert_complete_provenance`](@ref),
  [`provenance_summary_table`](@ref).
- **Tabular Survey Ingestion & Open-Interchange I/O:** [`ColumnBinding`](@ref),
  [`EntityRefCol`](@ref), [`PropertyCol`](@ref), [`TableMapping`](@ref),
  [`IngestionReport`](@ref), [`ingest_table!`](@ref), [`export_entity_table`](@ref),
  [`export_relation_table`](@ref), [`import_kgx`](@ref), [`export_kgx`](@ref),
  [`import_globi`](@ref), [`export_globi`](@ref).
- **Declarative SHACL-Style Validation:** [`RelationConstraint`](@ref),
  [`PropertyConstraint`](@ref), [`NodeShape`](@ref), [`ValidationSchema`](@ref),
  [`validation_schema`](@ref), [`ValidationViolation`](@ref), [`ValidationReport`](@ref),
  [`validate_graph`](@ref).
- **Multi-Hop Path & Pattern Queries:** [`PathExpr`](@ref), [`EdgeStep`](@ref),
  [`InvStep`](@ref), [`PlusPath`](@ref), [`StarPath`](@ref), [`SeqPath`](@ref),
  [`AltPath`](@ref), [`inv_step`](@ref), [`one_or_more`](@ref), [`zero_or_more`](@ref),
  [`path_seq`](@ref), [`path_alt`](@ref), [`path_query`](@ref), [`path_pairs`](@ref),
  [`filter_entities`](@ref), [`aggregate_by`](@ref).
- **Datalog & ProbLog Reasoning:** [`to_datalog`](@ref), [`reason_datalog`](@ref),
  [`materialize_datalog!`](@ref), [`explain_derivation`](@ref), [`to_problog`](@ref),
  [`evaluate_cascade`](@ref), [`compare_policy_scenarios`](@ref).
- **Native `bbnet` Compatibility & Built-In Ecological Datasets:** [`BBNetModel`](@ref),
  [`BBNetProblem`](@ref), [`BBNetPropagationResult`](@ref), [`bbnet_scale_to_prob`](@ref),
  [`bbnet_prob_to_scale`](@ref), [`bbnet_propagate`](@ref), [`acyclic_bbnet`](@ref),
  [`bbnet_to_kg`](@ref), [`bbnet_to_problog`](@ref), [`rocky_shore_bbnet`](@ref),
  [`rocky_shore_scenarios`](@ref), [`mpa_bbnet`](@ref), [`mpa_scenarios`](@ref),
  [`marine_food_web_kg`](@ref), [`ash_dieback_kg`](@ref).
- **ARIA TA1-Aligned Ecological Knowledge Graphs & Reasoning Packs:**
  [`oak_woodland_kg`](@ref), [`oak_rnai_safety_rules`](@ref),
  [`oak_impulsa_problog`](@ref), [`flowering_and_seed_kg`](@ref),
  [`flowering_regulatory_bbnet`](@ref), [`seed_priming_problog`](@ref),
  [`shield_amphibian_holobiont_kg`](@ref), [`shield_probiotic_triage_rules`](@ref),
  [`shield_holobiont_problog`](@ref), [`pollinator_multistressor_kg`](@ref),
  [`pollinator_spillover_rules`](@ref), [`pollinator_resilience_problog`](@ref),
  [`futuremoss_peatland_kg`](@ref), [`futuremoss_screening_rules`](@ref),
  [`futuremoss_drought_problog`](@ref), [`marram_dune_kg`](@ref),
  [`marram_biosafety_rules`](@ref), [`marram_dune_problog`](@ref).
- **Semantic Web, Provenance & Visual Export:** [`export_turtle`](@ref),
  [`export_ntriples`](@ref), [`export_jsonld`](@ref), [`export_prov_o`](@ref),
  [`to_dot`](@ref).
- **Optional Weak-Dependency Extensions:** [`kg_decision_problem`](@ref)
  (`DecisionAnalysis`), [`to_causal_loop_diagram`](@ref) and
  [`to_ranked_causal_loop_diagram`](@ref) (`CausalLoopDiagrams`),
  [`to_boolean_network`](@ref) and [`to_signed_ranked_network`](@ref)
  (`LogicalEcologicalNetworks`), and [`to_bayesian_network`](@ref) (`BayesianNetworks`).
"""
module EcologicalKnowledgeGraphs

using Datalog: Datalog
using EcologicalInterfaces: EcologicalInterfaces
using ModelProvenance: CommitmentLedger, ConceptualCommitment, EvidenceLedger,
    KnowledgeGap, LiteratureParameter, VALID_EVIDENCE_GRADES, VALID_GAP_CLASSES,
    VALID_UNCERTAINTY_AXES
using ProbLog: ProbLog
using Tables: Tables

# Typed errors
export KGError, KGSchemaError, KGValidationError, MissingKGExtensionError

# Per-entry scientific provenance & completeness auditing
export EntryProvenance, ProvenanceAudit
export entity_provenance, edge_provenance, set_entity_provenance!, set_edge_provenance!,
    provenance_audit, assert_complete_provenance, provenance_summary_table

# Schema & core knowledge graph
export EntitySpec, RelationSpec, PropertySpec, EcoSchema
export EcoEntity, EcoEdge, EcoKnowledgeGraph
export add_entity!, add_entities!, add_relation!, set_property!, remove_entity!,
    remove_relation!, entity, entities, relations, has_entity, has_relation, neighbors,
    predecessors, subgraph, graph_summary, entity_profile

# Tabular survey ingestion & open-interchange KGX / GloBI I/O
export ColumnBinding, EntityRefCol, PropertyCol, TableMapping, IngestionReport
export ingest_table!, export_entity_table, export_relation_table
export import_kgx, export_kgx, import_globi, export_globi

# Declarative SHACL-inspired validation
export RelationConstraint, PropertyConstraint, NodeShape, ValidationSchema,
    validation_schema, ValidationViolation, ValidationReport, validate_graph

# Multi-hop path & pattern queries
export PathExpr, EdgeStep, InvStep, PlusPath, StarPath, SeqPath, AltPath
export inv_step, one_or_more, zero_or_more, path_seq, path_alt
export path_query, path_pairs, filter_entities, aggregate_by

# First-class Datalog.jl & ProbLog.jl bridges
export to_datalog, reason_datalog, materialize_datalog!, explain_derivation
export to_problog, evaluate_cascade, compare_policy_scenarios

# Native bbnet compatibility & built-in ecological datasets
export BBNetModel, BBNetProblem, BBNetPropagationResult
export bbnet_scale_to_prob, bbnet_prob_to_scale, bbnet_propagate, acyclic_bbnet,
    bbnet_to_kg, bbnet_to_problog
export rocky_shore_bbnet, rocky_shore_scenarios, mpa_bbnet, mpa_scenarios,
    marine_food_web_kg, ash_dieback_kg

# ARIA TA1-aligned ecological knowledge graphs, Datalog rulesets, BBNet & ProbLog packs
export oak_woodland_kg, oak_rnai_safety_rules, oak_impulsa_problog
export flowering_and_seed_kg, flowering_regulatory_bbnet, seed_priming_problog
export shield_amphibian_holobiont_kg, shield_probiotic_triage_rules,
    shield_holobiont_problog
export pollinator_multistressor_kg, pollinator_spillover_rules,
    pollinator_resilience_problog
export futuremoss_peatland_kg, futuremoss_screening_rules, futuremoss_drought_problog
export marram_dune_kg, marram_biosafety_rules, marram_dune_problog

# Semantic web, PROV-O & DOT export
export export_turtle, export_ntriples, export_jsonld, export_prov_o, to_dot

# Weak-dependency extension entry points
export kg_decision_problem, to_causal_loop_diagram, to_ranked_causal_loop_diagram,
    to_boolean_network, to_signed_ranked_network, to_bayesian_network

include("errors.jl")
include("provenance.jl")
include("graph.jl")
include("provenance_audit.jl")
include("tabular.jl")
include("validation.jl")
include("queries.jl")
include("datalog_bridge.jl")
include("problog_bridge.jl")
include("bbnet.jl")
include("datasets.jl")
include("importers.jl")
include("ta1_datasets.jl")
include("export.jl")
include("extensions.jl")

end # module EcologicalKnowledgeGraphs
