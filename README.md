# EcologicalKnowledgeGraphs.jl

Pure-Julia, MIT-licensed, `Catlab`-free Julia 1.13 package for **typed ecological
knowledge graphs**: combining schema-backed entity–relation–property graphs, per-entry
scientific provenance auditing (`EntryProvenance`), `Tables.jl` field-survey ingestion,
SHACL-inspired contract validation, multi-hop property-path queries, stratified semi-naive
`Datalog.jl` reasoning with derivation proof trees, exact ROBDD `ProbLog.jl` trophic
cascades and causal `do`-interventions, Stafford et al. (2015) `bbnet` triangulation
(with sign-corrected probabilistic lowering), and zero-dependency W3C Turtle, N-Triples,
JSON-LD, PROV-O, and GraphViz DOT export.

## Core Design Principles

- **Lean, Catlab-free core (`[deps]`):** depends only on `Datalog`,
  `EcologicalInterfaces`, `ModelProvenance`, `ProbLog`, and `Tables` — zero `Catlab`,
  `DuckDB`, `SQLite`, `LMDB`, `Arrow`, `Graphviz_jll`, `HTTP`, `EzXML`, or `Plots`.
- **Per-entry scientific provenance & epistemic transparency:** every entity and directed
  edge supports an immutable `EntryProvenance` record grounded in `ModelProvenance`'s
  five-tier evidence taxonomy (`:empirical`, `:meta_analysis`, `:proxy_taxon`,
  `:expert_elicitation`, `:knowledge_gap`), audited via `provenance_audit`,
  `assert_complete_provenance`, `provenance_summary_table`, and `require_provenance = true`
  contracts, with conservative weakest-premise propagation in `materialize_datalog!`. All
  10 built-in ecological knowledge graphs carry 100% per-entry attribution across 1,127
  entities and directed edges.
- **Declarative data contracts:** `EcoSchema` and `ValidationSchema` validate required
  links, cardinality limits, target entity classes, value types, inclusive numeric ranges
  (e.g. `-4 <= weight <= 4`, `0 <= infection_pct <= 100`), controlled vocabularies, and
  mandatory provenance completeness (`require_provenance = true`).
- **Exact logic & probabilistic cascades:** lowers directly into `Datalog.jl` (with
  minimal-depth proof trees via `explain_derivation`) and `ProbLog.jl` (exact
  `Rational{BigInt}` ROBDD weighted model counting with causal `do`-interventions).
- **Sign-faithful `bbnet` triangulation:** implements Stafford et al. (2015) iterative
  propagation alongside sign-corrected `bbnet_to_problog` (separating `w > 0`
  `facilitates` from `w < 0` `suppresses` so strong suppression `-4` maps to high
  suppression probability `0.8`, never inverted `0.1`).
- **Zero-dependency open-interchange I/O with lossless provenance:** native pure-Julia
  Biolink KGX (`import_kgx` / `export_kgx`, unlocking KG-Hub / KG-Microbe with Biolink
  `knowledge_level` mapping and `ecorecipes_*` provenance columns) and GloBI
  (`import_globi` / `export_globi`, with OBO `RO_*` URIs, automatic missing-DOI
  `:knowledge_gap` flagging, and lossless provenance round-tripping) consuming files, `IO`
  streams, or `Tables.jl` tables without `CSV.jl` or `DataFrames.jl`.
- **Single model class within open-set multi-model triangulation:** every built-in
  knowledge graph represents one transparent, falsifiable rule/graph screening model
  family — **not** an authoritative ecological forecast or statutory regulatory clearance.
  Each standalone vignette explicitly audits provenance grades, separates published data
  from exploratory priors, and identifies omitted biophysical mechanisms alongside
  complementary mechanistic, demographic, epidemiological, spatial, and quantitative-genetic
  packages across the `ecorecipes` ecosystem.
- **Four zero-overwrite weak-dependency extensions:**
  - `DecisionAnalysis` (`kg_decision_problem` for model-conditional exact `decide`, `evpi`,
    `evsi`, and `ChanceGuardrail` audits)
  - `CausalLoopDiagrams` (`to_causal_loop_diagram`, `to_ranked_causal_loop_diagram`)
  - `LogicalEcologicalNetworks` (`to_boolean_network`, `to_signed_ranked_network`)
  - `BayesianNetworks` (`to_bayesian_network` compiling acyclic interaction models to
    calibrated `BayesModel` CPTs)

## Quick Start

