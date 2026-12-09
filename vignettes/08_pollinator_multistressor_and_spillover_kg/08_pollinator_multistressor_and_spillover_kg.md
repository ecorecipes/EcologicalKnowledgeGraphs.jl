# UK Pollinator Multi-Stressor, Viral Spillover & Immunity Knowledge Graph
Simon Frost

- [1. Loading the Pollinator Multi-Stressor KG & Per-Entry Provenance
  Audit](#1-loading-the-pollinator-multi-stressor-kg--per-entry-provenance-audit)
- [2. Lossless GloBI Provenance Interchange & Automatic Missing-DOI
  Flagging](#2-lossless-globi-provenance-interchange--automatic-missing-doi-flagging)
- [3. SHACL Contract Validation & Stratified Datalog Spillover
  Screening](#3-shacl-contract-validation--stratified-datalog-spillover-screening)
- [4. Exact ProbLog Multi-Stressor Cascades, Exposure Sweep &
  Conditional
  VOI](#4-exact-problog-multi-stressor-cascades-exposure-sweep--conditional-voi)
- [5. Per-Entry W3C PROV-O Export](#5-per-entry-w3c-prov-o-export)
- [6. Limitations of This Model Class & Open-Set Multi-Model
  Triangulation](#6-limitations-of-this-model-class--open-set-multi-model-triangulation)

> **Scope and Epistemic Status.** This vignette analyses a single static
> knowledge-graph, stratified Datalog, and propositional ProbLog
> screening model built around `pollinator_multistressor_kg()`. It is
> **not** a statutory ecotoxicological pesticide risk assessment, an
> epidemiological forecast of Deformed Wing Virus (DWV) epizootics, or a
> quantitative UK pollination-service projection. Per-entry
> `ModelProvenance` annotations separate published database records
> (**88 of 144 entries, 61.1% `:empirical`** from **DoPI** (Balfour et
> al. 2022), **Virus-Host DB** (Mihara et al. 2016), **PPDB / US EPA
> ECOTOX** (Lewis et al. 2016), and **DRAMP 4.0** (Ma et al. 2025)) from
> representative UK arable crop agrochemical-exposure pathways (**7 of
> 144 entries, 4.9% `:expert_elicitation`**) and exploratory candidate
> interventions — including a hypothetical DWV defective interfering
> particle (`:dwv_defective_interfering`) aligned with public ARIA TA1
> *ResilientPollinators* / *Exeter HLA* and *BeeShield* / *Penn State
> Viral Resilience* concepts — plus illustrative UK landscape monitoring
> scenarios and uncalibrated ProbLog risk parameters (**49 of 144
> entries, 34.0% `:knowledge_gap`**).

Wild UK pollinators — including buff-tailed bumblebees (*Bombus
terrestris*), common carder bees (*B. pascuorum*), red-tailed bumblebees
(*B. lapidarius*), and red mason bees (*Osmia bicornis*) — face
interacting chemical and biological stressors: shared floral foraging
hubs with managed honeybees (*Apis mellifera*) facilitate RNA-virus
spillover (especially DWV-A and DWV-B), whilst sublethal neonicotinoid
and sulfoximine exposures suppress insect innate immunity (Balfour et
al. 2022; Lewis et al. 2016; Mihara et al. 2016). Formalising these
multi-stressor pathways alongside **DRAMP 4.0** antimicrobial peptides
(Ma et al. 2025) and **GloBI** open interaction interchange (Poelen et
al. 2014) enables transparent hazard triage before landscape or colony
trials.

This standalone vignette focuses exclusively on
`pollinator_multistressor_kg()` and demonstrates:

1.  **Per-entry provenance auditing** separating empirical
    DoPI/Virus-Host DB/PPDB/DRAMP records from `:expert_elicitation`
    crop exposures and `:knowledge_gap` candidate interventions and
    illustrative landscape scenarios;
2.  **Lossless GloBI provenance interchange** (`export_globi` /
    `import_globi`; (Poelen et al. 2014)), verifying full citation/grade
    preservation and demonstrating that GloBI records lacking a DOI or
    citation are automatically flagged `:knowledge_gap`;
3.  **SHACL-style validation (`require_provenance = true`)** and
    stratified `Datalog.jl` floral-bridge spillover and pesticide–virus
    co-exposure screening (`pollinator_spillover_rules`,
    `explain_derivation`, `materialize_datalog!`; (Abiteboul et al.
    1995));
4.  **Exact `Rational{BigInt}` `ProbLog.jl` spillover cascades and
    neonicotinoid exposure sensitivity sweeps**
    (`pollinator_resilience_problog`; (De Raedt et al. 2007)) coupled
    with model-conditional `DecisionAnalysis.jl` `evpi`, `evsi`, and
    `ChanceGuardrail` audits; and
5.  **Per-entry W3C PROV-O export** and an explicit audit of
    colony-demographic, toxicological, and landscape mechanisms omitted
    by static graphs.

## 1. Loading the Pollinator Multi-Stressor KG & Per-Entry Provenance Audit

``` julia
using Datalog: Datalog
using DecisionAnalysis: ChanceGuardrail, Experiment, MaxExpectedUtility, decide, evpi,
    evsi, first_choice, guardrail_audit
using EcologicalKnowledgeGraphs
using ProbLog: ProbLog

g_pol, vs_pol = pollinator_multistressor_kg()
sm = graph_summary(g_pol)
prov_audit = assert_complete_provenance(g_pol)

md_table(
    ["Entity Class", "Count", "Summary"],
    [
        [":Pollinator", sm.entity_counts[:Pollinator], "Managed *A. mellifera*, 3 *Bombus*, *O. bicornis*, hoverfly, butterfly"],
        [":ForagePlant", sm.entity_counts[:ForagePlant], "6 shared UK DoPI floral resources (arable, meadow, hedgerow, margin)"],
        [":PollinatorVirus", sm.entity_counts[:PollinatorVirus], "5 Virus-Host DB bee RNA viruses (`DWV-A`, `DWV-B`, `BQCV`, `SBV`, `ABPV`)"],
        [":Agrochemical", sm.entity_counts[:Agrochemical], "5 insecticides/fungicides with PPDB/ECOTOX acute oral bee LD50"],
        [":ImmuneDefence", sm.entity_counts[:ImmuneDefence], "4 DRAMP 4.0 natural AMPs + 1 hypothetical antiviral DIP candidate"],
        [":LandscapeSite", sm.entity_counts[:LandscapeSite], "5 illustrative UK agricultural/semi-natural monitoring scenarios"],
    ],
)
```

| Entity Class | Count | Summary |
|:---|---:|---:|
| :Pollinator | 7 | Managed *A. mellifera*, 3 *Bombus*, *O. bicornis*, hoverfly, butterfly |
| :ForagePlant | 6 | 6 shared UK DoPI floral resources (arable, meadow, hedgerow, margin) |
| :PollinatorVirus | 5 | 5 Virus-Host DB bee RNA viruses (`DWV-A`, `DWV-B`, `BQCV`, `SBV`, `ABPV`) |
| :Agrochemical | 5 | 5 insecticides/fungicides with PPDB/ECOTOX acute oral bee LD50 |
| :ImmuneDefence | 5 | 4 DRAMP 4.0 natural AMPs + 1 hypothetical antiviral DIP candidate |
| :LandscapeSite | 5 | 5 illustrative UK agricultural/semi-natural monitoring scenarios |

Auditing every entity and directed edge confirms 100% attribution
(`complete = true`) and clearly distinguishes database-grounded biology
from illustrative landscape scenarios and exploratory interventions:

``` julia
println(prov_audit)
provenance_audit_table(g_pol)
```

    ProvenanceAudit(:pollinator_multistressor_ta1, entities=33/33, edges=111/111, complete=true)

| Evidence Grade | Entities | Edges | Total Entries | Share (%) |
|:---|---:|---:|---:|---:|
| `:empirical` | 27 | 61 | 88 | 61.1% |
| `:meta_analysis` | 0 | 0 | 0 | 0.0% |
| `:proxy_taxon` | 0 | 0 | 0 | 0.0% |
| `:expert_elicitation` | 0 | 7 | 7 | 4.9% |
| `:knowledge_gap` | 6 | 43 | 49 | 34.0% |
| **Total (attributed)** | 33/33 | 111/111 | 144/144 | 100.0% (`complete = true`) |

``` julia
png_figure(provenance_breakdown_plot(g_pol; title = "Pollinator Multi-Stressor KG: Per-Entry Provenance"))
```

<div id="fig-pollinator-provenance">

<img
src="08_pollinator_multistressor_and_spillover_kg_files/figure-commonmark/fig-pollinator-provenance-output-1.png"
width="1716" height="836" />

Figure 1: Per-entry `ModelProvenance` evidence-grade breakdown for
`pollinator_multistressor_kg()` across all 33 entities and 111 directed
edges (144 entries total). Published DoPI, Virus-Host DB, PPDB/ECOTOX,
and DRAMP 4.0 records carry `:empirical` (88/144), representative arable
crop-application pathways carry `:expert_elicitation` (7/144), and
illustrative UK landscape site profiles plus the hypothetical DWV
defective interfering particle carry `:knowledge_gap` (49/144).

</div>

Inspecting concrete entries via `entity_provenance` and
`edge_provenance` shows all three active tiers directly:

``` julia
spot_pol = [
    ("Entity `:bombus_terrestris`", entity_provenance(g_pol, :bombus_terrestris)),
    ("Entity `:imidacloprid`", entity_provenance(g_pol, :imidacloprid)),
    ("Edge `apis_mellifera --visits_flower--> trifolium_pratense`", edge_provenance(g_pol, :apis_mellifera, :visits_flower, :trifolium_pratense)),
    ("Edge `imidacloprid --applied_to_crop--> brassica_napus`", edge_provenance(g_pol, :imidacloprid, :applied_to_crop, :brassica_napus)),
    ("Entity `:dwv_defective_interfering`", entity_provenance(g_pol, :dwv_defective_interfering)),
    ("Entity `:cambridgeshire_osr`", entity_provenance(g_pol, :cambridgeshire_osr)),
]

md_table(
    ["Graph Entry", "Grade", "Gap Class", "Citation Key", "Source Summary"],
    [[lbl, p.grade, p.gap_class, p.citation_key, p.source] for (lbl, p) in spot_pol],
)
```

| Graph Entry | Grade | Gap Class | Citation Key | Source Summary |
|:---|---:|---:|---:|---:|
| Entity `:bombus_terrestris` | `:empirical` | — | BalfourEtAl2022 | DoPI (Balfour et al. 2022, Ecology / University of Sussex) |
| Entity `:imidacloprid` | `:empirical` | — | LewisEtAl2016 | PPDB / US EPA ECOTOX (Lewis et al. 2016; Olker et al. 2022) |
| Edge `apis_mellifera --visits_flower--> trifolium_pratense` | `:empirical` | — | BalfourEtAl2022 | DoPI (Balfour et al. 2022, Ecology / University of Sussex) |
| Edge `imidacloprid --applied_to_crop--> brassica_napus` | `:expert_elicitation` | — | LewisEtAl2016 | UK agricultural crop agrochemical exposure context |
| Entity `:dwv_defective_interfering` | `:knowledge_gap` | `:structural` | ARIATA1PennStateDIP | Candidate DWV defective interfering particle intervention (not yet field-trialled) |
| Entity `:cambridgeshire_osr` | `:knowledge_gap` | `:observational_proxy` | IllustrativePollinatorLandscape | Illustrative UK agricultural landscape monitoring scenarios |

## 2. Lossless GloBI Provenance Interchange & Automatic Missing-DOI Flagging

Global Biotic Interactions (**GloBI**; (Poelen et al. 2014))
standardises species-interaction records with OBO Relations Ontology
(`RO_*`) URIs and publication DOIs. Pure-Julia `export_globi` and
`import_globi` demonstrate two essential provenance guarantees:

1.  **Lossless biotic-subgraph round-trip:** exporting the ecological
    interaction relations of `pollinator_multistressor_kg()` emits OBO
    `RO_*` URIs, DOIs, and `ecorecipesEvidenceGrade` metadata so
    re-importing preserves 100% of edge grades (`:empirical`,
    `:expert_elicitation`, `:knowledge_gap`).
2.  **Automatic unattributed-record flagging:** when ingesting a raw
    external GloBI TSV without `ecorecipes*` columns, rows carrying a
    `referenceDoi` or citation are graded `:empirical`, whereas any
    interaction row missing a citation and DOI is automatically flagged
    `:knowledge_gap` (`gap_class = :observational_proxy`) — and remains
    flagged across subsequent export/re-import cycles.

``` julia
# 2A. Export and re-import biotic interactions from pollinator_multistressor_kg()
biotic_rels = [:visits_flower, :carries_virus, :susceptible_to_virus, :applied_to_crop, :expresses_defence, :counteracts_virus]
globi_pol_tsv = export_globi(g_pol; relations = biotic_rels)
g_pol_rt = import_globi(IOBuffer(globi_pol_tsv); name = :pollinator_globi_rt)
aud_pol_rt = assert_complete_provenance(g_pol_rt)

# 2B. Raw GloBI TSV containing three DOI-cited interactions and one unattributed row
raw_globi_tsv = """
sourceTaxonId\tsourceTaxonName\tsourceTaxonRank\tinteractionTypeName\tinteractionTypeId\ttargetTaxonId\ttargetTaxonName\ttargetTaxonRank\tlocalityName\tdecimalLatitude\tdecimalLongitude\teventDate\treferenceDoi
NCBI:7460\tApis mellifera\tspecies\tvisitsFlowersOf\thttp://purl.obolibrary.org/obo/RO_0002622\tNCBI:57577\tTrifolium pratense\tspecies\tSussex Chalk Down\t50.86\t-0.14\t2024-06-12\t10.1002/ecy.3801
NCBI:30195\tBombus terrestris\tspecies\tpollinates\thttp://purl.obolibrary.org/obo/RO_0002455\tNCBI:57577\tTrifolium pratense\tspecies\tSussex Chalk Down\t50.86\t-0.14\t2024-06-12\t10.1002/ecy.3801
NCBI:198112\tDeformed wing virus\tspecies\tpathogenOf\thttp://purl.obolibrary.org/obo/RO_0002556\tNCBI:7460\tApis mellifera\tspecies\tDevon Arable Margin\t50.72\t-3.53\t2024-07-01\t10.3390/v8030066
NCBI:30195\tBombus terrestris\tspecies\tvisitsFlowersOf\thttp://purl.obolibrary.org/obo/RO_0002622\tNCBI:3708\tBrassica napus\tspecies\tCambridgeshire OSR Fen\t52.28\t0.14\t2024-05-18\t
"""

g_raw = import_globi(IOBuffer(raw_globi_tsv); name = :uk_pollinator_raw_globi)
raw_rt_tsv = export_globi(g_raw)
g_raw_rt = import_globi(IOBuffer(raw_rt_tsv); name = :uk_pollinator_raw_globi_rt)

md_table(
    ["GloBI Workflow", "Taxa", "Edges", "Empirical Edges", "Expert Edges", "Gap Edges", "Complete"],
    [
        [
            "Pollinator KG biotic subgraph RT",
            aud_pol_rt.total_entities,
            aud_pol_rt.total_edges,
            aud_pol_rt.edge_grade_counts[:empirical],
            aud_pol_rt.edge_grade_counts[:expert_elicitation],
            aud_pol_rt.edge_grade_counts[:knowledge_gap],
            aud_pol_rt.complete,
        ],
        [
            "Raw GloBI TSV (1 missing DOI)",
            provenance_audit(g_raw).total_entities,
            provenance_audit(g_raw).total_edges,
            provenance_audit(g_raw).edge_grade_counts[:empirical],
            provenance_audit(g_raw).edge_grade_counts[:expert_elicitation],
            provenance_audit(g_raw).edge_grade_counts[:knowledge_gap],
            provenance_audit(g_raw).complete,
        ],
        [
            "Raw GloBI TSV after export/re-import",
            provenance_audit(g_raw_rt).total_entities,
            provenance_audit(g_raw_rt).total_edges,
            provenance_audit(g_raw_rt).edge_grade_counts[:empirical],
            provenance_audit(g_raw_rt).edge_grade_counts[:expert_elicitation],
            provenance_audit(g_raw_rt).edge_grade_counts[:knowledge_gap],
            provenance_audit(g_raw_rt).complete,
        ],
    ],
)
```

| GloBI Workflow | Taxa | Edges | Empirical Edges | Expert Edges | Gap Edges | Complete |
|:---|---:|---:|---:|---:|---:|---:|
| Pollinator KG biotic subgraph RT | 28 | 72 | 61 | 7 | 4 | yes |
| Raw GloBI TSV (1 missing DOI) | 5 | 4 | 3 | 0 | 1 | yes |
| Raw GloBI TSV after export/re-import | 5 | 4 | 3 | 0 | 1 | yes |

Inspecting every edge of the re-imported raw GloBI graph confirms that
the uncited *Bombus terrestris* -\> *Brassica napus* interaction
automatically carries `:knowledge_gap`
(`gap_class = :observational_proxy`) alongside its OBO `RO_0002622` URI:

``` julia
md_table(
    ["GloBI Edge", "OBO RO URI", "Reference DOI", "Grade", "Gap Class"],
    [
        [
            "$(entity(g_raw_rt, e.subject).label) --$(e.relation)--> $(entity(g_raw_rt, e.object).label)",
            get(e.properties, :ro_uri, "—"),
            isempty(e.provenance.doi) ? "*(missing)*" : e.provenance.doi,
            e.provenance.grade,
            e.provenance.gap_class,
        ] for e in relations(g_raw_rt)
    ],
)
```

| GloBI Edge | OBO RO URI | Reference DOI | Grade | Gap Class |
|:---|---:|---:|---:|---:|
| Apis mellifera –visits*flowers*of–\> Trifolium pratense | http://purl.obolibrary.org/obo/RO_0002622 | 10.1002/ecy.3801 | `:empirical` | — |
| Bombus terrestris –pollinates–\> Trifolium pratense | http://purl.obolibrary.org/obo/RO_0002455 | 10.1002/ecy.3801 | `:empirical` | — |
| Deformed wing virus –pathogen_of–\> Apis mellifera | http://purl.obolibrary.org/obo/RO_0002556 | 10.3390/v8030066 | `:empirical` | — |
| Bombus terrestris –visits*flowers*of–\> Brassica napus | http://purl.obolibrary.org/obo/RO_0002622 | *(missing)* | `:knowledge_gap` | `:observational_proxy` |

## 3. SHACL Contract Validation & Stratified Datalog Spillover Screening

The strict `ValidationSchema` for `pollinator_multistressor_kg()`
enforces that every `:Pollinator` visits at least one DoPI
`:ForagePlant`, every `:LandscapeSite` records at least one forage
plant, LD50 values are non-negative, and every node and edge carries
provenance (`require_provenance = true`):

``` julia
println("Baseline Pollinator KG conforms (schema + provenance): ", validate_graph(g_pol, vs_pol).conforms)

g_bad = copy(g_pol)
add_entity!(
    g_bad,
    :unattributed_bee,
    :Pollinator;
    label = "Unattributed Solitary Bee",
    properties = (
        common_name = "Unattributed Solitary Bee",
        latin_name = "Andrena sp.",
        guild = :solitary_bee,
        sociality = :solitary,
    ),
)
rep_bad = validate_graph(g_bad, vs_pol)
println("With unattributed pollinator lacking forage links — conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Baseline Pollinator KG conforms (schema + provenance): true
    With unattributed pollinator lacking forage links — conforms: false (2 violations):
      - [visits_flower] Entity :unattributed_bee has 0 :visits_flower link(s), fewer than min_count = 1
      - [provenance] Entity :unattributed_bee is missing required EntryProvenance

Next we execute `pollinator_spillover_rules()` together with three
binary materialisable predicates to discover shared-flower viral
spillover bridges, immune-suppressing pesticide–virus co-exposures
(`LD50 < 1.0 ug/bee`), and antiviral matches — and verify conservative
weakest-premise provenance propagation across `:empirical`,
`:expert_elicitation`, and `:knowledge_gap` inference chains:

``` julia
extra_pol_rules = """
managed_to_wild_bridge(Managed, Wild) :-
    floral_spillover_hub(_, Managed, Wild, _).

chemical_coexposes_wild(Chem, Wild) :-
    pesticide_virus_coexposure(Wild, Chem, _).

defence_protects_wild(Def, Wild) :-
    antiviral_candidate_match(Wild, _, Def).
"""

dl_pol = reason_datalog(g_pol, pollinator_spillover_rules() * "\n" * extra_pol_rules; track_provenance = true)
hubs = Datalog.facts(dl_pol, :floral_spillover_hub)
coexp = Datalog.facts(dl_pol, :pesticide_virus_coexposure)
antiv = Datalog.facts(dl_pol, :antiviral_candidate_match)

hub_counts = Dict{Symbol, Int}()
for t in hubs
    hub_counts[t[1]] = get(hub_counts, t[1], 0) + 1
end

println("Derived floral spillover hub tuples (Plant, Managed, Wild, Virus): ", length(hubs))
println("Derived pesticide-virus co-exposure triples (Wild, Chem, Virus):   ", length(coexp))
println("Derived antiviral candidate matches (Wild, Virus, Defence):        ", length(antiv))

println("\nProof tree for Bombus terrestris × Imidacloprid × DWV-B co-exposure:")
println(explain_derivation(dl_pol, :pesticide_virus_coexposure, :bombus_terrestris, :imidacloprid, :dwv_b))

g_mat = copy(g_pol)
n_br = materialize_datalog!(g_mat, dl_pol, :managed_to_wild_bridge)
n_ch = materialize_datalog!(g_mat, dl_pol, :chemical_coexposes_wild)
n_df = materialize_datalog!(g_mat, dl_pol, :defence_protects_wild)

p_br = edge_provenance(g_mat, :apis_mellifera, :managed_to_wild_bridge, :bombus_terrestris)
p_ch = edge_provenance(g_mat, :imidacloprid, :chemical_coexposes_wild, :bombus_terrestris)
p_def_emp = edge_provenance(g_mat, :defensin_1, :defence_protects_wild, :osmia_bicornis)
p_def_dip = edge_provenance(g_mat, :dwv_defective_interfering, :defence_protects_wild, :bombus_terrestris)

println("\nMaterialised edges: ", n_br, " managed_to_wild_bridge, ", n_ch, " chemical_coexposes_wild, ", n_df, " defence_protects_wild (complete = ", provenance_audit(g_mat).complete, ").")
println("  apis_mellifera --managed_to_wild_bridge--> bombus_terrestris:          ", p_br.grade)
println("  imidacloprid --chemical_coexposes_wild--> bombus_terrestris:           ", p_ch.grade)
println("  defensin_1 --defence_protects_wild--> osmia_bicornis:                  ", p_def_emp.grade)
println("  dwv_defective_interfering --defence_protects_wild--> bombus_terrestris: ", p_def_dip.grade, " (gap_class = ", p_def_dip.gap_class, ")")
```

    Derived floral spillover hub tuples (Plant, Managed, Wild, Virus): 36
    Derived pesticide-virus co-exposure triples (Wild, Chem, Virus):   26
    Derived antiviral candidate matches (Wild, Virus, Defence):        11

    Proof tree for Bombus terrestris × Imidacloprid × DWV-B co-exposure:
    pesticide_virus_coexposure(bombus_terrestris, imidacloprid, dwv_b) [rule 3]
      floral_spillover_hub(brassica_napus, apis_mellifera, bombus_terrestris, dwv_b) [rule 1]
        guild(apis_mellifera, managed_bee) [EDB]
        carries_virus(apis_mellifera, dwv_b) [EDB]
        visits_flower(apis_mellifera, brassica_napus) [EDB]
        visits_flower(bombus_terrestris, brassica_napus) [EDB]
        susceptible_to_virus(bombus_terrestris, dwv_b) [EDB]
      applied_to_crop(imidacloprid, brassica_napus) [EDB]
      high_toxicity_immunosuppressor(imidacloprid) [rule 2]
        agrochemical(imidacloprid) [EDB]
        sublethal_immune_suppression(imidacloprid, true) [EDB]
        acute_oral_ld50_ug_bee(imidacloprid, 0.0037) [EDB]

    Materialised edges: 4 managed_to_wild_bridge, 8 chemical_coexposes_wild, 7 defence_protects_wild (complete = true).
      apis_mellifera --managed_to_wild_bridge--> bombus_terrestris:          empirical
      imidacloprid --chemical_coexposes_wild--> bombus_terrestris:           expert_elicitation
      defensin_1 --defence_protects_wild--> osmia_bicornis:                  empirical
      dwv_defective_interfering --defence_protects_wild--> bombus_terrestris: knowledge_gap (gap_class = structural)

Notice the clean three-tier separation under `materialize_datalog!`:
DoPI + Virus-Host DB shared-flower bridges remain `:empirical`,
pesticide co-exposure chains touching `:applied_to_crop` drop to
`:expert_elicitation`, and antiviral candidate matches separate DRAMP
4.0 natural peptides (`:empirical`) from the hypothetical DWV defective
interfering particle (`:knowledge_gap`, `gap_class = :structural`).

``` julia
chem_ents = sort(
    entities(g_pol; kind = :Agrochemical);
    by = e -> Float64(e.properties[:acute_oral_ld50_ug_bee]),
    rev = true,
)
chem_lbls = [e.label for e in chem_ents]
chem_tox = [-log10(Float64(e.properties[:acute_oral_ld50_ug_bee])) for e in chem_ents]
yc = collect(1:length(chem_lbls))
imm_idx = [i for (i, e) in enumerate(chem_ents) if e.properties[:sublethal_immune_suppression]]
non_idx = [i for (i, e) in enumerate(chem_ents) if !e.properties[:sublethal_immune_suppression]]

p_left = Plots.bar(
    yc[imm_idx],
    chem_tox[imm_idx];
    orientation = :h,
    bar_width = 0.56,
    color = "#D55E00",
    label = "Immune-suppressing",
    yticks = (yc, chem_lbls),
    ylims = (0.3, 6.85),
    xlims = (-1.8, 3.2),
    xlabel = "Acute oral toxicity  -log10(LD50, µg/bee)",
    title = "PPDB Toxicity & Immune Suppression",
    legend = :top,
    legend_columns = 1,
)
Plots.bar!(
    p_left,
    yc[non_idx],
    chem_tox[non_idx];
    orientation = :h,
    bar_width = 0.56,
    color = "#0072B2",
    label = "Not suppressing",
)
Plots.vline!(p_left, [0.0]; linestyle = :dash, color = "#1A202C", linewidth = 1, label = false)
Plots.annotate!(p_left, 0.14, 1.55, Plots.text("LD50 < 1 µg/bee\n(Datalog flag)", 8, :left, "#D55E00"))

plant_ents = sort(
    entities(g_pol; kind = :ForagePlant);
    by = e -> get(hub_counts, e.id, 0),
)
pl_lbls = [e.label for e in plant_ents]
pl_vals = [Float64(get(hub_counts, e.id, 0)) for e in plant_ents]
pl_cols = [e.properties[:habitat_type] === :arable_crop ? "#D55E00" : "#009E73" for e in plant_ents]
yp = collect(1:length(pl_lbls))

p_right = Plots.bar(
    yp,
    pl_vals;
    orientation = :h,
    bar_width = 0.58,
    color = pl_cols,
    alpha = 0.90,
    legend = false,
    yticks = (yp, pl_lbls),
    ylims = (0.3, length(yp) + 0.7),
    xlims = (0.0, maximum(pl_vals) * 1.28),
    xlabel = "Derived spillover tuples (Apis × Wild × Virus)",
    title = "DoPI Shared-Flower Spillover Hubs",
)
for (idx, v) in enumerate(pl_vals)
    tag = v == 0 ? "0 (no Apis link)" : "$(Int(round(v)))"
    x_pos = v == 0 ? 0.55 : v + 0.35
    Plots.annotate!(p_right, x_pos, idx, Plots.text(tag, 8, :left, "#1A202C"))
end

fig_pol1 = Plots.plot(
    p_left,
    p_right;
    layout = (1, 2),
    size = (980, 440),
    left_margin = 10Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig_pol1)
```

<div id="fig-pollinator-toxicity-and-hubs">

<img
src="08_pollinator_multistressor_and_spillover_kg_files/figure-commonmark/fig-pollinator-toxicity-and-hubs-output-1.png"
width="2156" height="968" />

Figure 2: Left: PPDB/ECOTOX acute oral bee toxicity (`-log10(LD50)` in
µg/bee) across five UK agrochemicals coloured by sublethal immune
suppression, showing the `LD50 < 1 µg/bee` threshold that flags
imidacloprid, thiamethoxam, and sulfoxaflor in Datalog. Right: number of
derived *Apis*-to-wild-bee viral spillover tuples per DoPI forage plant,
showing why shared mass-flowering crops (*Brassica napus*) and
hedgerow/meadow hubs (*Rubus fruticosus*, *Trifolium pratense*)
concentrate multi-stressor spillover pathways.

</div>

## 4. Exact ProbLog Multi-Stressor Cascades, Exposure Sweep & Conditional VOI

We evaluate `pollinator_resilience_problog()` across four
`do`-intervention portfolios — `:status_quo`, `:floral_strips`,
`:antiviral_dip`, and `:combined` — and sweep landscape
`neonic_exposure` probability across `p_neonic ∈ [0.0, 0.80]` to test
how strongly pollinator protection rankings depend on local pesticide
pressure.

All probabilities, action costs (`0`, `18`, `24`, `38` illustrative
budget units), utility weights (`100` for
`pollination_service_maintained`, `-30` for `dwv_epizootic`), EVPI,
EVSI, and the 75% pollination-service `ChanceGuardrail` below are
strictly **conditional on this propositional model and illustrative
parameterisation**.

``` julia
pol_prog = pollinator_resilience_problog()
pol_actions = [
    :status_quo => ["antiviral_resilience" => false, "floral_strip_buffer" => false],
    :floral_strips => ["antiviral_resilience" => false, "floral_strip_buffer" => true],
    :antiviral_dip => ["antiviral_resilience" => true, "floral_strip_buffer" => false],
    :combined => ["antiviral_resilience" => true, "floral_strip_buffer" => true],
]
pol_cmp = compare_policy_scenarios(pol_prog, pol_actions; exact = true)

md_table(
    ["Pollinator Policy Regime", "P(DWV Epizootic)", "P(Wild Colony Survival)", "P(Pollination Service)"],
    [
        [
            act,
            pol_cmp[act, "dwv_epizootic"],
            pol_cmp[act, "wild_bee_colony_survival"],
            pol_cmp[act, "pollination_service_maintained"],
        ] for (act, _) in pol_actions
    ];
    digits = 4,
)
```

| Pollinator Policy Regime | P(DWV Epizootic) | P(Wild Colony Survival) | P(Pollination Service) |
|:---|---:|---:|---:|
| `:status_quo` | 53/125 (0.424) | 733/1250 (0.5864) | 733/1250 (0.5864) |
| `:floral_strips` | 32/125 (0.256) | 889/1250 (0.7112) | 3917/5000 (0.7834) |
| `:antiviral_dip` | 18/125 (0.144) | 993/1250 (0.7944) | 993/1250 (0.7944) |
| `:combined` | 9/125 (0.072) | 1059/1250 (0.8472) | 4427/5000 (0.8854) |

``` julia
dp_pol = kg_decision_problem(
    pol_prog,
    pol_actions,
    ["pollination_service_maintained" => 100, "dwv_epizootic" => -30];
    exact = true,
    states = ["neonic_exposure"],
    action_costs = [:status_quo => 0, :floral_strips => 18, :antiviral_dip => 24, :combined => 38],
    baseline = :status_quo,
)
res_pol_meu = decide(dp_pol, MaxExpectedUtility())
v_pol_evpi = evpi(dp_pol)
exp_pol = Experiment(
    Rational{BigInt}[17 // 20 3 // 20; 3 // 20 17 // 20];
    signals = [:residues_detected, :residues_clean],
    states = dp_pol.payoff.states,
)
v_pol_evsi = evsi(dp_pol, exp_pol)

dp_pol_surv = kg_decision_problem(
    pol_prog,
    pol_actions,
    ["pollination_service_maintained" => 1];
    exact = true,
    states = ["neonic_exposure"],
)
gr_pol_70 = ChanceGuardrail(:pollination_floor_70, dp_pol_surv.payoff, 7 // 10, 1 // 1)
gr_pol_75 = ChanceGuardrail(:pollination_floor_75, dp_pol_surv.payoff, 3 // 4, 1 // 1)
aud_pol_70 = guardrail_audit(dp_pol, [gr_pol_70])
aud_pol_75 = guardrail_audit(dp_pol, [gr_pol_75])

md_table(
    ["Conditional Decision Quantity (Illustrative Priors)", "Exact Value"],
    [
        ["Unconstrained MEU policy (model-conditional)", first_choice(res_pol_meu)],
        ["Exact EVPI (resolve landscape neonicotinoid exposure)", v_pol_evpi],
        ["Exact EVSI (85%-accurate pollen-residue assay)", v_pol_evsi],
        ["Guardrail-compliant policy (`P(pollination) >= 0.70` in all states)", aud_pol_70.pure_action],
        ["70% guardrail shadow cost (illustrative units)", aud_pol_70.shadow_cost_pure],
        ["Strict 75% worst-state guardrail (`P(pollination) >= 0.75`)", aud_pol_75.pure_action === nothing ? "infeasible (max 0.7495 under exposure)" : aud_pol_75.pure_action],
    ],
)
```

| Conditional Decision Quantity (Illustrative Priors) | Exact Value |
|:---|---:|
| Unconstrained MEU policy (model-conditional) | `:floral_strips` |
| Exact EVPI (resolve landscape neonicotinoid exposure) | 11/5 (2.2) |
| Exact EVSI (85%-accurate pollen-residue assay) | 113/500 (0.226) |
| Guardrail-compliant policy (`P(pollination) >= 0.70` in all states) | `:combined` |
| 70% guardrail shadow cost (illustrative units) | 107/25 (4.28) |
| Strict 75% worst-state guardrail (`P(pollination) >= 0.75`) | infeasible (max 0.7495 under exposure) |

Notice the sharp sensitivity revealed by exact rational arithmetic:
whilst `:combined` achieves an unconditional pollination probability of
`0.8854`, under confirmed neonicotinoid exposure its worst-state
probability drops to `1499/2000 = 0.7495` — clearing a `70%` worst-state
guardrail (at an illustrative shadow cost relative to `:floral_strips`)
whilst falling `0.0005` short of a strict `75%` worst-state floor.

Now sweep background landscape neonicotinoid/sulfoximine exposure
`p_neonic ∈ [0.0, 0.80]`:

``` julia
function pollinator_neonic_sweep_problog(r_neo::Rational{BigInt})
    neo_fact = r_neo == 0 ? "" : "$(numerator(r_neo))/$(denominator(r_neo))::neonic_exposure."
    return ProbLog.parse_problog(
        """
        $neo_fact
        4/5::shared_flower_contact.
        1/5::antiviral_resilience.
        1/5::floral_strip_buffer.

        4/5::dwv_epizootic :- shared_flower_contact, neonic_exposure, \\+antiviral_resilience, \\+floral_strip_buffer.
        3/10::dwv_epizootic :- shared_flower_contact, neonic_exposure, antiviral_resilience, \\+floral_strip_buffer.
        1/2::dwv_epizootic :- shared_flower_contact, neonic_exposure, \\+antiviral_resilience, floral_strip_buffer.
        3/20::dwv_epizootic :- shared_flower_contact, neonic_exposure, antiviral_resilience, floral_strip_buffer.

        7/20::dwv_epizootic :- shared_flower_contact, \\+neonic_exposure, \\+antiviral_resilience, \\+floral_strip_buffer.
        1/10::dwv_epizootic :- shared_flower_contact, \\+neonic_exposure, antiviral_resilience, \\+floral_strip_buffer.
        1/5::dwv_epizootic :- shared_flower_contact, \\+neonic_exposure, \\+antiviral_resilience, floral_strip_buffer.
        1/20::dwv_epizootic :- shared_flower_contact, \\+neonic_exposure, antiviral_resilience, floral_strip_buffer.

        wild_bee_colony_survival :- \\+dwv_epizootic, \\+neonic_exposure.
        3/4::wild_bee_colony_survival :- \\+dwv_epizootic, neonic_exposure.
        1/5::wild_bee_colony_survival :- dwv_epizootic, \\+neonic_exposure.
        1/20::wild_bee_colony_survival :- dwv_epizootic, neonic_exposure.

        pollination_service_maintained :- wild_bee_colony_survival.
        1/4::pollination_service_maintained :- \\+wild_bee_colony_survival, floral_strip_buffer.

        query(pollination_service_maintained).
        """,
    )
end

neo_grid = Rational{BigInt}[0 // 1, 1 // 10, 1 // 5, 3 // 10, 2 // 5, 1 // 2, 3 // 5, 7 // 10, 4 // 5]
p_sq = Float64[]
p_fl = Float64[]
p_av = Float64[]
p_cb = Float64[]

for r in neo_grid
    sw = compare_policy_scenarios(pollinator_neonic_sweep_problog(r), pol_actions; exact = true)
    push!(p_sq, Float64(sw[:status_quo, "pollination_service_maintained"]))
    push!(p_fl, Float64(sw[:floral_strips, "pollination_service_maintained"]))
    push!(p_av, Float64(sw[:antiviral_dip, "pollination_service_maintained"]))
    push!(p_cb, Float64(sw[:combined, "pollination_service_maintained"]))
end
```

``` julia
pol_lbls = ["Status\nQuo", "Floral\nStrips", "Antiviral\nDIP/HLA", "Combined"]
pol_syms = [:status_quo, :floral_strips, :antiviral_dip, :combined]
v_poll = [Float64(pol_cmp[a, "pollination_service_maintained"]) for a in pol_syms]
v_dwv = [Float64(pol_cmp[a, "dwv_epizootic"]) for a in pol_syms]
xp = collect(1:4)

q1 = Plots.bar(
    xp .- 0.18,
    v_poll;
    bar_width = 0.34,
    color = "#009E73",
    label = "Pollination OK",
    xticks = (xp, pol_lbls),
    xlims = (0.4, 4.6),
    yticks = 0.0:0.25:1.0,
    ylims = (0.0, 1.20),
    ylabel = "Exact ProbLog probability",
    title = "Baseline Pollinator Regimes (Illustrative Priors)",
    legend = :top,
    legend_columns = 2,
)
Plots.bar!(q1, xp .+ 0.18, v_dwv; bar_width = 0.34, color = "#E69F00", alpha = 0.90, label = "DWV Epizootic")
Plots.hline!(q1, [0.75]; linestyle = :dash, color = "#1A202C", linewidth = 1, label = false)
Plots.annotate!(q1, 0.48, 0.79, Plots.text("75% floor", 8, :left, "#1A202C"))

x_neo = Float64.(neo_grid)
q2 = Plots.plot(
    x_neo,
    p_cb;
    color = "#0072B2",
    marker = :circle,
    markersize = 4,
    linewidth = 2,
    label = "Combined",
    xlabel = "Landscape neonicotinoid exposure probability",
    ylabel = "P(pollination service maintained)",
    title = "Sensitivity to Landscape Pesticide Exposure",
    xlims = (-0.02, 0.82),
    yticks = 0.3:0.1:1.0,
    ylims = (0.28, 1.12),
    legend = :top,
    legend_columns = 2,
)
Plots.plot!(q2, x_neo, p_av; color = "#009E73", marker = :diamond, markersize = 4, linewidth = 2, label = "Antiviral DIP/HLA")
Plots.plot!(q2, x_neo, p_fl; color = "#E69F00", marker = :utriangle, markersize = 4, linewidth = 2, label = "Floral strips")
Plots.plot!(q2, x_neo, p_sq; color = "#D55E00", linestyle = :dash, linewidth = 2, label = "Status quo")
Plots.vline!(q2, [0.40]; linestyle = :dashdot, color = "#64748B", linewidth = 1, label = false)
Plots.annotate!(q2, 0.42, 0.35, Plots.text("Baseline (0.40)", 8, :left, "#475569"))

fig_pol2 = Plots.plot(
    q1,
    q2;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 8Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig_pol2)
```

<div id="fig-pollinator-problog-sensitivity">

<img
src="08_pollinator_multistressor_and_spillover_kg_files/figure-commonmark/fig-pollinator-problog-sensitivity-output-1.png"
width="2156" height="990" />

Figure 3: Left: exact ProbLog pollination-service maintenance vs. DWV
epizootic probabilities across four policy regimes under baseline
illustrative priors (`p_neonic = 0.40`). Right: sensitivity of
`P(pollination_service_maintained)` across landscape
neonicotinoid/sulfoximine exposure (`p_neonic ∈ [0.0, 0.80]`),
illustrating how high chemical exposure widens the separation between
status quo, single-lever interventions, and combined floral-buffer +
antiviral regimes.

</div>

## 5. Per-Entry W3C PROV-O Export

Every pollinator, forage plant, agrochemical, viral pathogen, immune
defence, and `EvidenceLedger` DOI exports directly to W3C PROV-O Turtle:

``` julia
prov_pol = export_prov_o(g_pol)
println("Pollinator Multi-Stressor PROV-O: ", length(split(prov_pol, '\n')), " lines (", length(prov_pol), " bytes)\n")

prov_lines = split(prov_pol, '\n')
for anchor in ["ekg:imidacloprid a prov:Entity", "ekg:dwv_defective_interfering a prov:Entity"]
    idx = findfirst(l -> startswith(l, anchor), prov_lines)
    if idx !== nothing
        println("Per-entry PROV-O excerpt (", anchor, "):")
        for line in prov_lines[idx:min(idx + 12, length(prov_lines))]
            println("  ", line)
        end
    end
end
```

    Pollinator Multi-Stressor PROV-O: 2889 lines (139333 bytes)

    Per-entry PROV-O excerpt (ekg:imidacloprid a prov:Entity):
      ekg:imidacloprid a prov:Entity ;
          rdfs:label "Imidacloprid" ;
          prov:wasDerivedFrom ekg:prov_entity_imidacloprid ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:citationKey "LewisEtAl2016" ;
          eco:doi "10.1080/10807039.2016.1169661" ;
          eco:source "PPDB / US EPA ECOTOX (Lewis et al. 2016; Olker et al. 2022)" ;
          eco:note "Curated Apis mellifera acute oral LD50 and sublethal immune toxicity profile" .
      
      ekg:prov_entity_imidacloprid a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
    Per-entry PROV-O excerpt (ekg:dwv_defective_interfering a prov:Entity):
      ekg:dwv_defective_interfering a prov:Entity ;
          rdfs:label "DWV Defective Interfering Particle" ;
          prov:wasDerivedFrom ekg:prov_entity_dwv_defective_interfering ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:gapClass "structural" ;
          eco:citationKey "ARIATA1PennStateDIP" ;
          eco:source "Candidate DWV defective interfering particle intervention (not yet field-trialled)" ;
          eco:note "Illustrative synthetic antiviral DIP candidate pending wild-bee colony efficacy and biosafety validation" .
      
      ekg:prov_entity_dwv_defective_interfering a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "epistemic" ;

## 6. Limitations of This Model Class & Open-Set Multi-Model Triangulation

While `pollinator_multistressor_kg()` unites DoPI, Virus-Host DB,
PPDB/ECOTOX, DRAMP 4.0, and GloBI interchange with auditable per-entry
provenance, a static typed graph and propositional ProbLog program
necessarily omit dynamic ecological, toxicological, and behavioural
mechanisms essential for real pollinator risk management:

- **Colony age/caste demography and *Varroa*–virus coupling:** honeybee
  and bumblebee colonies are age- and caste-structured (queen, nurses,
  foragers, brood) and in *Apis mellifera* DWV-A/B transmission is
  tightly amplified by ectoparasitic *Varroa destructor* mites, not
  captured by static carrier edges.
- **Seasonal foraging phenology:** floral overlap between managed hives
  and wild solitary or social bees shifts rapidly across spring
  oilseed-rape blooms, summer bramble/clover peaks, and late-season
  resource dearths.
- **Continuous sublethal neurotoxicity dose–response curves:**
  neonicotinoids and sulfoximines impair homing navigation, olfactory
  learning, queen fecundity, and innate NF-κB/Toll signalling
  continuously with pollen/nectar concentration rather than as a binary
  `neonic_exposure` flag.
- **Spatial floral-resource landscapes and pesticide drift:** real
  foraging ranges (300 m for *Osmia* vs. \>2 km for *Apis* and
  *Bombus*), field-margin geometry, and multi-year soil residue
  carryover determine realised exposure and dilution effects of floral
  strips.
- **Bipartite plant–pollinator interaction rewiring:** introducing
  wildflower strips or losing dominant pollinators alters visitation
  network nestedness, modularity, and indirect spillover contact rates
  dynamically.
- **Agricultural policy and stakeholder trade-offs:** crop protection
  derogations, beekeeping density limits, and novel antiviral deployment
  involve contested economic, regulatory, and conservation priorities
  (Newman and Peres-Neto 2026).

Accordingly, `pollinator_multistressor_kg()` should serve strictly as an
**auditable multi-stressor screening and GloBI interchange layer**,
triangulated within an open-set multi-model workflow across
complementary `ecorecipes` packages:

- `BipartiteEcologicalNetworks.jl` for weighted plant–pollinator network
  nestedness, modularity, co-extinction cascades, and dynamic
  interaction rewiring;
- `WildlifeEpidemiology.jl` for multi-host *Varroa*–DWV–*Bombus*
  spillover transmission models across floral contact networks;
- `MatrixProjectionModels.jl` and `PopulationViability.jl` for
  caste-structured colony demography, overwintering survival, and
  wild-bee population viability;
- `LandscapeDisturbance.jl` for spatially explicit crop-margin mosaics,
  floral-strip connectivity, and agrochemical drift/degradation; and
- `EcologicalSensitivity.jl` for global sensitivity analysis across
  uncalibrated floral virus persistence and sublethal pesticide–virus
  interaction parameters.

<div id="refs" class="references csl-bib-body hanging-indent">

<div id="ref-AbiteboulEtAl1995" class="csl-entry">

Abiteboul, Serge, Richard Hull, and Victor Vianu. 1995. *Foundations of
Databases*. Addison-Wesley.

</div>

<div id="ref-BalfourEtAl2022" class="csl-entry">

Balfour, Nicholas J., Maria Clara Castellanos, Dave Goulson, Andy
Philippides, and Christopher Johnson. 2022. “DoPI: The Database of
Pollinator Interactions.” *Ecology* 103 (11): e3801.
<https://doi.org/10.1002/ecy.3801>.

</div>

<div id="ref-DeRaedtEtAl2007" class="csl-entry">

De Raedt, Luc, Angelika Kimmig, and Hannu Toivonen. 2007. “ProbLog: A
Probabilistic Prolog and Its Application in Link Discovery.”
*Proceedings of the 20th International Joint Conference on Artificial
Intelligence (IJCAI)*, 2468–73.

</div>

<div id="ref-LewisEtAl2016" class="csl-entry">

Lewis, Kathleen A., John Tzilivakis, Douglas J. Warner, and Andrew
Green. 2016. “An International Database for Pesticide Risk Assessments
and Management.” *Human and Ecological Risk Assessment* 22 (4): 1050–64.
<https://doi.org/10.1080/10807039.2016.1169661>.

</div>

<div id="ref-MaEtAl2025" class="csl-entry">

Ma, Tian, Yue Liu, Bing Yu, et al. 2025. “DRAMP 4.0: An Open-Access Data
Repository Dedicated to the Clinical Translation of Antimicrobial
Peptides.” *Nucleic Acids Research* 53 (D1).
<https://doi.org/10.1093/nar/gkae1046>.

</div>

<div id="ref-MiharaEtAl2016" class="csl-entry">

Mihara, Tomoko, Yosuke Nishimura, Yugo Shimizu, et al. 2016. “Linking
Virus Genomes with Host Taxonomy.” *Viruses* 8 (3): 66.
<https://doi.org/10.3390/v8030066>.

</div>

<div id="ref-NewmanPeresNeto2026" class="csl-entry">

Newman, Erica A., and Pedro R. Peres-Neto. 2026. “Essentially Contested
Concepts in Ecology.” *Ecological Monographs*, ahead of print.
<https://doi.org/10.1002/ecm.70098>.

</div>

<div id="ref-PoelenEtAl2014" class="csl-entry">

Poelen, Jorrit H., James D. Simons, and Christopher J. Mungall. 2014.
“Global Biotic Interactions: An Open Infrastructure to Share and Analyze
Species-Interaction Datasets.” *Ecological Informatics* 24: 148–59.
<https://doi.org/10.1016/j.ecoinf.2014.08.005>.

</div>

</div>
