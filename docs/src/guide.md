```@meta
CurrentModule = EcologicalKnowledgeGraphs
```

# User Guide

## 1. Typed Ecological Knowledge Graphs, Contracts & Per-Entry Provenance

Every [`EcoKnowledgeGraph`](@ref) stores typed [`EcoEntity`](@ref) nodes, directed
[`EcoEdge`](@ref) links, optional [`EcoSchema`](@ref) constraints, and optional
`ModelProvenance.EvidenceLedger` and `ModelProvenance.CommitmentLedger` records.

To prevent silent mixing of curated database facts with cross-taxon transfers, qualitative
expert scores, or illustrative placeholders, every entity and edge may carry an immutable
[`EntryProvenance`](@ref) annotation validated against `ModelProvenance`'s controlled
vocabularies (`:empirical`, `:meta_analysis`, `:proxy_taxon`, `:expert_elicitation`,
`:knowledge_gap`, plus `uncertainty_axis` and `gap_class`). Inspect and audit attribution
with:

- [`entity_provenance`](@ref), [`edge_provenance`](@ref),
  [`set_entity_provenance!`](@ref), and [`set_edge_provenance!`](@ref);
- [`provenance_audit`](@ref), [`assert_complete_provenance`](@ref), and
  [`provenance_summary_table`](@ref) (which returns a `Tables.jl`-compatible summary of
  entity and edge shares per grade); and
- [`validate_graph`](@ref) with `require_provenance = true` on [`EcoSchema`](@ref) or
  [`ValidationSchema`](@ref), enforcing mandatory per-entry attribution alongside
  missing-link, cardinality, target-kind, type, numeric-range, and controlled-vocabulary
  contracts.

All 10 built-in ecological knowledge graphs achieve 100% per-entry attribution across
1,127 entities and directed edges.

## 2. Tabular Survey Ingestion, Lossless KGX/GloBI Interchange & Multi-Hop Queries

Field survey tables in any `Tables.jl` format (vectors of `NamedTuple`s, column tables, or
`DataFrame`s) are ingested declaratively via [`TableMapping`](@ref) and
[`ingest_table!`](@ref), supporting both graph-wide `default_provenance` and per-row
`provenance_col` attribution.

Open biodiversity and microbiome knowledge graphs in Biolink KGX format (KG-Hub /
KG-Microbe) or GloBI interaction tables can be imported and exported losslessly with zero
heavy dependencies via [`import_kgx`](@ref), [`export_kgx`](@ref),
[`import_globi`](@ref), and [`export_globi`](@ref):

- **KGX provenance round-trip:** [`export_kgx`](@ref) emits `ecorecipes_evidence_grade`,
  `ecorecipes_uncertainty_axis`, `ecorecipes_gap_class`, `ecorecipes_citation_key`,
  `ecorecipes_doi`, `ecorecipes_source`, and `ecorecipes_note` columns so re-importing via
  [`import_kgx`](@ref) preserves 100% `provenance_audit` fidelity. External KGX tables
  without `ecorecipes_*` columns automatically map Biolink `knowledge_level` values
  (`knowledge_assertion`, `observation`, `statistical_association`, `prediction`,
  `logical_entailment`, `not_provided`) onto `ModelProvenance` grades.
- **GloBI provenance round-trip:** [`export_globi`](@ref) emits OBO `RO_*` URIs, DOIs, and
  `ecorecipesEvidenceGrade` round-trip metadata; external GloBI TSV rows lacking a DOI or
  citation are automatically flagged `:knowledge_gap` (`gap_class = :observational_proxy`).

Multi-hop queries compose forward [`EdgeStep`](@ref), inverse [`InvStep`](@ref),
transitive [`PlusPath`](@ref) / [`StarPath`](@ref), sequential `/`, and alternation `|`
operators safely even on cyclic interaction networks.

## 3. Datalog Reasoning, Weakest-Premise Materialisation & Exact ProbLog Cascades

- [`reason_datalog`](@ref) lowers entities, relations, and properties directly into
  `Datalog.jl`'s stratified semi-naive engine, producing minimal-depth derivation proof
  trees via [`explain_derivation`](@ref). Materialising binary derived predicates back
  into the graph via [`materialize_datalog!`](@ref) automatically propagates conservative
  **weakest-premise provenance** (so a derivation combining `:empirical` facts with a
  `:knowledge_gap` hypothesis is graded `:knowledge_gap`, never upgraded).
- [`to_problog`](@ref), [`evaluate_cascade`](@ref), and [`compare_policy_scenarios`](@ref)
  run exact `Float64` or `Rational{BigInt}` ROBDD weighted model counting in `ProbLog.jl`,
  keeping observational `evidence` strictly separate from causal `do`-`interventions`.
- [`export_prov_o`](@ref), [`export_turtle`](@ref), and [`export_jsonld`](@ref) emit
  per-entity and per-edge W3C PROV-O triples (`prov:wasDerivedFrom`, `eco:evidenceGrade`,
  `eco:uncertaintyAxis`, `eco:gapClass`, `eco:doi`, `eco:citationKey`).

## 4. Stafford et al. (2015) `bbnet` & Multi-Paradigm Triangulation