```julia
using EcologicalKnowledgeGraphs

# Load the built-in NE Atlantic marine food web (44 entities, 77 edges; 100% attributed)
g = marine_food_web_kg()
validate_graph(g)
assert_complete_provenance(g)

# Multi-hop property paths: all prey in the orca's transitive food chain
orca_chain = path_query(g, :orca, one_or_more(:feeds_on))

# Stratified Datalog reasoning with proof trees
dl = reason_datalog(g, """
    depends_on(X, Y) :- feeds_on(X, Y).
    depends_on(X, Z) :- depends_on(X, Y), depends_on(Y, Z).
""")
explain_derivation(dl, :depends_on, :orca, :phytoplankton)

# Stafford et al. (2015) rocky shore bbnet + sign-corrected exact ProbLog
rs = rocky_shore_bbnet()
prop = bbnet_propagate(rs, [:dogwhelk => -4])
pl = bbnet_to_problog(rs; queries = ["indirect_facilitation(dogwhelk, green_algae)"])
evaluate_cascade(pl; exact = true)
```

## Vignettes

Start with the hands-on introductory tutorial, followed by 10 domain case studies (each
rendered as a standalone executed Quarto vignette with live per-entry provenance auditing,
sensitivity analysis, W3C PROV-O export, and explicit epistemic-humility framing):

0. **Building Your Own Ecological Knowledge Graph from a Species Table** ([`00_building_a_knowledge_graph`](vignettes/00_building_a_knowledge_graph/00_building_a_knowledge_graph.md)) — build a graph from scratch (`EcoSchema`, `ingest_table!`, `add_relation!`, `validate_graph`, `path_query`, `reason_datalog`, and tabular / RDF / PROV-O / DOT export)
1. **Northeastern Atlantic Marine Food Web Knowledge Graph** ([`01_marine_food_web_knowledge_graph`](vignettes/01_marine_food_web_knowledge_graph/01_marine_food_web_knowledge_graph.md)) — `marine_food_web_kg()` (121 entries)
2. **UK Ash Dieback Knowledge Graph: Disease Triage and Conditional Policy Analysis** ([`02_uk_ash_dieback_knowledge_graph`](vignettes/02_uk_ash_dieback_knowledge_graph/02_uk_ash_dieback_knowledge_graph.md)) — `ash_dieback_kg()` (129 entries)
3. **Rocky Shore Intertidal Community Knowledge Graph: Five-Paradigm Triangulation** ([`03_rocky_shore_intertidal_bbnet_kg`](vignettes/03_rocky_shore_intertidal_bbnet_kg/03_rocky_shore_intertidal_bbnet_kg.md)) — `rocky_shore_bbnet()` (104 entries)
4. **Marine Protected Area Socio-Ecological Network Knowledge Graph** ([`04_mpa_socioecological_bbnet_kg`](vignettes/04_mpa_socioecological_bbnet_kg/04_mpa_socioecological_bbnet_kg.md)) — `mpa_bbnet()` (151 entries)
5. **UK Oak Woodland Immunity & RNAi Off-Target Screening Knowledge Graph** ([`05_oak_woodland_immunity_and_rnai_kg`](vignettes/05_oak_woodland_immunity_and_rnai_kg/05_oak_woodland_immunity_and_rnai_kg.md)) — `oak_woodland_kg()` (145 entries)
6. **Tree Flowering-Time Regulatory Network & Seed-Priming Knowledge Graph** ([`06_flowering_time_and_seed_priming_kg`](vignettes/06_flowering_time_and_seed_priming_kg/06_flowering_time_and_seed_priming_kg.md)) — `flowering_and_seed_kg()` + `flowering_regulatory_bbnet()` (76 entries)
7. **SHIELD Amphibian Skin-Holobiont & Chytrid Biosafety Knowledge Graph** ([`07_shield_amphibian_holobiont_kg`](vignettes/07_shield_amphibian_holobiont_kg/07_shield_amphibian_holobiont_kg.md)) — `shield_amphibian_holobiont_kg()` + Biolink KGX round-trip (94 entries)
8. **UK Pollinator Multi-Stressor, Viral Spillover & Immunity Knowledge Graph** ([`08_pollinator_multistressor_and_spillover_kg`](vignettes/08_pollinator_multistressor_and_spillover_kg/08_pollinator_multistressor_and_spillover_kg.md)) — `pollinator_multistressor_kg()` + GloBI round-trip (144 entries)
9. **FutureMoss Peatland Sphagnum Drought Resilience & Carbon Knowledge Graph** ([`09_futuremoss_peatland_sphagnum_kg`](vignettes/09_futuremoss_peatland_sphagnum_kg/09_futuremoss_peatland_sphagnum_kg.md)) — `futuremoss_peatland_kg()` (79 entries)
10. **Marram Grass Coastal Dune Adaptation & TA5 Biosafety Governance Knowledge Graph** ([`10_marram_dune_and_biosafety_kg`](vignettes/10_marram_dune_and_biosafety_kg/10_marram_dune_and_biosafety_kg.md)) — `marram_dune_kg()` (84 entries)

## License

MIT License — Copyright (c) 2026 Simon Frost.
