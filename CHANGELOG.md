# Changelog

All notable changes to `EcologicalKnowledgeGraphs.jl` are documented in this file.
This project follows [Semantic Versioning](https://semver.org/).

## [0.1.2] - 2026-12-09

### Added

- Structured, auditable **per-entry scientific provenance** (`src/provenance.jl` and
  `src/provenance_audit.jl`) grounded directly in `ModelProvenance`'s controlled
  vocabularies (`VALID_EVIDENCE_GRADES`, `VALID_UNCERTAINTY_AXES`, `VALID_GAP_CLASSES`):
  - Immutable `EntryProvenance` attached optionally to every `EcoEntity` and `EcoEdge`
    (with 100% backward-compatible constructors, `entity_provenance`, `edge_provenance`,
    `set_entity_provenance!`, `set_edge_provenance!`, and `TableMapping` /
    `ingest_table!` support via `default_provenance` and per-row `provenance_col`).
  - Per-entry completeness auditing via `ProvenanceAudit`, `provenance_audit`,
    `assert_complete_provenance`, and `Tables.jl`-compatible `provenance_summary_table`,
    plus opt-in `require_provenance::Bool` enforcement on `EcoSchema` and
    `ValidationSchema`.
  - Conservative weakest-premise grade propagation in `materialize_datalog!` and
    provenance preservation across `copy`, `subgraph`, and `BBNetModel` / `bbnet_to_kg`.
- 100% entity- and edge-level `EntryProvenance` coverage (with `require_provenance = true`,
  totalling 1,127 attributed entities and directed edges) across all 10 built-in
  ecological knowledge graphs (`marine_food_web_kg`, `ash_dieback_kg`,
  `bbnet_to_kg(rocky_shore_bbnet())`, `bbnet_to_kg(mpa_bbnet())`, `oak_woodland_kg`,
  `flowering_and_seed_kg`, `shield_amphibian_holobiont_kg`,
  `pollinator_multistressor_kg`, `futuremoss_peatland_kg`, and `marram_dune_kg`),
  transparently distinguishing curated database facts (`:empirical`, `:meta_analysis`),
  cross-taxon/in-vitro transfers (`:proxy_taxon`), qualitative expert matrices
  (`:expert_elicitation`), and illustrative surveys or hypothetical interventions
  (`:knowledge_gap`).
- Lossless per-entry provenance round-tripping in `import_kgx` / `export_kgx`
  (`ecorecipes_evidence_grade`, `ecorecipes_gap_class`, `ecorecipes_citation_key`,
  `ecorecipes_doi`, plus Biolink `knowledge_level` mapping) and `import_globi` /
  `export_globi`, plus per-entity and per-edge W3C PROV-O emission (`prov:wasDerivedFrom`,
  `eco:evidenceGrade`, `eco:uncertaintyAxis`, `eco:gapClass`, `eco:doi`,
  `eco:citationKey`) in `export_prov_o`, `export_turtle`, and `export_jsonld`.
- Refactored the vignette suite into **10 standalone, single-KG executed Quarto vignettes**
  (`01` through `10` — one built-in knowledge graph per vignette, replacing the earlier
  mixed `bbnet` and TA1 bundles) with live per-entry provenance auditing (`provenance_audit`,
  `provenance_audit_table`, `provenance_breakdown_plot`), lossless KGX/GloBI provenance
  round-trips, parametric sensitivity sweeps, per-entry W3C PROV-O exports, and explicit
  epistemic-humility / open-set multi-model triangulation sections throughout.

## [0.1.1] - 2026-12-09

### Added

- Pure-Julia, zero-heavy-dependency open-interchange importers and exporters
  (`src/importers.jl`):
  - `import_kgx` / `export_kgx` for Biolink KGX TSV/Tables.jl graphs (KG-Hub /
    KG-Microbe; Caufield et al. 2023), supporting multi-category pipe CURIEs,
    `strict_nodes`, tab/newline escaping, lossless round-trips, and automatic
    `ModelProvenance.EvidenceLedger` population.
  - `import_globi` / `export_globi` for Global Biotic Interactions (GloBI; Poelen et al.
    2014) TSV/CSV/Tables.jl interaction records with camelCase-to-snake_case relation
    normalisation, OBO Relations Ontology (`RO_*`) URI mapping, taxon deduplication, and
    DOI provenance.
- Six literature-grounded ARIA TA1-aligned ecological knowledge graphs with strict
  `ValidationSchema` contracts, primary-DOI `ModelProvenance.EvidenceLedger`s, stratified
  `Datalog` rulesets, `BBNetModel`, and exact `Rational{BigInt}` `ProbLog` models
  (`src/ta1_datasets.jl`):
  - UK Oak Woodland, Immunity & RNAi Off-Target KG (`oak_woodland_kg`,
    `oak_rnai_safety_rules`, `oak_impulsa_problog`; OakEcol + PHI-base + FungalTraits).
  - Tree Flowering-Time Regulatory Network & Seed-Priming KG (`flowering_and_seed_kg`,
    `flowering_regulatory_bbnet`, `seed_priming_problog`; FLOR-ID + KnetMiner + Kew/SER
    SID).
  - SHIELD Amphibian Skin-Holobiont & Chytrid KG (`shield_amphibian_holobiont_kg`,
    `shield_probiotic_triage_rules`, `shield_holobiont_problog`; AmphiBIO + Woodhams DB +
    MIBiG 4.0 + AmphibianDisease.org).
  - UK Pollinator Multi-Stressor, Viral Spillover & AMP Immunity KG
    (`pollinator_multistressor_kg`, `pollinator_spillover_rules`,
    `pollinator_resilience_problog`; DoPI + Virus-Host DB + PPDB/ECOTOX + DRAMP 4.0).
  - FutureMoss Peatland *Sphagnum* Drought & Carbon KG (`futuremoss_peatland_kg`,
    `futuremoss_screening_rules`, `futuremoss_drought_problog`; BRYOATT + Bengtsson et
    al. + ENVO).
  - Marram Grass Coastal Dune & TA5 Biosafety KG (`marram_dune_kg`,
    `marram_biosafety_rules`, `marram_dune_problog`; PLANTATT + LEDA + TRY v5 + IUCN
    GISD).
- Two new executed Quarto vignettes (`04_ta1_holobiont_and_pollinator_kgs` and
  `05_ta1_trees_peatland_and_dune_kgs`) synced into `docs/src/vignettes/`.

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
