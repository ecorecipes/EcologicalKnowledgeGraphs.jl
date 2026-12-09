# SHIELD Amphibian Skin-Holobiont & Chytrid Biosafety Knowledge Graph
Simon Frost

- [1. Loading the SHIELD Holobiont KG & Per-Entry Provenance
  Audit](#1-loading-the-shield-holobiont-kg--per-entry-provenance-audit)
- [2. Lossless Biolink KGX / KG-Microbe Provenance
  Round-Trip](#2-lossless-biolink-kgx--kg-microbe-provenance-round-trip)
- [3. SHACL Contract Validation & Biosafety-First Datalog
  Triage](#3-shacl-contract-validation--biosafety-first-datalog-triage)
- [4. Exact ProbLog Bioaugmentation Cascades, Durability Sweep &
  Conditional
  VOI](#4-exact-problog-bioaugmentation-cascades-durability-sweep--conditional-voi)
- [5. Per-Entry W3C PROV-O Export](#5-per-entry-w3c-prov-o-export)
- [6. Limitations of This Model Class & Open-Set Multi-Model
  Triangulation](#6-limitations-of-this-model-class--open-set-multi-model-triangulation)

> **Scope and Epistemic Status.** This vignette analyses a single static
> knowledge-graph, stratified Datalog, and propositional ProbLog
> screening model built around `shield_amphibian_holobiont_kg()`. It is
> **not** an epidemiological proof of probiotic efficacy, a wild-pond
> chytridiomycosis forecast, or a regulatory biosafety clearance for
> releasing wild or engineered commensal bacteria into amphibian
> habitats. Per-entry `ModelProvenance` annotations explicitly separate
> curated database records (**50 of 94 entries, 53.2% `:empirical`**
> from **AmphiBIO** (Oliveira et al. 2017), the **Woodhams Antifungal
> Isolates DB / AmphiBac** foundation (Woodhams et al. 2015), **MIBiG
> 4.0** (Zdouc et al. 2025), and **AmphibianDisease.org** (Koo et al.
> 2021)) from laboratory *in vitro* antifungal inhibition extrapolated
> to wild amphibian skin protection (**16 of 94 entries, 17.0%
> `:proxy_taxon`**) and hypothetical engineered ARIA TA1 *SHIELD*
> commensal lineages, synthetic anti-chytrid antimicrobial peptides,
> illustrative surveillance site metrics, and uncalibrated ProbLog
> colonisation/outbreak priors (**28 of 94 entries, 29.8%
> `:knowledge_gap`**).

Amphibian chytridiomycosis — driven by the global panzootic lineage of
*Batrachochytrium dendrobatidis* (*Bd*-GPL) and the cold-adapted
salamander pathogen *B. salamandrivorans* (*Bsal*) — threatens European
and UK amphibians, including fire salamanders (*Salamandra salamandra*)
and great crested newts (*Triturus cristatus*) (Koo et al. 2021). Public
ARIA TA1 *SHIELD* concepts explore augmenting protective amphibian skin
microbiomes (such as violacein-producing *Janthinobacterium lividum* and
2,4-DAPG-producing *Pseudomonas fluorescens*) alongside thermal refugia,
making biosafety-first isolate filtering and interoperable provenance
tracking indispensable before mesocosm or field evaluation.

This standalone vignette focuses exclusively on
`shield_amphibian_holobiont_kg()` and demonstrates:

1.  **Per-entry provenance auditing** distinguishing `:empirical`
    wildlife and BGC records from `:proxy_taxon` *in vitro*
    extrapolations and `:knowledge_gap` engineered strains and
    surveillance placeholders;
2.  **Lossless Biolink KGX / KG-Microbe provenance interchange**
    (`export_kgx` / `import_kgx`; (Caufield et al. 2023)), demonstrating
    both full-graph round-trip fidelity via `ecorecipes_*` columns and
    automatic Biolink `knowledge_level` grade mapping;
3.  **SHACL-style validation (`require_provenance = true`)** and
    stratified `Datalog.jl` biosafety-first probiotic triage
    (`shield_probiotic_triage_rules`, `explain_derivation`,
    `materialize_datalog!`; (Abiteboul et al. 1995)), automatically
    excluding opportunistic hazard *Serratia marcescens* despite high
    *in vitro* potency;
4.  **Exact `Rational{BigInt}` `ProbLog.jl` bioaugmentation scenarios
    and durability sensitivity sweeps** (`shield_holobiont_problog`; (De
    Raedt et al. 2007)) wired into model-conditional
    `DecisionAnalysis.jl` `evpi`, `evsi`, and `ChanceGuardrail` audits;
    and
5.  **Per-entry W3C PROV-O export** and an explicit review of
    epidemiological, microbiome, and governance mechanisms omitted by
    static screening graphs.

## 1. Loading the SHIELD Holobiont KG & Per-Entry Provenance Audit

``` julia
using Datalog: Datalog
using DecisionAnalysis: ChanceGuardrail, Experiment, MaxExpectedUtility, decide, evpi,
    evsi, first_choice, guardrail_audit
using EcologicalKnowledgeGraphs
using ProbLog: ProbLog

g_sh, vs_sh = shield_amphibian_holobiont_kg()
sm = graph_summary(g_sh)
prov_audit = assert_complete_provenance(g_sh)

md_table(
    ["Entity Class", "Count", "Summary"],
    [
        [":AmphibianHost", sm.entity_counts[:AmphibianHost], "6 UK/European hosts with AmphiBIO traits"],
        [":ChytridPathogen", sm.entity_counts[:ChytridPathogen], "*Bd*-GPL (19.0 °C opt.) and *Bsal* (12.5 °C opt.)"],
        [":BacterialIsolate", sm.entity_counts[:BacterialIsolate], "5 wild Woodhams DB isolates + 2 hypothetical SHIELD strains"],
        [":AntifungalMetabolite", sm.entity_counts[:AntifungalMetabolite], "4 MIBiG 4.0 natural BGCs + 1 synthetic AMP placeholder"],
        [":SurveillanceSite", sm.entity_counts[:SurveillanceSite], "6 illustrative UK/European sites patterned on AmphibianDisease.org"],
    ],
)
```

| Entity Class | Count | Summary |
|:---|---:|---:|
| :AmphibianHost | 6 | 6 UK/European hosts with AmphiBIO traits |
| :ChytridPathogen | 2 | *Bd*-GPL (19.0 °C opt.) and *Bsal* (12.5 °C opt.) |
| :BacterialIsolate | 7 | 5 wild Woodhams DB isolates + 2 hypothetical SHIELD strains |
| :AntifungalMetabolite | 5 | 4 MIBiG 4.0 natural BGCs + 1 synthetic AMP placeholder |
| :SurveillanceSite | 6 | 6 illustrative UK/European sites patterned on AmphibianDisease.org |

Auditing every entity and directed edge confirms 100% attribution
(`complete = true`) and transparently quantifies how much of the graph
rests on published databases versus *in vitro* transfers or synthetic
SHIELD placeholders:

``` julia
println(prov_audit)
provenance_audit_table(g_sh)
```

    ProvenanceAudit(:shield_holobiont_ta1, entities=26/26, edges=68/68, complete=true)

| Evidence Grade | Entities | Edges | Total Entries | Share (%) |
|:---|---:|---:|---:|---:|
| `:empirical` | 17 | 33 | 50 | 53.2% |
| `:meta_analysis` | 0 | 0 | 0 | 0.0% |
| `:proxy_taxon` | 0 | 16 | 16 | 17.0% |
| `:expert_elicitation` | 0 | 0 | 0 | 0.0% |
| `:knowledge_gap` | 9 | 19 | 28 | 29.8% |
| **Total (attributed)** | 26/26 | 68/68 | 94/94 | 100.0% (`complete = true`) |

``` julia
png_figure(provenance_breakdown_plot(g_sh; title = "SHIELD Amphibian Holobiont KG: Per-Entry Provenance"))
```

<div id="fig-shield-provenance">

<img
src="07_shield_amphibian_holobiont_kg_files/figure-commonmark/fig-shield-provenance-output-1.png"
width="1716" height="836" />

Figure 1: Per-entry `ModelProvenance` evidence-grade breakdown for
`shield_amphibian_holobiont_kg()` across all 26 entities and 68 directed
edges (94 entries total). Curated AmphiBIO, Woodhams DB, MIBiG 4.0, and
AmphibianDisease.org biology entries are `:empirical` (50/94), *in
vitro* inhibition extrapolations are `:proxy_taxon` (16/94), and
hypothetical engineered SHIELD strains plus illustrative site metrics
carry `:knowledge_gap` (28/94).

</div>

Inspecting concrete entries via `entity_provenance` and
`edge_provenance` illustrates the three active tiers side by side:

``` julia
spot_sh = [
    ("Entity `:salamandra_salamandra`", entity_provenance(g_sh, :salamandra_salamandra)),
    ("Entity `:violacein`", entity_provenance(g_sh, :violacein)),
    ("Edge `janthinobacterium_lividum --inhibits_pathogen--> bd_gpl`", edge_provenance(g_sh, :janthinobacterium_lividum, :inhibits_pathogen, :bd_gpl)),
    ("Entity `:shield_jliv_amp1`", entity_provenance(g_sh, :shield_jliv_amp1)),
    ("Entity `:engineered_antichyt_amp`", entity_provenance(g_sh, :engineered_antichyt_amp)),
    ("Entity `:eifel_streams`", entity_provenance(g_sh, :eifel_streams)),
]

md_table(
    ["Graph Entry", "Grade", "Gap Class", "Citation Key", "Source Summary"],
    [[lbl, p.grade, p.gap_class, p.citation_key, p.source] for (lbl, p) in spot_sh],
)
```

| Graph Entry | Grade | Gap Class | Citation Key | Source Summary |
|:---|---:|---:|---:|---:|
| Entity `:salamandra_salamandra` | `:empirical` | — | OliveiraEtAl2017 | AmphiBIO (Oliveira et al. 2017, Scientific Data) |
| Entity `:violacein` | `:empirical` | — | ZdoucEtAl2025 | MIBiG 4.0 (Zdouc et al. 2025, Nucleic Acids Research) |
| Edge `janthinobacterium_lividum --inhibits_pathogen--> bd_gpl` | `:proxy_taxon` | — | WoodhamsEtAl2015 | Woodhams et al. (2015) Ecology in-vitro antifungal challenge assays |
| Entity `:shield_jliv_amp1` | `:knowledge_gap` | `:structural` | IllustrativeSHIELDEngineered | Hypothetical engineered SHIELD probiotic lineage / synthetic AMP (not yet field-trialled) |
| Entity `:engineered_antichyt_amp` | `:knowledge_gap` | `:structural` | IllustrativeSHIELDEngineered | Hypothetical engineered SHIELD probiotic lineage / synthetic AMP (not yet field-trialled) |
| Entity `:eifel_streams` | `:knowledge_gap` | `:observational_proxy` | IllustrativeChytridSurveillance | Illustrative surveillance site metrics patterned on AmphibianDisease.org |

## 2. Lossless Biolink KGX / KG-Microbe Provenance Round-Trip

Biolink **KGX** is the open interchange format powering **KG-Hub** and
**KG-Microbe** (Caufield et al. 2023). Pure-Julia `export_kgx` and
`import_kgx` support two complementary provenance workflows with zero
`CSV.jl` or `DataFrames.jl` dependencies:

1.  **Lossless full-graph round-trip:** exporting
    `shield_amphibian_holobiont_kg()` emits `ecorecipes_evidence_grade`,
    `ecorecipes_uncertainty_axis`, `ecorecipes_gap_class`,
    `ecorecipes_citation_key`, `ecorecipes_doi`, `ecorecipes_source`,
    and `ecorecipes_note` columns alongside standard Biolink fields so
    re-importing recovers 100% identical per-entry `provenance_audit`
    counts.
2.  **External Biolink `knowledge_level` ingestion:** importing external
    KG-Microbe TSVs without `ecorecipes_*` columns automatically maps
    Biolink `knowledge_level` values (`knowledge_assertion` -\>
    `:empirical`, `prediction` -\> `:proxy_taxon`, `not_provided` -\>
    `:knowledge_gap`) and preserves them across subsequent exports.

``` julia
# 2A. Full SHIELD KG lossless KGX round-trip
kgx_sh = export_kgx(g_sh; source_name = "SHIELD_KG")
g_sh_rt = import_kgx(IOBuffer(kgx_sh.nodes), IOBuffer(kgx_sh.edges); name = :shield_kgx_rt)
aud_orig = assert_complete_provenance(g_sh)
aud_rt = assert_complete_provenance(g_sh_rt)

println("SHIELD KGX round-trip entity grades match exactly: ", aud_orig.entity_grade_counts == aud_rt.entity_grade_counts)
println("SHIELD KGX round-trip edge grades match exactly:   ", aud_orig.edge_grade_counts == aud_rt.edge_grade_counts)

# 2B. External KG-Microbe TSV with Biolink knowledge_level mapping
kgm_nodes = """
id\tcategory\tname\tdescription\tprovided_by\txref\topt_temp_c
NCBITaxon:29523\tbiolink:OrganismTaxon|biolink:NamedThing\tJanthinobacterium lividum\tAntifungal amphibian skin commensal\tKG-Microbe\tWoodhamsDB:JL01\t15.0
NCBITaxon:109871\tbiolink:OrganismTaxon\tBatrachochytrium dendrobatidis\tGlobal panzootic chytrid fungus\tKG-Microbe\tAmphibianDisease:BdGPL\t19.0
CHEBI:16716\tbiolink:ChemicalEntity|biolink:SmallMolecule\tViolacein\tBisindole antifungal secondary metabolite\tMIBiG:4.0\tMIBiG:BGC0000830\t
SHIELD:AMP01\tbiolink:Polypeptide\tCandidate Synthetic AMP\tUnverified peptide sequence\t\t\t
"""

kgm_edges = """
subject\tpredicate\tobject\trelation\tprimary_knowledge_source\tpublications\tknowledge_level\tassay_inhibition
NCBITaxon:29523\tbiolink:produces\tCHEBI:16716\tRO:0003000\tinfores:mibig\tDOI:10.1093/nar/gkae1115\tknowledge_assertion\t1.0
NCBITaxon:29523\tbiolink:inhibits\tNCBITaxon:109871\tRO:0002449\tinfores:woodhams_db\tDOI:10.1890/14-1837.1\tprediction\t0.92
SHIELD:AMP01\tbiolink:inhibits\tNCBITaxon:109871\tRO:0002449\t\t\tnot_provided\t0.96
"""

g_kgm = import_kgx(IOBuffer(kgm_nodes), IOBuffer(kgm_edges); name = :kg_microbe_external)
kgm_rt_tsv = export_kgx(g_kgm; source_name = "KG_Microbe_RT")
g_kgm_rt = import_kgx(IOBuffer(kgm_rt_tsv.nodes), IOBuffer(kgm_rt_tsv.edges); name = :kg_microbe_rt)

md_table(
    ["KGX Workflow", "Nodes (orig / RT)", "Edges (orig / RT)", "Edge Grades Preserved", "100% Complete"],
    [
        [
            "Full `shield_amphibian_holobiont_kg()`",
            "$(aud_orig.total_entities) / $(aud_rt.total_entities)",
            "$(aud_orig.total_edges) / $(aud_rt.total_edges)",
            aud_orig.edge_grade_counts == aud_rt.edge_grade_counts,
            aud_rt.complete,
        ],
        [
            "External KG-Microbe (`knowledge_level`)",
            "$(length(entities(g_kgm))) / $(length(entities(g_kgm_rt)))",
            "$(length(relations(g_kgm))) / $(length(relations(g_kgm_rt)))",
            provenance_audit(g_kgm).edge_grade_counts == provenance_audit(g_kgm_rt).edge_grade_counts,
            provenance_audit(g_kgm_rt).complete,
        ],
    ],
)
```

    SHIELD KGX round-trip entity grades match exactly: true
    SHIELD KGX round-trip edge grades match exactly:   true

| KGX Workflow | Nodes (orig / RT) | Edges (orig / RT) | Edge Grades Preserved | 100% Complete |
|:---|---:|---:|---:|---:|
| Full `shield_amphibian_holobiont_kg()` | 26 / 26 | 68 / 68 | yes | yes |
| External KG-Microbe (`knowledge_level`) | 4 / 4 | 3 / 3 | yes | yes |

Inspecting the three imported external KG-Microbe edges confirms that
Biolink `knowledge_level` values (`knowledge_assertion`, `prediction`,
`not_provided`) map automatically onto `:empirical`, `:proxy_taxon`, and
`:knowledge_gap` — and that the unattributed `SHIELD:AMP01` node without
`provided_by` is flagged `:knowledge_gap`:

``` julia
md_table(
    ["Imported KG-Microbe Edge", "Biolink `knowledge_level`", "Mapped Grade", "Gap Class"],
    [
        [
            "$(e.subject) --$(e.relation)--> $(e.object)",
            get(e.properties, :knowledge_level, "—"),
            e.provenance.grade,
            e.provenance.gap_class,
        ] for e in relations(g_kgm_rt)
    ],
)
```

| Imported KG-Microbe Edge | Biolink `knowledge_level` | Mapped Grade | Gap Class |
|:---|---:|---:|---:|
| ncbitaxon*29523 –produces–\> chebi*16716 | knowledge_assertion | `:empirical` | — |
| ncbitaxon*29523 –inhibits–\> ncbitaxon*109871 | prediction | `:proxy_taxon` | — |
| shield*amp01 –inhibits–\> ncbitaxon*109871 | not_provided | `:knowledge_gap` | `:observational_proxy` |

## 3. SHACL Contract Validation & Biosafety-First Datalog Triage

The strict `ValidationSchema` for `shield_amphibian_holobiont_kg()`
requires every `:BacterialIsolate` to link to at least one
`:AntifungalMetabolite` and one inhibited `:ChytridPathogen`, enforces
temperature/score bounds, and mandates per-entry provenance
(`require_provenance = true`):

``` julia
println("Baseline SHIELD KG conforms (schema + provenance): ", validate_graph(g_sh, vs_sh).conforms)

g_bad = copy(g_sh)
add_entity!(
    g_bad,
    :unverified_pond_strain,
    :BacterialIsolate;
    label = "Unverified Pond Strain",
    properties = (
        latin_name = "Pseudomonas sp.",
        strain_origin = :wild_isolate,
        bd_inhibition_score = 0.80,
        bsal_inhibition_score = 0.50,
        min_temp_c = 5.0,
        max_temp_c = 25.0,
        biosafety_status = :cleared,
    ),
)
rep_bad = validate_graph(g_bad, vs_sh)
println("With unattributed, unlinked isolate — conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Baseline SHIELD KG conforms (schema + provenance): true
    With unattributed, unlinked isolate — conforms: false (3 violations):
      - [produces_metabolite] Entity :unverified_pond_strain has 0 :produces_metabolite link(s), fewer than min_count = 1
      - [inhibits_pathogen] Entity :unverified_pond_strain has 0 :inhibits_pathogen link(s), fewer than min_count = 1
      - [provenance] Entity :unverified_pond_strain is missing required EntryProvenance

Next we run `shield_probiotic_triage_rules()` alongside a binary
materialisable relation `site_compatible_probiotic(Iso, Site)` so we can
inspect both derivation proof trees (`explain_derivation`) and
weakest-premise provenance propagation (`materialize_datalog!`):

``` julia
extra_sh_rules = """
site_compatible_probiotic(Iso, Site) :-
    recommended_probiotic(Iso, _, _, Site).

hazard_inhibits_pathogen(Iso, Path) :-
    biosafety_rejected(Iso, Path).
"""

dl_sh = reason_datalog(g_sh, shield_probiotic_triage_rules() * "\n" * extra_sh_rules; track_provenance = true)
rej = sort(collect(Datalog.facts(dl_sh, :biosafety_rejected)); by = string)
bsal_em = sort(collect(Datalog.facts(dl_sh, :bsal_emergency_site)); by = string)
recs_eifel = sort(
    [t[1] for t in Datalog.facts(dl_sh, :recommended_probiotic) if t[2] === :salamandra_salamandra && t[3] === :bsal && t[4] === :eifel_streams],
)
recs_cairn = sort(
    [t[1] for t in Datalog.facts(dl_sh, :recommended_probiotic) if t[2] === :rana_temporaria && t[3] === :bd_gpl && t[4] === :cairngorms_lochs],
)

println("Biosafety-rejected isolates (opportunistic hazard): ", unique([t[1] for t in rej]))
println("Bsal emergency host-site alerts: ", bsal_em)
println("Cleared, thermally compatible Bsal candidates for Fire Salamander at Eifel: ", recs_eifel)
println("Cleared, thermally compatible Bd candidates for Common Frog at Cairngorms (9.2 C): ", recs_cairn)

println("\nProof tree for biosafety rejection of Serratia marcescens against Bsal:")
println(explain_derivation(dl_sh, :biosafety_rejected, :serratia_marcescens, :bsal))

println("Proof tree for J. lividum candidate recommendation for Fire Salamander at Eifel:")
println(explain_derivation(dl_sh, :recommended_probiotic, :janthinobacterium_lividum, :salamandra_salamandra, :bsal, :eifel_streams))

g_mat = copy(g_sh)
n_sc = materialize_datalog!(g_mat, dl_sh, :site_compatible_probiotic)
n_hz = materialize_datalog!(g_mat, dl_sh, :hazard_inhibits_pathogen)
p_jliv = edge_provenance(g_mat, :janthinobacterium_lividum, :site_compatible_probiotic, :eifel_streams)
p_shld = edge_provenance(g_mat, :shield_jliv_amp1, :site_compatible_probiotic, :eifel_streams)
p_serr = edge_provenance(g_mat, :serratia_marcescens, :hazard_inhibits_pathogen, :bsal)

println("\nMaterialised edges: ", n_sc, " site_compatible_probiotic, ", n_hz, " hazard_inhibits_pathogen (complete = ", provenance_audit(g_mat).complete, ").")
println("  janthinobacterium_lividum --site_compatible_probiotic--> eifel_streams: ", p_jliv.grade, " (gap_class = ", p_jliv.gap_class, ")")
println("  shield_jliv_amp1 --site_compatible_probiotic--> eifel_streams:          ", p_shld.grade, " (gap_class = ", p_shld.gap_class, ")")
println("  serratia_marcescens --hazard_inhibits_pathogen--> bsal:                 ", p_serr.grade)
```

    Biosafety-rejected isolates (opportunistic hazard): [:serratia_marcescens]
    Bsal emergency host-site alerts: Tuple{Vararg{Union{Bool, Float64, Int64, String, Symbol}}}[(:eifel_streams, :salamandra_salamandra), (:eifel_streams, :triturus_cristatus), (:limburg_forest, :lissotriton_vulgaris), (:limburg_forest, :salamandra_salamandra)]
    Cleared, thermally compatible Bsal candidates for Fire Salamander at Eifel: [:janthinobacterium_lividum, :pseudomonas_fluorescens, :shield_jliv_amp1]
    Cleared, thermally compatible Bd candidates for Common Frog at Cairngorms (9.2 C): [:chryseobacterium_indoltheticum, :janthinobacterium_lividum, :pedobacter_cryoconitis, :pseudomonas_fluorescens, :shield_jliv_amp1]

    Proof tree for biosafety rejection of Serratia marcescens against Bsal:
    biosafety_rejected(serratia_marcescens, bsal) [rule 2]
      inhibits_pathogen(serratia_marcescens, bsal) [EDB]
      biosafety_status(serratia_marcescens, opportunistic_hazard) [EDB]
    Proof tree for J. lividum candidate recommendation for Fire Salamander at Eifel:
    recommended_probiotic(janthinobacterium_lividum, salamandra_salamandra, bsal, eifel_streams) [rule 4]
      host_at_risk(salamandra_salamandra, bsal, eifel_streams) [rule 1]
        susceptible_to(salamandra_salamandra, bsal) [EDB]
        occurs_at_site(salamandra_salamandra, eifel_streams) [EDB]
        pathogen_detected_at(bsal, eifel_streams) [EDB]
      inhibits_pathogen(janthinobacterium_lividum, bsal) [EDB]
      produces_metabolite(janthinobacterium_lividum, violacein) [EDB]
      metabolite_inhibits(violacein, bsal) [EDB]
      biosafety_status(janthinobacterium_lividum, cleared) [EDB]
      thermally_compatible(janthinobacterium_lividum, eifel_streams) [rule 3]
        bacterial_isolate(janthinobacterium_lividum) [EDB]
        surveillance_site(eifel_streams) [EDB]
        min_temp_c(janthinobacterium_lividum, 4.0) [EDB]
        max_temp_c(janthinobacterium_lividum, 24.0) [EDB]
        mean_water_temp_c(eifel_streams, 11.4) [EDB]

    Materialised edges: 28 site_compatible_probiotic, 2 hazard_inhibits_pathogen (complete = true).
      janthinobacterium_lividum --site_compatible_probiotic--> eifel_streams: knowledge_gap (gap_class = observational_proxy)
      shield_jliv_amp1 --site_compatible_probiotic--> eifel_streams:          knowledge_gap (gap_class = structural)
      serratia_marcescens --hazard_inhibits_pathogen--> bsal:                 proxy_taxon

Notice how weakest-premise provenance prevents false certainty: even for
the wild isolate *Janthinobacterium lividum*, the derived site-level
match at `:eifel_streams` conservatively inherits `:knowledge_gap`
because `:eifel_streams` carries illustrative site-surveillance metrics
(`:observational_proxy`), whereas the isolate-level biosafety rejection
of *Serratia marcescens* depends only on Woodhams DB records
(`:proxy_taxon` inhibition + `:empirical` isolate hazard status).

``` julia
iso_ents = entities(g_sh; kind = :BacterialIsolate)
status_styles = [
    (:cleared, "Cleared", "#009E73", :circle),
    (:contained_trial, "Contained trial", "#E69F00", :diamond),
    (:opportunistic_hazard, "Rejected hazard", "#D55E00", :xcross),
]

p1 = Plots.plot(;
    xlims = (0.70, 1.05),
    ylims = (0.36, 1.18),
    yticks = 0.4:0.2:1.0,
    xlabel = "In-vitro Bd-GPL inhibition score",
    ylabel = "In-vitro Bsal inhibition score",
    title = "Isolate Inhibition vs. Biosafety Status",
    legend = :top,
    legend_columns = 2,
)
for (st, lbl, col, mk) in status_styles
    sub = [e for e in iso_ents if e.properties[:biosafety_status] === st]
    xs = [Float64(e.properties[:bd_inhibition_score]) for e in sub]
    ys = [Float64(e.properties[:bsal_inhibition_score]) for e in sub]
    Plots.scatter!(
        p1,
        xs,
        ys;
        color = col,
        marker = mk,
        markersize = 7,
        markerstrokewidth = 2,
        label = lbl,
    )
end
label_offsets = Dict(
    :shield_jliv_amp1 => ("Shield_Jliv_AMP1*", 0.065, 0.055, :right),
    :shield_pflu_bsal2 => ("Shield_Pflu_Bsal2*", -0.012, 0.012, :right),
    :serratia_marcescens => ("S. marcescens\n(REJECTED)", -0.014, -0.018, :right),
    :janthinobacterium_lividum => ("J. lividum", -0.012, -0.025, :right),
    :pseudomonas_fluorescens => ("P. fluorescens", -0.010, 0.032, :right),
    :pedobacter_cryoconitis => ("P. cryoconitis", 0.000, -0.048, :center),
    :chryseobacterium_indoltheticum => ("C. indoltheticum", 0.012, 0.008, :left),
)
for e in iso_ents
    txt, dx, dy, al = label_offsets[e.id]
    col = e.properties[:biosafety_status] === :opportunistic_hazard ? "#D55E00" : "#1A202C"
    Plots.annotate!(
        p1,
        Float64(e.properties[:bd_inhibition_score]) + dx,
        Float64(e.properties[:bsal_inhibition_score]) + dy,
        Plots.text(txt, 8, al, col),
    )
end

iso_sorted = sort(iso_ents; by = e -> (Float64(e.properties[:min_temp_c]), Float64(e.properties[:max_temp_c])), rev = true)
yi = collect(1:length(iso_sorted))
iso_short = Dict(
    :janthinobacterium_lividum => "J. lividum",
    :pseudomonas_fluorescens => "P. fluorescens",
    :serratia_marcescens => "S. marcescens",
    :chryseobacterium_indoltheticum => "C. indoltheticum",
    :pedobacter_cryoconitis => "P. cryoconitis",
    :shield_jliv_amp1 => "Shield_Jliv_AMP1*",
    :shield_pflu_bsal2 => "Shield_Pflu_Bsal2*",
)
st_col = Dict(:cleared => "#009E73", :contained_trial => "#E69F00", :opportunistic_hazard => "#D55E00")

p2 = Plots.plot(;
    yticks = (yi, [iso_short[e.id] for e in iso_sorted]),
    ylims = (0.3, length(yi) + 1.55),
    xlims = (0.0, 38.0),
    xlabel = "Water temperature (°C)",
    title = "Isolate Thermal Windows",
    legend = :top,
    legend_columns = 2,
)
Plots.vline!(p2, [12.5]; linestyle = :dash, color = "#0072B2", linewidth = 2, label = "Bsal (12.5 °C)")
Plots.vline!(p2, [19.0]; linestyle = :dot, color = "#CC79A7", linewidth = 2, label = "Bd (19.0 °C)")
for (idx, e) in enumerate(iso_sorted)
    t1 = Float64(e.properties[:min_temp_c])
    t2 = Float64(e.properties[:max_temp_c])
    col = st_col[e.properties[:biosafety_status]]
    Plots.plot!(p2, [t1, t2], [idx, idx]; color = col, linewidth = 6, label = false)
    Plots.scatter!(p2, [t1, t2], [idx, idx]; color = col, markersize = 4, markerstrokewidth = 0, label = false)
end

fig_sh1 = Plots.plot(
    p1,
    p2;
    layout = (1, 2),
    size = (1000, 450),
    left_margin = 10Plots.mm,
    right_margin = 7Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig_sh1)
```

<div id="fig-shield-efficacy-biosafety">

<img
src="07_shield_amphibian_holobiont_kg_files/figure-commonmark/fig-shield-efficacy-biosafety-output-1.png"
width="2200" height="990" />

Figure 2: Left: Woodhams DB wild isolates and hypothetical engineered
SHIELD strains plotted by *in vitro* *Bd*-GPL vs. *Bsal* inhibition
score and biosafety status; *Serratia marcescens* is excluded by Datalog
despite high raw inhibition, while *Shield_Pflu_Bsal2* remains
restricted to `:contained_trial`. Right: thermal operating windows
(`[min_temp_c, max_temp_c]`) of all seven bacterial isolates relative to
illustrative cool *Bsal* sites (Eifel 11.4 °C, Cairngorms 9.2 °C) and
pathogen optima (*Bsal* 12.5 °C, *Bd*-GPL 19.0 °C).

</div>

## 4. Exact ProbLog Bioaugmentation Cascades, Durability Sweep & Conditional VOI

We evaluate `shield_holobiont_problog()` across all four
`do`-intervention portfolios — `:no_action`, `:probiotic`,
`:thermal_refugia`, and `:combined` — and sweep the uncalibrated
cool-wet season microbiome colonisation probability
`p_col_cool ∈ [0.10, 0.90]` (addressing
`gap_bsal_field_probiotic_durability` in the `EvidenceLedger`).

All probabilities, action costs (`0`, `24`, `26`, `38` illustrative
budget units), utility weights (`100` for `population_persistence`),
EVPI, EVSI, and the 70% persistence `ChanceGuardrail` below are strictly
**conditional on this propositional model and illustrative
parameterisation** — not a conservation efficacy proof.

``` julia
sh_prog = shield_holobiont_problog()
sh_actions = [
    :no_action => ["probiotic_bioaugmentation" => false, "thermal_refugia" => false],
    :probiotic => ["probiotic_bioaugmentation" => true, "thermal_refugia" => false],
    :thermal_refugia => ["probiotic_bioaugmentation" => false, "thermal_refugia" => true],
    :combined => ["probiotic_bioaugmentation" => true, "thermal_refugia" => true],
]
sh_cmp = compare_policy_scenarios(sh_prog, sh_actions; exact = true)

md_table(
    ["SHIELD Policy Regime", "P(Colonisation)", "P(Bd/Bsal Outbreak)", "P(Population Persistence)"],
    [
        [
            act,
            sh_cmp[act, "microbiome_colonisation"],
            sh_cmp[act, "bd_bsal_outbreak"],
            sh_cmp[act, "population_persistence"],
        ] for (act, _) in sh_actions
    ];
    digits = 4,
)
```

| SHIELD Policy Regime | P(Colonisation) | P(Bd/Bsal Outbreak) | P(Population Persistence) |
|:---|---:|---:|---:|
| `:no_action` | 0/1 (0.0) | 1/2 (0.5) | 1/2 (0.5) |
| `:probiotic` | 7/10 (0.7) | 37/125 (0.296) | 88/125 (0.704) |
| `:thermal_refugia` | 0/1 (0.0) | 13/50 (0.26) | 37/50 (0.74) |
| `:combined` | 7/10 (0.7) | 7/50 (0.14) | 43/50 (0.86) |

``` julia
dp_sh = kg_decision_problem(
    sh_prog,
    sh_actions,
    ["population_persistence" => 100];
    exact = true,
    states = ["cool_wet_season"],
    action_costs = [:no_action => 0, :probiotic => 24, :thermal_refugia => 26, :combined => 38],
    baseline = :no_action,
)
res_sh_meu = decide(dp_sh, MaxExpectedUtility())
v_sh_evpi = evpi(dp_sh)
exp_sh = Experiment(
    Rational{BigInt}[4 // 5 1 // 5; 1 // 5 4 // 5];
    signals = [:forecast_cool_wet, :forecast_warm_dry],
    states = dp_sh.payoff.states,
)
v_sh_evsi = evsi(dp_sh, exp_sh)

dp_sh_prob = kg_decision_problem(
    sh_prog,
    sh_actions,
    ["population_persistence" => 1];
    exact = true,
    states = ["cool_wet_season"],
)
gr_sh = ChanceGuardrail(:persistence_floor, dp_sh_prob.payoff, 7 // 10, 1 // 1)
aud_sh = guardrail_audit(dp_sh, [gr_sh])

md_table(
    ["Conditional Decision Quantity (Illustrative Priors)", "Exact Value"],
    [
        ["Unconstrained MEU policy (model-conditional)", first_choice(res_sh_meu)],
        ["Exact EVPI (resolve cool/wet vs. warm/dry season)", v_sh_evpi],
        ["Exact EVSI (80%-accurate seasonal forecast)", v_sh_evsi],
        ["Guardrail-compliant policy (`P(persist) >= 0.70`)", aud_sh.pure_action],
        ["Guardrail shadow cost (illustrative units)", aud_sh.shadow_cost_pure],
    ],
)
```

| Conditional Decision Quantity (Illustrative Priors) |  Exact Value |
|:----------------------------------------------------|-------------:|
| Unconstrained MEU policy (model-conditional)        | `:no_action` |
| Exact EVPI (resolve cool/wet vs. warm/dry season)   |   11/5 (2.2) |
| Exact EVSI (80%-accurate seasonal forecast)         | 23/25 (0.92) |
| Guardrail-compliant policy (`P(persist) >= 0.70`)   |  `:combined` |
| Guardrail shadow cost (illustrative units)          |    2/1 (2.0) |

Now run the exact rational sensitivity sweep over cool-wet probiotic
colonisation probability `p_col_cool ∈ [0.10, 0.90]` (keeping warm-dry
colonisation capped at `min(9/10, p_col_cool + 1/5)`):

``` julia
function shield_durability_sweep_problog(r_cool::Rational{BigInt})
    r_warm = min(Rational{BigInt}(9 // 10), r_cool + Rational{BigInt}(1 // 5))
    return ProbLog.parse_problog(
        """
        1/2::cool_wet_season.
        4/5::chytrid_present.
        1/5::probiotic_bioaugmentation.
        1/5::thermal_refugia.

        $(numerator(r_warm))/$(denominator(r_warm))::microbiome_colonisation :- probiotic_bioaugmentation, \\+cool_wet_season.
        $(numerator(r_cool))/$(denominator(r_cool))::microbiome_colonisation :- probiotic_bioaugmentation, cool_wet_season.

        4/5::bd_bsal_outbreak :- chytrid_present, cool_wet_season, \\+microbiome_colonisation, \\+thermal_refugia.
        7/20::bd_bsal_outbreak :- chytrid_present, cool_wet_season, microbiome_colonisation, \\+thermal_refugia.
        9/20::bd_bsal_outbreak :- chytrid_present, cool_wet_season, \\+microbiome_colonisation, thermal_refugia.
        3/20::bd_bsal_outbreak :- chytrid_present, cool_wet_season, microbiome_colonisation, thermal_refugia.

        9/20::bd_bsal_outbreak :- chytrid_present, \\+cool_wet_season, \\+microbiome_colonisation, \\+thermal_refugia.
        3/20::bd_bsal_outbreak :- chytrid_present, \\+cool_wet_season, microbiome_colonisation, \\+thermal_refugia.
        1/5::bd_bsal_outbreak :- chytrid_present, \\+cool_wet_season, \\+microbiome_colonisation, thermal_refugia.
        1/20::bd_bsal_outbreak :- chytrid_present, \\+cool_wet_season, microbiome_colonisation, thermal_refugia.

        population_persistence :- \\+bd_bsal_outbreak.

        query(population_persistence).
        """,
    )
end

col_grid = Rational{BigInt}[1 // 10, 1 // 5, 3 // 10, 2 // 5, 1 // 2, 3 // 5, 7 // 10, 4 // 5, 9 // 10]
pers_prob = Float64[]
pers_comb = Float64[]
pers_ref = Float64[]

for r in col_grid
    sw = compare_policy_scenarios(shield_durability_sweep_problog(r), sh_actions; exact = true)
    push!(pers_prob, Float64(sw[:probiotic, "population_persistence"]))
    push!(pers_comb, Float64(sw[:combined, "population_persistence"]))
    push!(pers_ref, Float64(sw[:thermal_refugia, "population_persistence"]))
end
```

``` julia
act_names = ["No\nAction", "Probiotic\nOnly", "Thermal\nRefugia", "Combined\nSHIELD"]
act_syms = [:no_action, :probiotic, :thermal_refugia, :combined]
p_pers = [Float64(sh_cmp[a, "population_persistence"]) for a in act_syms]
p_out = [Float64(sh_cmp[a, "bd_bsal_outbreak"]) for a in act_syms]
xa = collect(1:4)

q1 = Plots.bar(
    xa .- 0.18,
    p_pers;
    bar_width = 0.34,
    color = "#009E73",
    label = "Persistence",
    xticks = (xa, act_names),
    xlims = (0.4, 4.6),
    yticks = 0.0:0.25:1.0,
    ylims = (0.0, 1.20),
    ylabel = "Exact ProbLog probability",
    title = "Baseline SHIELD Regimes (Illustrative Priors)",
    legend = :top,
    legend_columns = 2,
)
Plots.bar!(q1, xa .+ 0.18, p_out; bar_width = 0.34, color = "#D55E00", alpha = 0.88, label = "Bd/Bsal Outbreak")
Plots.hline!(q1, [0.70]; linestyle = :dash, color = "#1A202C", linewidth = 1, label = false)
Plots.annotate!(q1, 0.50, 0.74, Plots.text("70% floor", 8, :left, "#1A202C"))

x_col = Float64.(col_grid)
q2 = Plots.plot(
    x_col,
    pers_comb;
    color = "#0072B2",
    marker = :circle,
    markersize = 4,
    linewidth = 2,
    label = "Combined",
    xlabel = "Cool-wet probiotic colonisation probability",
    ylabel = "P(population persistence)",
    title = "Sensitivity to Colonisation Durability",
    xlims = (0.08, 0.92),
    yticks = 0.5:0.1:1.0,
    ylims = (0.48, 1.14),
    legend = :top,
    legend_columns = 2,
)
Plots.plot!(q2, x_col, pers_prob; color = "#E69F00", marker = :diamond, markersize = 4, linewidth = 2, label = "Probiotic only")
Plots.plot!(q2, x_col, pers_ref; color = "#009E73", linestyle = :dash, linewidth = 2, label = "Refugia only")
Plots.vline!(q2, [0.60]; linestyle = :dashdot, color = "#64748B", linewidth = 1, label = false)
Plots.annotate!(q2, 0.62, 0.54, Plots.text("Baseline (0.60)", 8, :left, "#475569"))

fig_sh2 = Plots.plot(
    q1,
    q2;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 8Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig_sh2)
```

<div id="fig-shield-problog-sensitivity">

<img
src="07_shield_amphibian_holobiont_kg_files/figure-commonmark/fig-shield-problog-sensitivity-output-1.png"
width="2156" height="990" />

Figure 3: Left: exact ProbLog population persistence and *Bd*/*Bsal*
outbreak probabilities across four SHIELD policy regimes under baseline
illustrative priors, showing why only `:combined` exceeds the 70%
worst-season persistence guardrail. Right: sensitivity of
`P(population_persistence)` to cool-wet probiotic colonisation
probability (`p_col_cool ∈ [0.10, 0.90]`), showing that combining
thermal refugia buffers persistence even if cold-pond probiotic
durability falls well below the 0.60 baseline.

</div>

## 5. Per-Entry W3C PROV-O Export

Every host, isolate, metabolite, surveillance placeholder, and
`EvidenceLedger` citation exports directly to W3C PROV-O Turtle:

``` julia
prov_sh = export_prov_o(g_sh)
println("SHIELD Holobiont PROV-O: ", length(split(prov_sh, '\n')), " lines (", length(prov_sh), " bytes)\n")

prov_lines = split(prov_sh, '\n')
for anchor in ["ekg:janthinobacterium_lividum a prov:Entity", "ekg:shield_jliv_amp1 a prov:Entity"]
    idx = findfirst(l -> startswith(l, anchor), prov_lines)
    if idx !== nothing
        println("Per-entry PROV-O excerpt (", anchor, "):")
        for line in prov_lines[idx:min(idx + 12, length(prov_lines))]
            println("  ", line)
        end
    end
end
```

    SHIELD Holobiont PROV-O: 1942 lines (95439 bytes)

    Per-entry PROV-O excerpt (ekg:janthinobacterium_lividum a prov:Entity):
      ekg:janthinobacterium_lividum a prov:Entity ;
          rdfs:label "Janthinobacterium lividum" ;
          prov:wasDerivedFrom ekg:prov_entity_janthinobacterium_lividum ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:citationKey "WoodhamsEtAl2015" ;
          eco:doi "10.1890/14-1837.1" ;
          eco:source "Woodhams et al. (2015) Ecology Antifungal Isolates DB" ;
          eco:note "Assayed wild amphibian skin bacterial isolate, source host, and curated metabolite production" .
      
      ekg:prov_entity_janthinobacterium_lividum a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
    Per-entry PROV-O excerpt (ekg:shield_jliv_amp1 a prov:Entity):
      ekg:shield_jliv_amp1 a prov:Entity ;
          rdfs:label "Shield_Jliv_AMP1" ;
          prov:wasDerivedFrom ekg:prov_entity_shield_jliv_amp1 ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:gapClass "structural" ;
          eco:citationKey "IllustrativeSHIELDEngineered" ;
          eco:source "Hypothetical engineered SHIELD probiotic lineage / synthetic AMP (not yet field-trialled)" ;
          eco:note "Illustrative synthetic placeholder pending mesocosm persistence, biosafety, and wild-pond efficacy validation" .
      
      ekg:prov_entity_shield_jliv_amp1 a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "epistemic" ;

## 6. Limitations of This Model Class & Open-Set Multi-Model Triangulation

While `shield_amphibian_holobiont_kg()` integrates AmphiBIO, Woodhams
DB, MIBiG 4.0, AmphibianDisease.org, Biolink KGX interchange, and
biosafety-first Datalog screening, a static typed graph and
propositional ProbLog model omit core epidemiological, microbial, and
governance processes required before any real-world amphibian
intervention:

- **Within-host zoospore load dynamics:** chytridiomycosis mortality is
  governed by exponential *Bd*/*Bsal* sporangial replication, epidermal
  sloughing, electrolyte disruption, and lethal load thresholds — not a
  binary `bd_bsal_outbreak` event.
- **Temperature-dependent pathogen growth vs. host immunity:** both
  fungal virulence and amphibian innate immune defences (mucosal
  antimicrobial peptides and adaptive recovery) follow nonlinear thermal
  performance curves across daily and seasonal microclimates.
- **Microbiome colonisation competition and turnover:** resident
  amphibian skin communities resist invasion via priority effects,
  quorum sensing, and frequent skin shedding, driving rapid loss of
  bioaugmented strains if environmental reservoirs are absent.
- **Pond-level transmission and metapopulation persistence:** tolerant
  reservoir hosts (e.g., *Rana temporaria* or adult newts),
  free-swimming zoospores, encysted *Bsal* spores, and multi-pond
  dispersal govern outbreak persistence across landscapes.
- **Horizontal gene transfer kinetics and biosafety governance:**
  environmental release of engineered commensals raises mobile genetic
  element transfer, non-target microbial community disruption, and
  statutory wildlife GMO regulation — all involving contested
  conservation value judgements (Newman and Peres-Neto 2026).

Accordingly, `shield_amphibian_holobiont_kg()` should function strictly
as a **transparent early-stage biosafety screening and open-interchange
layer**, triangulated within an open-set multi-model workflow across
complementary `ecorecipes` packages:

- `Chytridiomycosis.jl` for within-host zoospore-load and
  temperature-dependent *Bd*/*Bsal* disease dynamics;
- `WildlifeEpidemiology.jl` for multi-host pond and landscape
  transmission models;
- `PopulationViability.jl` for stage-structured amphibian population
  persistence under recurring outbreaks and stochastic hydroperiod
  variability;
- `DynamicalResilience.jl` for critical slowing down and collapse
  thresholds in amphibian–pathogen systems;
- `EcologicalSensitivity.jl` for global sensitivity analysis across
  uncalibrated colonisation durability and transmission parameters; and
- `AdaptiveManagement.jl` for staged mesocosm-to-field learning with
  pre-registered biosafety stopping criteria.

<div id="refs" class="references csl-bib-body hanging-indent">

<div id="ref-AbiteboulEtAl1995" class="csl-entry">

Abiteboul, Serge, Richard Hull, and Victor Vianu. 1995. *Foundations of
Databases*. Addison-Wesley.

</div>

<div id="ref-CaufieldEtAl2023" class="csl-entry">

Caufield, J. Harry, Tim Putman, Kevin Schaper, et al. 2023.
“KG-Hub—Building and Exchanging Biological Knowledge Graphs.”
*Bioinformatics* 39 (7): btad418.
<https://doi.org/10.1093/bioinformatics/btad418>.

</div>

<div id="ref-DeRaedtEtAl2007" class="csl-entry">

De Raedt, Luc, Angelika Kimmig, and Hannu Toivonen. 2007. “ProbLog: A
Probabilistic Prolog and Its Application in Link Discovery.”
*Proceedings of the 20th International Joint Conference on Artificial
Intelligence (IJCAI)*, 2468–73.

</div>

<div id="ref-KooEtAl2021" class="csl-entry">

Koo, Michelle S., Vance T. Vredenburg, John B. Deck, Deanna H. Olson,
Kathryn L. Ronnenberg, and David B. Wake. 2021. “Tracking, Synthesizing,
and Sharing Global *Batrachochytrium* Data at
<span class="nocase">AmphibianDisease.org</span>.” *Frontiers in
Veterinary Science* 8: 728232.
<https://doi.org/10.3389/fvets.2021.728232>.

</div>

<div id="ref-NewmanPeresNeto2026" class="csl-entry">

Newman, Erica A., and Pedro R. Peres-Neto. 2026. “Essentially Contested
Concepts in Ecology.” *Ecological Monographs*, ahead of print.
<https://doi.org/10.1002/ecm.70098>.

</div>

<div id="ref-OliveiraEtAl2017" class="csl-entry">

Oliveira, Brunno Freire, Vinícius Avelar São-Pedro, Georgina
Santos-Barrera, Caterina Penone, and Gabriel C. Costa. 2017. “AmphiBIO,
a Global Database for Amphibian Ecological Traits.” *Scientific Data* 4:
170123. <https://doi.org/10.1038/sdata.2017.123>.

</div>

<div id="ref-WoodhamsEtAl2015" class="csl-entry">

Woodhams, Douglas C., Ross A. Alford, Rachael E. Antwis, et al. 2015.
“Antifungal Isolates Database of Amphibian Skin-Associated Bacteria and
Function Against Emerging Fungal Pathogens.” *Ecology* 96 (2): 595.
<https://doi.org/10.1890/14-1837.1>.

</div>

<div id="ref-ZdoucEtAl2025" class="csl-entry">

Zdouc, Mitja M., Kai Blin, Niek L. L. Louwen, et al. 2025. “MIBiG 4.0:
Advancing Biosynthetic Gene Cluster Curation Through Global Community
Contributions.” *Nucleic Acids Research* 53 (D1).
<https://doi.org/10.1093/nar/gkae1115>.

</div>

</div>