[`BBNetModel`](@ref) encodes signed `-4..+4` ecological interaction matrices with explicit
per-entry provenance (defaulting to `:expert_elicitation` for Stafford et al. 2015
benchmarks and `:proxy_taxon` for the FLOR-ID tree transfer). It supports faithful
Stafford et al. (2015) perturbation propagation ([`bbnet_propagate`](@ref)),
schema-validated knowledge-graph lowering ([`bbnet_to_kg`](@ref)), and sign-corrected
probabilistic logic lowering ([`bbnet_to_problog`](@ref)) where positive facilitation
(`w > 0`) and negative suppression (`w < 0`) map monotonically by `abs(w) // 5` rather
than inverting negative weights.

When the corresponding companion packages are loaded with `using`, the same `BBNetModel`
triangulates seamlessly across:

- `DecisionAnalysis.jl` via [`kg_decision_problem`](@ref) (for model-conditional `decide`,
  `evpi`, `evsi`, and `ChanceGuardrail` audits),
- `CausalLoopDiagrams.jl` via [`to_causal_loop_diagram`](@ref) and
  [`to_ranked_causal_loop_diagram`](@ref),
- `LogicalEcologicalNetworks.jl` via [`to_boolean_network`](@ref) and
  [`to_signed_ranked_network`](@ref) (Boolean attractors and continuous `HillCube` ODEs),
  and
- `BayesianNetworks.jl` via [`to_bayesian_network`](@ref) (with fail-closed acyclicity
  checking and explicit [`acyclic_bbnet`](@ref) cycle breaking).

## 5. Ten Individual Built-In Knowledge Graphs & Open-Set Multi-Model Framing

Each of the 10 built-in knowledge graphs has a dedicated standalone vignette documenting
its schema, live per-entry provenance audit, Datalog/ProbLog screening analyses, W3C
PROV-O export, and omitted ecological mechanisms:

1. **NE Atlantic Marine Food Web** ([`marine_food_web_kg`](@ref); 121 entries) —
   trophic cascades, survey ingestion, and conditional VOI (`01_marine_food_web_knowledge_graph`);
2. **UK Ash Dieback** ([`ash_dieback_kg`](@ref); 129 entries) — woodland severity triage,
   associated biodiversity, and conditional management screening (`02_uk_ash_dieback_knowledge_graph`);
3. **Rocky Shore Intertidal Community** ([`rocky_shore_bbnet`](@ref); 104 entries) —
   five-paradigm structural triangulation on an expert-elicited network (`03_rocky_shore_intertidal_bbnet_kg`);
4. **Marine Protected Area Socio-Ecological Network** ([`mpa_bbnet`](@ref); 151 entries) —
   socio-ecological governance trade-offs and sign-inversion audit (`04_mpa_socioecological_bbnet_kg`);
5. **UK Oak Woodland, Immunity & RNAi Off-Target** ([`oak_woodland_kg`](@ref),
   [`oak_rnai_safety_rules`](@ref), [`oak_impulsa_problog`](@ref); 145 entries) — OakEcol
   + PHI-base + FungalTraits RNAi biosafety screening (`05_oak_woodland_immunity_and_rnai_kg`);
6. **Tree Flowering-Time & Seed Priming** ([`flowering_and_seed_kg`](@ref),
   [`flowering_regulatory_bbnet`](@ref), [`seed_priming_problog`](@ref); 76 entries) —
   FLOR-ID / KnetMiner cross-taxon proxy dynamics + Kew/SER SID (`06_flowering_time_and_seed_priming_kg`);
7. **SHIELD Amphibian Skin-Holobiont & Chytrid** ([`shield_amphibian_holobiont_kg`](@ref),
   [`shield_probiotic_triage_rules`](@ref), [`shield_holobiont_problog`](@ref); 94 entries)
   — AmphiBIO + Woodhams DB + MIBiG 4.0 + AmphibianDisease.org + Biolink KGX round-trip
   (`07_shield_amphibian_holobiont_kg`);
8. **UK Pollinator Multi-Stressor & Spillover** ([`pollinator_multistressor_kg`](@ref),
   [`pollinator_spillover_rules`](@ref), [`pollinator_resilience_problog`](@ref); 144
   entries) — DoPI + Virus-Host DB + PPDB/ECOTOX + DRAMP 4.0 + GloBI round-trip
   (`08_pollinator_multistressor_and_spillover_kg`);
9. **FutureMoss Peatland *Sphagnum*** ([`futuremoss_peatland_kg`](@ref),
   [`futuremoss_screening_rules`](@ref), [`futuremoss_drought_problog`](@ref); 79 entries)
   — BRYOATT + Bengtsson et al. + ENVO donor screening (`09_futuremoss_peatland_sphagnum_kg`);
10. **Marram Grass Coastal Dune & TA5 Biosafety** ([`marram_dune_kg`](@ref),
    [`marram_biosafety_rules`](@ref), [`marram_dune_problog`](@ref); 84 entries) —
    TRY v5 + LEDA + sPlotOpen + IUCN GISD geographic containment guardrails
    (`10_marram_dune_and_biosafety_kg`).

Because static typed graphs, Datalog rules, and propositional ProbLog models omit
continuous demography, spatial dispersal, mechanistic physiology, and contested social
governance dynamics, every built-in KG should be used strictly as one transparent
screening layer triangulated against complementary mechanistic, demographic, spatial,
epidemiological, and sensitivity-analysis packages across the `ecorecipes` ecosystem.
