# FutureMoss Peatland Sphagnum Drought Resilience & Carbon Knowledge Graph
Simon Frost

- [1. Loading the FutureMoss Peatland KG & Per-Entry Provenance
  Audit](#1-loading-the-futuremoss-peatland-kg--per-entry-provenance-audit)
- [2. SHACL Contract Validation, Trait Space & Stratified Datalog
  Screening](#2-shacl-contract-validation-trait-space--stratified-datalog-screening)
- [3. Exact ProbLog Peatland Carbon Cascades, Drought Sweep &
  Conditional
  VOI](#3-exact-problog-peatland-carbon-cascades-drought-sweep--conditional-voi)
- [4. Per-Entry W3C PROV-O Export](#4-per-entry-w3c-prov-o-export)
- [5. Limitations of This Model Class & Open-Set Multi-Model
  Triangulation](#5-limitations-of-this-model-class--open-set-multi-model-triangulation)

> **Scope and Epistemic Status.** This vignette analyses a single static
> knowledge-graph, stratified Datalog, and propositional ProbLog
> screening model built around `futuremoss_peatland_kg()`. It is **not**
> a coupled peatland ecohydrology simulator, a process-based
> biogeochemical flux model, or an IPCC Tier 2/3 greenhouse-gas
> carbon-accounting forecast. Per-entry `ModelProvenance` annotations
> separate published *Sphagnum* ecohydrology traits and **Environment
> Ontology (ENVO)** classes (**41 of 79 entries, 51.9% `:empirical`**
> from **BRYOATT**, **Bengtsson et al. 2016/2018/2020** Dryad datasets
> `10.5061/dryad.0p36h`, `10.5061/dryad.4f8d2`,
> `10.5061/dryad.1ns1rn8rm`, and **ENVO** (Buttigieg et al. 2013)) and
> peatland microbial functional syntheses (**9 of 79 entries, 11.4%
> `:meta_analysis`**) from microtopography-level *Sphagnum*–microbe
> guild generalisations (**10 of 79 entries, 12.7% `:proxy_taxon`**) and
> illustrative UK restoration site profiles, adapted-*Sphagnum*
> translocation scenarios aligned with the public ARIA TA1 *FutureMoss*
> concept, and uncalibrated ProbLog carbon-flux priors (**19 of 79
> entries, 24.0% `:knowledge_gap`**).

British raised and blanket bogs — spanning Scotland’s Flow Country and
Flanders Moss to Thorne & Hatfield Moors and Dartmoor — store
disproportionate terrestrial soil carbon, sustained by the recalcitrant,
acidic litter and capillary water-holding architecture of *Sphagnum*
bog-mosses. Drainage, warming, and severe summer water-table drawdown
expose aerobic peat layers to microbial oxidation and threaten
drought-sensitive hollow species such as *Sphagnum cuspidatum* and *S.
fallax*, motivating the public ARIA TA1 *FutureMoss* concept of coupling
hydrological rewetting with drought-resilient, decay-resistant
*Sphagnum* donor lineages and their methanotrophic/diazotrophic
microbiomes.

This standalone vignette focuses exclusively on
`futuremoss_peatland_kg()` and demonstrates:

1.  **Per-entry scientific provenance auditing** across `:empirical`,
    `:meta_analysis`, `:proxy_taxon`, and `:knowledge_gap` records;
2.  **SHACL-style contract validation (`require_provenance = true`)**
    and multi-hop ENVO microhabitat-to-biome queries;
3.  **Stratified `Datalog.jl` donor-lineage screening,
    methanotroph-coupling queries, and weakest-premise provenance
    materialisation** (`futuremoss_screening_rules`,
    `explain_derivation`, `materialize_datalog!`; (Abiteboul et al.
    1995));
4.  **Exact `Rational{BigInt}` `ProbLog.jl` peatland carbon-sink
    vs. degradation cascades and summer-drought sensitivity sweeps**
    (`futuremoss_drought_problog`; (De Raedt et al. 2007)) wired into
    model-conditional `DecisionAnalysis.jl` `evpi`, `evsi`, and
    `ChanceGuardrail` audits; and
5.  **Per-entry W3C PROV-O export** and an explicit audit of
    hydrological, biogeochemical, and wildfire mechanisms omitted by
    static screening graphs.

## 1. Loading the FutureMoss Peatland KG & Per-Entry Provenance Audit

``` julia
using Datalog: Datalog
using DecisionAnalysis: ChanceGuardrail, Experiment, MaxExpectedUtility, decide, evpi,
    evsi, first_choice, guardrail_audit
using EcologicalKnowledgeGraphs
using ProbLog: ProbLog

g_fm, vs_fm = futuremoss_peatland_kg()
sm = graph_summary(g_fm)
prov_audit = assert_complete_provenance(g_fm)

md_table(
    ["Entity Class", "Count", "Summary"],
    [
        [":SphagnumSpecies", sm.entity_counts[:SphagnumSpecies], "8 UK *Sphagnum* species spanning hummock, lawn, and hollow microtopography"],
        [":PeatlandHabitat", sm.entity_counts[:PeatlandHabitat], "5 ENVO microhabitats and bog biomes (`ENVO:01000253`–`ENVO:00000045`)"],
        [":MicrobialGuild", sm.entity_counts[:MicrobialGuild], "Methanotrophs (`CH4` sink), diazotrophs (`N2` supply), aerobic fungal decomposers"],
        [":PeatlandSite", sm.entity_counts[:PeatlandSite], "5 UK peatland sites (Flow Country, Forsinard, Flanders Moss, Thorne, Dartmoor)"],
    ],
)
```

| Entity Class | Count | Summary |
|:---|---:|---:|
| :SphagnumSpecies | 8 | 8 UK *Sphagnum* species spanning hummock, lawn, and hollow microtopography |
| :PeatlandHabitat | 5 | 5 ENVO microhabitats and bog biomes (`ENVO:01000253`–`ENVO:00000045`) |
| :MicrobialGuild | 3 | Methanotrophs (`CH4` sink), diazotrophs (`N2` supply), aerobic fungal decomposers |
| :PeatlandSite | 5 | 5 UK peatland sites (Flow Country, Forsinard, Flanders Moss, Thorne, Dartmoor) |

Auditing every entity and directed edge confirms 100% attribution
(`complete = true`) and clearly distinguishes empirical *Sphagnum* trait
measurements from guild-level microbial proxies and illustrative site
quadrat placeholders:

``` julia
println(prov_audit)
provenance_audit_table(g_fm)
```

    ProvenanceAudit(:futuremoss_peatland_ta1, entities=21/21, edges=58/58, complete=true)

| Evidence Grade | Entities | Edges | Total Entries | Share (%) |
|:---|---:|---:|---:|---:|
| `:empirical` | 13 | 28 | 41 | 51.9% |
| `:meta_analysis` | 3 | 6 | 9 | 11.4% |
| `:proxy_taxon` | 0 | 10 | 10 | 12.7% |
| `:expert_elicitation` | 0 | 0 | 0 | 0.0% |
| `:knowledge_gap` | 5 | 14 | 19 | 24.0% |
| **Total (attributed)** | 21/21 | 58/58 | 79/79 | 100.0% (`complete = true`) |

``` julia
png_figure(provenance_breakdown_plot(g_fm; title = "FutureMoss Peatland Sphagnum KG: Per-Entry Provenance"))
```

<div id="fig-futuremoss-provenance">

<img
src="09_futuremoss_peatland_sphagnum_kg_files/figure-commonmark/fig-futuremoss-provenance-output-1.png"
width="1716" height="836" />

Figure 1: Per-entry `ModelProvenance` evidence-grade breakdown for
`futuremoss_peatland_kg()` across all 21 entities and 58 directed edges
(79 entries total). BRYOATT/Bengtsson *Sphagnum* traits and ENVO
ontology classes are `:empirical` (41/79), microbial functional guild
definitions are `:meta_analysis` (9/79), species-to-microbe associations
generalised by microtopography are `:proxy_taxon` (10/79), and
illustrative UK peatland site profiles plus presence links carry
`:knowledge_gap` (19/79).

</div>

Inspecting representative entries via `entity_provenance` and
`edge_provenance` displays all four active evidence grades side by side:

``` julia
spot_fm = [
    ("Entity `:sphagnum_fuscum`", entity_provenance(g_fm, :sphagnum_fuscum)),
    ("Entity `:hummock` (`ENVO:01000253`)", entity_provenance(g_fm, :hummock)),
    ("Entity `:methanotrophs`", entity_provenance(g_fm, :methanotrophs)),
    ("Edge `sphagnum_medium --associates_with_microbe--> methanotrophs`", edge_provenance(g_fm, :sphagnum_medium, :associates_with_microbe, :methanotrophs)),
    ("Entity `:thorne_moors`", entity_provenance(g_fm, :thorne_moors)),
    ("Edge `sphagnum_fallax --present_at_site--> thorne_moors`", edge_provenance(g_fm, :sphagnum_fallax, :present_at_site, :thorne_moors)),
]

md_table(
    ["Graph Entry", "Grade", "Gap Class", "Citation Key", "Source Summary"],
    [[lbl, p.grade, p.gap_class, p.citation_key, p.source] for (lbl, p) in spot_fm],
)
```

| Graph Entry | Grade | Gap Class | Citation Key | Source Summary |
|:---|---:|---:|---:|---:|
| Entity `:sphagnum_fuscum` | `:empirical` | — | BengtssonEtAl2016 | BRYOATT & Bengtsson et al. (2016, 2018, 2020) Sphagnum trait datasets |
| Entity `:hummock` (`ENVO:01000253`) | `:empirical` | — | ButtigiegEtAl2013 | Environment Ontology (ENVO; Buttigieg et al. 2013) |
| Entity `:methanotrophs` | `:meta_analysis` | — | BengtssonEtAl2018 | Peatland Sphagnum microbiome functional synthesis |
| Edge `sphagnum_medium --associates_with_microbe--> methanotrophs` | `:proxy_taxon` | — | BengtssonEtAl2020 | Microtopography-based Sphagnum-microbe functional guild association |
| Entity `:thorne_moors` | `:knowledge_gap` | `:observational_proxy` | IllustrativePeatlandSites | Illustrative UK peatland restoration site profiles |
| Edge `sphagnum_fallax --present_at_site--> thorne_moors` | `:knowledge_gap` | `:observational_proxy` | IllustrativePeatlandSites | Illustrative UK peatland restoration site profiles |

## 2. SHACL Contract Validation, Trait Space & Stratified Datalog Screening

The strict `ValidationSchema` returned alongside
`futuremoss_peatland_kg()` requires every `:SphagnumSpecies` to map to
exactly one primary ENVO microhabitat (`min_count = 1, max_count = 1`),
every `:PeatlandSite` to link to at least one ENVO peatland habitat, and
every entry to carry provenance (`require_provenance = true`):

``` julia
println("Baseline FutureMoss KG conforms (schema + provenance): ", validate_graph(g_fm, vs_fm).conforms)

g_bad = copy(g_fm)
add_entity!(
    g_bad,
    :unattributed_moss,
    :SphagnumSpecies;
    label = "Unattributed Sphagnum",
    properties = (
        common_name = "Unattributed Sphagnum",
        latin_name = "Sphagnum sp.",
        microtopography = :lawn,
        ellenberg_moisture = 8,
        ellenberg_ph = 2,
        height_above_water_table_cm = 12.0,
        water_holding_capacity = 22.0,
        desiccation_recovery_pct = 65.0,
        decay_resistance_index = 0.68,
    ),
)
rep_bad = validate_graph(g_bad, vs_fm)
println("With unattributed moss lacking ENVO microhabitat — conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Baseline FutureMoss KG conforms (schema + provenance): true
    With unattributed moss lacking ENVO microhabitat — conforms: false (2 violations):
      - [occupies_microhabitat] Entity :unattributed_moss has 0 :occupies_microhabitat link(s), fewer than min_count = 1
      - [provenance] Entity :unattributed_moss is missing required EntryProvenance

Summarising all eight UK *Sphagnum* species reveals the sharp
ecohydrological contrast between hummock-forming peat builders (*S.
fuscum*, *S. austinii*, *S. capillifolium*), intermediate lawn species
(*S. medium*, *S. papillosum*, *S. subnitens*), and drought-vulnerable
hollow taxa (*S. cuspidatum*, *S. fallax*):

``` julia
moss_sorted = sort(
    entities(g_fm; kind = :SphagnumSpecies);
    by = e -> Float64(e.properties[:desiccation_recovery_pct]),
    rev = true,
)

md_table(
    ["Species", "Microtopography", "HWT (cm)", "WHC (g/g)", "Recovery (%)", "Decay Res.", "Ellenberg pH"],
    [
        [
            "*" * e.properties[:latin_name] * "*",
            e.properties[:microtopography],
            e.properties[:height_above_water_table_cm],
            e.properties[:water_holding_capacity],
            e.properties[:desiccation_recovery_pct],
            e.properties[:decay_resistance_index],
            e.properties[:ellenberg_ph],
        ] for e in moss_sorted
    ];
    digits = 2,
)
```

| Species | Microtopography | HWT (cm) | WHC (g/g) | Recovery (%) | Decay Res. | Ellenberg pH |
|:---|---:|---:|---:|---:|---:|---:|
| *Sphagnum fuscum* | `:hummock` | 34 | 22.5 | 88 | 0.91 | 1 |
| *Sphagnum austinii* | `:hummock` | 36 | 24 | 85 | 0.94 | 1 |
| *Sphagnum capillifolium* | `:hummock` | 26 | 21 | 79 | 0.82 | 2 |
| *Sphagnum medium* | `:lawn` | 16 | 25 | 74 | 0.77 | 2 |
| *Sphagnum papillosum* | `:lawn` | 14 | 23.5 | 68 | 0.72 | 2 |
| *Sphagnum subnitens* | `:lawn` | 18 | 19.5 | 62 | 0.65 | 3 |
| *Sphagnum fallax* | `:hollow` | 5 | 26.5 | 31 | 0.41 | 2 |
| *Sphagnum cuspidatum* | `:hollow` | 2 | 29 | 22 | 0.34 | 1 |

Next we execute `futuremoss_screening_rules()` alongside ENVO
biome-membership and methanotroph-coupling rules to screen
drought-resilient donor lineages (`recovery >= 70%` AND
`decay_resistance >= 0.70`), identify dual-benefit lawn species that
combine drought resilience with methanotrophic $\mathrm{CH}_4$ oxidation
(*S. medium*), and demonstrate weakest-premise provenance propagation
across `:empirical`, `:proxy_taxon`, and `:knowledge_gap` chains under
`materialize_datalog!`:

``` julia
# Multi-hop ENVO query: all bog biomes reachable from S. medium
medium_biomes = path_query(g_fm, :sphagnum_medium, path_seq(EdgeStep(:occupies_microhabitat), EdgeStep(:habitat_part_of)))
println("ENVO bog biomes reachable from Sphagnum medium: ", medium_biomes)

extra_fm_rules = """
species_in_biome(Sp, Biome) :-
    occupies_microhabitat(Sp, Hab),
    habitat_part_of(Hab, Biome).

methanotroph_buffered_donor(Sp, Mic) :-
    drought_resilient_donor(Sp),
    associates_with_microbe(Sp, Mic),
    carbon_effect(Mic, methane_sink).
"""

dl_fm = reason_datalog(g_fm, futuremoss_screening_rules() * "\n" * extra_fm_rules; track_provenance = true)
fm_donors = sort([t[1] for t in Datalog.facts(dl_fm, :drought_resilient_donor)])
fm_vuln = sort([t[1] for t in Datalog.facts(dl_fm, :drought_vulnerable_moss)])
fm_prio = sort([t[1] for t in Datalog.facts(dl_fm, :restoration_priority_site)])
fm_trans = sort(collect(Datalog.facts(dl_fm, :recommended_translocation)); by = string)
fm_ch4_donors = sort(collect(Datalog.facts(dl_fm, :methanotroph_buffered_donor)); by = string)

println("Drought-resilient, decay-resistant donor lineages: ", [entity(g_fm, s).properties[:latin_name] for s in fm_donors])
println("Drought-vulnerable hollow species (< 40% recovery): ", [entity(g_fm, s).properties[:latin_name] for s in fm_vuln])
println("Restoration-priority drained/high-drought sites: ", [entity(g_fm, s).label for s in fm_prio])
println("Methanotroph-buffered resilient donors (drought + CH4 sink): ", [(entity(g_fm, t[1]).properties[:latin_name], t[2]) for t in fm_ch4_donors])
println("Candidate donor-to-site translocations (absent from target site): ", length(fm_trans))

println("\nProof tree for Sphagnum austinii translocation candidate at Thorne & Hatfield Moors:")
println(explain_derivation(dl_fm, :recommended_translocation, :sphagnum_austinii, :thorne_moors))

g_mat = copy(g_fm)
n_sb = materialize_datalog!(g_mat, dl_fm, :species_in_biome)
n_md = materialize_datalog!(g_mat, dl_fm, :methanotroph_buffered_donor)
n_tr = materialize_datalog!(g_mat, dl_fm, :recommended_translocation)

p_sb = edge_provenance(g_mat, :sphagnum_fuscum, :species_in_biome, :blanket_bog)
p_md = edge_provenance(g_mat, :sphagnum_medium, :methanotroph_buffered_donor, :methanotrophs)
p_tr = edge_provenance(g_mat, :sphagnum_austinii, :recommended_translocation, :thorne_moors)

println("\nMaterialised edges: ", n_sb, " species_in_biome, ", n_md, " methanotroph_buffered_donor, ", n_tr, " recommended_translocation (complete = ", provenance_audit(g_mat).complete, ").")
println("  sphagnum_fuscum --species_in_biome--> blanket_bog:                  ", p_sb.grade)
println("  sphagnum_medium --methanotroph_buffered_donor--> methanotrophs:     ", p_md.grade)
println("  sphagnum_austinii --recommended_translocation--> thorne_moors:      ", p_tr.grade, " (gap_class = ", p_tr.gap_class, ")")
```

    ENVO bog biomes reachable from Sphagnum medium: [:blanket_bog, :raised_bog]
    Drought-resilient, decay-resistant donor lineages: ["Sphagnum austinii", "Sphagnum capillifolium", "Sphagnum fuscum", "Sphagnum medium"]
    Drought-vulnerable hollow species (< 40% recovery): ["Sphagnum cuspidatum", "Sphagnum fallax"]
    Restoration-priority drained/high-drought sites: ["Dartmoor Blanket Mires", "Thorne & Hatfield Moors"]
    Methanotroph-buffered resilient donors (drought + CH4 sink): [("Sphagnum medium", :methanotrophs)]
    Candidate donor-to-site translocations (absent from target site): 7

    Proof tree for Sphagnum austinii translocation candidate at Thorne & Hatfield Moors:
    recommended_translocation(sphagnum_austinii, thorne_moors) [rule 5]
      drought_resilient_donor(sphagnum_austinii) [rule 1]
        sphagnum_species(sphagnum_austinii) [EDB]
        desiccation_recovery_pct(sphagnum_austinii, 85.0) [EDB]
        decay_resistance_index(sphagnum_austinii, 0.94) [EDB]
      restoration_priority_site(thorne_moors) [rule 3]
        peatland_site(thorne_moors) [EDB]
        drainage_status(thorne_moors, drained) [EDB]

    Materialised edges: 16 species_in_biome, 1 methanotroph_buffered_donor, 7 recommended_translocation (complete = true).
      sphagnum_fuscum --species_in_biome--> blanket_bog:                  empirical
      sphagnum_medium --methanotroph_buffered_donor--> methanotrophs:     proxy_taxon
      sphagnum_austinii --recommended_translocation--> thorne_moors:      knowledge_gap (gap_class = observational_proxy)

Weakest-premise provenance propagation cleanly differentiates all three
derived outputs: pure ENVO habitat membership remains `:empirical`,
methanotroph-coupled donor matches conservatively inherit `:proxy_taxon`
(reflecting microtopography-level microbial guild generalisation), and
site-level translocation candidates inherit `:knowledge_gap`
(`gap_class = :observational_proxy`) until plot-level quadrat
inventories replace illustrative site records.

``` julia
moss_ents = entities(g_fm; kind = :SphagnumSpecies)
topo_styles = [
    (:hummock, "Hummock", "#D55E00", :circle),
    (:lawn, "Lawn", "#009E73", :diamond),
    (:hollow, "Hollow", "#0072B2", :utriangle),
]

m1 = Plots.plot(;
    xlims = (10.0, 116.0),
    ylims = (0.24, 1.22),
    yticks = 0.3:0.2:1.0,
    xlabel = "Desiccation recovery (%)",
    ylabel = "Litter decay resistance index",
    title = "Sphagnum Donor Screening Quadrant",
    legend = :top,
    legend_columns = 3,
)
Plots.plot!(m1, [70.0, 70.0], [0.70, 1.04]; linestyle = :dash, color = "#009E73", linewidth = 1, label = false)
Plots.plot!(m1, [70.0, 114.0], [0.70, 0.70]; linestyle = :dash, color = "#009E73", linewidth = 1, label = false)
Plots.annotate!(m1, 113.0, 0.99, Plots.text("Datalog donor\nquadrant", 8, :right, "#009E73"))

for (tp, lbl, col, mk) in topo_styles
    sub = [e for e in moss_ents if e.properties[:microtopography] === tp]
    xs = [Float64(e.properties[:desiccation_recovery_pct]) for e in sub]
    ys = [Float64(e.properties[:decay_resistance_index]) for e in sub]
    Plots.scatter!(m1, xs, ys; color = col, marker = mk, markersize = 7, markerstrokewidth = 1, label = lbl)
end
moss_labels1 = Dict(
    :sphagnum_austinii => ("S. austinii", -3.0, 0.030, :right),
    :sphagnum_fuscum => ("S. fuscum", 2.8, -0.028, :left),
    :sphagnum_capillifolium => ("S. capillifolium", 2.8, -0.006, :left),
    :sphagnum_medium => ("S. medium", 2.8, -0.020, :left),
    :sphagnum_papillosum => ("S. papillosum", -3.0, 0.022, :right),
    :sphagnum_subnitens => ("S. subnitens", -3.0, -0.018, :right),
    :sphagnum_fallax => ("S. fallax", 3.0, 0.018, :left),
    :sphagnum_cuspidatum => ("S. cuspidatum", 3.0, -0.022, :left),
)
for e in moss_ents
    txt, dx, dy, al = moss_labels1[e.id]
    Plots.annotate!(
        m1,
        Float64(e.properties[:desiccation_recovery_pct]) + dx,
        Float64(e.properties[:decay_resistance_index]) + dy,
        Plots.text(txt, 8, al, "#1A202C"),
    )
end

m2 = Plots.plot(;
    xlims = (-2.0, 44.0),
    ylims = (17.5, 32.5),
    xlabel = "Height above water table (cm)",
    ylabel = "Water-holding capacity (g water / g dry mass)",
    title = "Ecohydrological Hummock–Hollow Gradient",
    legend = :top,
    legend_columns = 3,
)
for (tp, lbl, col, mk) in topo_styles
    sub = [e for e in moss_ents if e.properties[:microtopography] === tp]
    xs = [Float64(e.properties[:height_above_water_table_cm]) for e in sub]
    ys = [Float64(e.properties[:water_holding_capacity]) for e in sub]
    Plots.scatter!(m2, xs, ys; color = col, marker = mk, markersize = 7, markerstrokewidth = 1, label = lbl)
end
moss_labels2 = Dict(
    :sphagnum_austinii => ("S. austinii", -0.6, 0.85, :center),
    :sphagnum_fuscum => ("S. fuscum", 0.5, -0.95, :center),
    :sphagnum_capillifolium => ("S. capillifolium", 0.0, -0.95, :center),
    :sphagnum_medium => ("S. medium", 1.2, 0.45, :left),
    :sphagnum_papillosum => ("S. papillosum", -1.2, -0.35, :right),
    :sphagnum_subnitens => ("S. subnitens", 1.2, -0.25, :left),
    :sphagnum_fallax => ("S. fallax", 1.2, -0.35, :left),
    :sphagnum_cuspidatum => ("S. cuspidatum", 1.2, -0.15, :left),
)
for e in moss_ents
    txt, dx, dy, al = moss_labels2[e.id]
    Plots.annotate!(
        m2,
        Float64(e.properties[:height_above_water_table_cm]) + dx,
        Float64(e.properties[:water_holding_capacity]) + dy,
        Plots.text(txt, 8, al, "#1A202C"),
    )
end

fig_fm1 = Plots.plot(
    m1,
    m2;
    layout = (1, 2),
    size = (980, 440),
    left_margin = 9Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig_fm1)
```

<div id="fig-futuremoss-traits-and-sites">

<img
src="09_futuremoss_peatland_sphagnum_kg_files/figure-commonmark/fig-futuremoss-traits-and-sites-output-1.png"
width="2156" height="968" />

Figure 2: Left: BRYOATT and Bengtsson et al. UK *Sphagnum* trait space
(desiccation recovery % vs. litter decay resistance index) coloured by
ENVO microtopography, highlighting the Datalog donor-screening quadrant
(`>= 70%` recovery, `>= 0.70` decay resistance). Right: ecohydrological
niche trade-off between height above water table (HWT) and water-holding
capacity (WHC), illustrating how hummock mosses tolerate elevated
water-table drawdown whilst lawn species (*S. medium*, *S. papillosum*)
bridge capillary retention and methanotrophic association.

</div>

## 3. Exact ProbLog Peatland Carbon Cascades, Drought Sweep & Conditional VOI

We evaluate `futuremoss_drought_problog()` across all four restoration
portfolios — `:drained`, `:moss_only`, `:rewet_only`, and
`:futuremoss_combined` — and sweep `severe_summer_drought` probability
across `p_drought ∈ [0.10, 0.80]` to test how warming and summer drying
shift the gap between single-intervention and combined rewetting +
adapted-*Sphagnum* strategies.

All probabilities, action costs (`0`, `22`, `28`, `46` illustrative
restoration units), utility weights (`100` for `carbon_sink_persists`,
`25` for `methane_oxidation_active`), EVPI, EVSI, and the 70%
carbon-sink `ChanceGuardrail` below are strictly **conditional on this
propositional model and illustrative parameterisation** — not an IPCC
carbon-credit projection.

``` julia
fm_prog = futuremoss_drought_problog()
fm_actions = [
    :drained => ["water_table_rewetting" => false, "drought_tolerant_sphagnum" => false],
    :moss_only => ["water_table_rewetting" => false, "drought_tolerant_sphagnum" => true],
    :rewet_only => ["water_table_rewetting" => true, "drought_tolerant_sphagnum" => false],
    :futuremoss_combined => ["water_table_rewetting" => true, "drought_tolerant_sphagnum" => true],
]
fm_cmp = compare_policy_scenarios(fm_prog, fm_actions; exact = true)

md_table(
    ["Peatland Restoration Regime", "P(Peat Oxidation Loss)", "P(CH4 Oxidation Active)", "P(Carbon Sink Persists)"],
    [
        [
            act,
            fm_cmp[act, "peat_oxidation_loss"],
            fm_cmp[act, "methane_oxidation_active"],
            fm_cmp[act, "carbon_sink_persists"],
        ] for (act, _) in fm_actions
    ];
    digits = 4,
)
```

| Peatland Restoration Regime | P(Peat Oxidation Loss) | P(CH4 Oxidation Active) | P(Carbon Sink Persists) |
|:---|---:|---:|---:|
| `:drained` | 14/25 (0.56) | 1/5 (0.2) | 11/25 (0.44) |
| `:moss_only` | 7/25 (0.28) | 2/5 (0.4) | 18/25 (0.72) |
| `:rewet_only` | 6/25 (0.24) | 1/2 (0.5) | 19/25 (0.76) |
| `:futuremoss_combined` | 9/100 (0.09) | 4/5 (0.8) | 91/100 (0.91) |

``` julia
dp_fm = kg_decision_problem(
    fm_prog,
    fm_actions,
    ["carbon_sink_persists" => 100, "methane_oxidation_active" => 25];
    exact = true,
    states = ["severe_summer_drought"],
    action_costs = [:drained => 0, :moss_only => 22, :rewet_only => 28, :futuremoss_combined => 46],
    baseline = :drained,
)
res_fm_meu = decide(dp_fm, MaxExpectedUtility())
v_fm_evpi = evpi(dp_fm)
exp_fm = Experiment(
    Rational{BigInt}[4 // 5 1 // 5; 1 // 5 4 // 5];
    signals = [:forecast_severe_drought, :forecast_normal_summer],
    states = dp_fm.payoff.states,
)
v_fm_evsi = evsi(dp_fm, exp_fm)

dp_fm_sink = kg_decision_problem(
    fm_prog,
    fm_actions,
    ["carbon_sink_persists" => 1];
    exact = true,
    states = ["severe_summer_drought"],
)
gr_fm = ChanceGuardrail(:carbon_sink_floor, dp_fm_sink.payoff, 7 // 10, 1 // 1)
aud_fm = guardrail_audit(dp_fm, [gr_fm])

md_table(
    ["Conditional Decision Quantity (Illustrative Priors)", "Exact Value"],
    [
        ["Unconstrained MEU policy (model-conditional)", first_choice(res_fm_meu)],
        ["Exact EVPI (resolve severe summer drought state)", v_fm_evpi],
        ["Exact EVSI (80%-accurate summer drought forecast)", v_fm_evsi],
        ["Guardrail-compliant policy (`P(carbon sink) >= 0.70`)", aud_fm.pure_action],
        ["Guardrail shadow cost (illustrative units)", aud_fm.shadow_cost_pure],
    ],
)
```

| Conditional Decision Quantity (Illustrative Priors) | Exact Value |
|:---|---:|
| Unconstrained MEU policy (model-conditional) | `:futuremoss_combined` |
| Exact EVPI (resolve severe summer drought state) | 33/10 (3.3) |
| Exact EVSI (80%-accurate summer drought forecast) | 27/25 (1.08) |
| Guardrail-compliant policy (`P(carbon sink) >= 0.70`) | `:futuremoss_combined` |
| Guardrail shadow cost (illustrative units) | 0/1 (0.0) |

Now sweep `severe_summer_drought` probability across
`p_drought ∈ [0.10, 0.80]`:

``` julia
function futuremoss_drought_sweep_problog(r_dr::Rational{BigInt})
    return ProbLog.parse_problog(
        """
        $(numerator(r_dr))/$(denominator(r_dr))::severe_summer_drought.
        1/5::water_table_rewetting.
        1/5::drought_tolerant_sphagnum.

        4/5::peat_oxidation_loss :- severe_summer_drought, \\+water_table_rewetting, \\+drought_tolerant_sphagnum.
        9/20::peat_oxidation_loss :- severe_summer_drought, water_table_rewetting, \\+drought_tolerant_sphagnum.
        2/5::peat_oxidation_loss :- severe_summer_drought, \\+water_table_rewetting, drought_tolerant_sphagnum.
        3/20::peat_oxidation_loss :- severe_summer_drought, water_table_rewetting, drought_tolerant_sphagnum.

        2/5::peat_oxidation_loss :- \\+severe_summer_drought, \\+water_table_rewetting, \\+drought_tolerant_sphagnum.
        1/10::peat_oxidation_loss :- \\+severe_summer_drought, water_table_rewetting, \\+drought_tolerant_sphagnum.
        1/5::peat_oxidation_loss :- \\+severe_summer_drought, \\+water_table_rewetting, drought_tolerant_sphagnum.
        1/20::peat_oxidation_loss :- \\+severe_summer_drought, water_table_rewetting, drought_tolerant_sphagnum.

        carbon_sink_persists :- \\+peat_oxidation_loss.

        query(carbon_sink_persists).
        """,
    )
end

dr_grid = Rational{BigInt}[1 // 10, 1 // 5, 3 // 10, 2 // 5, 1 // 2, 3 // 5, 7 // 10, 4 // 5]
s_drn = Float64[]
s_mos = Float64[]
s_rew = Float64[]
s_cmb = Float64[]

for r in dr_grid
    sw = compare_policy_scenarios(futuremoss_drought_sweep_problog(r), fm_actions; exact = true)
    push!(s_drn, Float64(sw[:drained, "carbon_sink_persists"]))
    push!(s_mos, Float64(sw[:moss_only, "carbon_sink_persists"]))
    push!(s_rew, Float64(sw[:rewet_only, "carbon_sink_persists"]))
    push!(s_cmb, Float64(sw[:futuremoss_combined, "carbon_sink_persists"]))
end
```

``` julia
fm_lbls = ["Drained\nBaseline", "Moss\nOnly", "Rewet\nOnly", "Rewet +\nFutureMoss"]
fm_syms = [:drained, :moss_only, :rewet_only, :futuremoss_combined]
v_snk = [Float64(fm_cmp[a, "carbon_sink_persists"]) for a in fm_syms]
v_ch4 = [Float64(fm_cmp[a, "methane_oxidation_active"]) for a in fm_syms]
xf = collect(1:4)

q1 = Plots.bar(
    xf .- 0.18,
    v_snk;
    bar_width = 0.34,
    color = "#009E73",
    label = "Carbon Sink",
    xticks = (xf, fm_lbls),
    xlims = (0.4, 4.6),
    yticks = 0.0:0.25:1.0,
    ylims = (0.0, 1.20),
    ylabel = "Exact ProbLog probability",
    title = "Baseline FutureMoss Regimes (Illustrative Priors)",
    legend = :top,
    legend_columns = 2,
)
Plots.bar!(q1, xf .+ 0.18, v_ch4; bar_width = 0.34, color = "#0072B2", alpha = 0.88, label = "CH4 Oxidation")
Plots.hline!(q1, [0.70]; linestyle = :dash, color = "#1A202C", linewidth = 1, label = false)
Plots.annotate!(q1, 0.48, 0.74, Plots.text("70% floor", 8, :left, "#1A202C"))

x_dr = Float64.(dr_grid)
q2 = Plots.plot(
    x_dr,
    s_cmb;
    color = "#0072B2",
    marker = :circle,
    markersize = 4,
    linewidth = 2,
    label = "Combined",
    xlabel = "Severe summer drought probability",
    ylabel = "P(carbon sink persists)",
    title = "Sensitivity to Summer Drought Frequency",
    xlims = (0.08, 0.82),
    yticks = 0.2:0.2:1.0,
    ylims = (0.20, 1.14),
    legend = :top,
    legend_columns = 2,
)
Plots.plot!(q2, x_dr, s_rew; color = "#009E73", marker = :diamond, markersize = 4, linewidth = 2, label = "Rewet only")
Plots.plot!(q2, x_dr, s_mos; color = "#E69F00", marker = :utriangle, markersize = 4, linewidth = 2, label = "Moss only")
Plots.plot!(q2, x_dr, s_drn; color = "#D55E00", linestyle = :dash, linewidth = 2, label = "Drained baseline")
Plots.vline!(q2, [0.40]; linestyle = :dashdot, color = "#64748B", linewidth = 1, label = false)
Plots.annotate!(q2, 0.42, 0.27, Plots.text("Baseline (0.40)", 8, :left, "#475569"))

fig_fm2 = Plots.plot(
    q1,
    q2;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 8Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig_fm2)
```

<div id="fig-futuremoss-problog-sensitivity">

<img
src="09_futuremoss_peatland_sphagnum_kg_files/figure-commonmark/fig-futuremoss-problog-sensitivity-output-1.png"
width="2156" height="990" />

Figure 3: Left: exact ProbLog peatland carbon-sink persistence and
methanotrophic $\mathrm{CH}_4$-oxidation probabilities across four
restoration regimes under baseline illustrative priors
(`p_drought = 0.40`), showing why only combined rewetting +
drought-tolerant *Sphagnum* clears the 70% worst-season carbon-sink
guardrail. Right: sensitivity of `P(carbon_sink_persists)` across rising
summer-drought frequencies (`p_drought ∈ [0.10, 0.80]`).

</div>

## 4. Per-Entry W3C PROV-O Export

Every *Sphagnum* species, ENVO microhabitat, microbial guild, site
placeholder, and `EvidenceLedger` Dryad DOI exports directly to W3C
PROV-O Turtle:

``` julia
prov_fm = export_prov_o(g_fm)
println("FutureMoss Peatland PROV-O: ", length(split(prov_fm, '\n')), " lines (", length(prov_fm), " bytes)\n")

prov_lines = split(prov_fm, '\n')
for anchor in ["ekg:sphagnum_fuscum a prov:Entity", "ekg:thorne_moors a prov:Entity"]
    idx = findfirst(l -> startswith(l, anchor), prov_lines)
    if idx !== nothing
        println("Per-entry PROV-O excerpt (", anchor, "):")
        for line in prov_lines[idx:min(idx + 12, length(prov_lines))]
            println("  ", line)
        end
    end
end
```

    FutureMoss Peatland PROV-O: 1613 lines (77714 bytes)

    Per-entry PROV-O excerpt (ekg:sphagnum_fuscum a prov:Entity):
      ekg:sphagnum_fuscum a prov:Entity ;
          rdfs:label "Rusty Bog-moss" ;
          prov:wasDerivedFrom ekg:prov_entity_sphagnum_fuscum ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:citationKey "BengtssonEtAl2016" ;
          eco:doi "10.5061/dryad.0p36h" ;
          eco:source "BRYOATT & Bengtsson et al. (2016, 2018, 2020) Sphagnum trait datasets" ;
          eco:note "Curated Ellenberg moisture/pH scores and Holarctic Sphagnum drought/decay functional traits" .
      
      ekg:prov_entity_sphagnum_fuscum a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
    Per-entry PROV-O excerpt (ekg:thorne_moors a prov:Entity):
      ekg:thorne_moors a prov:Entity ;
          rdfs:label "Thorne & Hatfield Moors" ;
          prov:wasDerivedFrom ekg:prov_entity_thorne_moors ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "mixed" ;
          eco:gapClass "observational_proxy" ;
          eco:citationKey "IllustrativePeatlandSites" ;
          eco:source "Illustrative UK peatland restoration site profiles" ;
          eco:note "Real UK bog locations paired with illustrative summary peat-depth and species-presence placeholders pending site-level quadrat inventory" .
      
      ekg:prov_entity_thorne_moors a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "mixed" ;

## 5. Limitations of This Model Class & Open-Set Multi-Model Triangulation

While `futuremoss_peatland_kg()` unites BRYOATT, Bengtsson et
al. functional traits, ENVO peatland classes, and auditable
donor-screening rules, a static typed graph and propositional ProbLog
program omit key ecohydrological, biogeochemical, and spatial feedbacks
needed for operational peatland restoration or carbon accounting:

- **Continuous water-table hydrographs:** real UK blanket and raised
  bogs exhibit daily water-table fluctuations driven by
  rainfall–evapotranspiration balance, grip-blocking hydraulics, and
  lateral seepage rather than a static binary `water_table_rewetting`
  flag.
- **Peat accumulation and subsidence feedbacks:** vertical peat growth,
  acrotelm–catotelm compaction, and mire-breathing surface oscillations
  couple vegetation cover to hydrological resilience over decades to
  centuries.
- **Nonlinear $\mathrm{CH}_4$/$\mathrm{CO}_2$ flux kinetics:** rewetting
  suppresses aerobic $\mathrm{CO}_2$ loss but can generate transient
  $\mathrm{CH}_4$ emission spikes and dissolved organic carbon export
  depending on water depth, substrate quality, and vascular aerenchyma
  pathways.
- **Microtopographic hummock–hollow spatial dynamics:** lateral
  expansion of hummock *Sphagnum* patches, vascular shrub encroachment
  (*Calluna*, *Molinia*) under nitrogen deposition, and self-organised
  surface patterning are inherently spatial processes.
- **Wildfire tipping points:** drained and drought-stressed peatlands
  risk deep smouldering fires that instantaneously reverse centuries of
  carbon sequestration.
- **Contested peatland governance and land-use values:** grazing,
  grouse-moor burning, forestry removal, and voluntary peatland carbon
  markets involve competing stakeholder objectives and contested
  definitions of restoration success (Newman and Peres-Neto 2026).

Accordingly, `futuremoss_peatland_kg()` should serve strictly as an
**auditable trait screening and provenance-tracking layer**,
triangulated within an open-set multi-model workflow across
complementary `ecorecipes` packages:

- `DynamicalResilience.jl` for peatland hydrological tipping points,
  bog–heath regime shifts, and early-warning resilience indicators;
- `LandscapeDisturbance.jl` for spatial hummock–hollow mosaics,
  drainage-ditch hydrology, and peatland wildfire propagation;
- `CausalLoopDiagrams.jl` and `LogicalEcologicalNetworks.jl` for
  qualitative feedback-loop analysis of
  water-table–*Sphagnum*–acidification–carbon feedbacks;
- `PopulationViability.jl` for stochastic establishment and persistence
  of translocated *Sphagnum* plugs across drought regimes; and
- `AdaptiveManagement.jl` for sequential restoration monitoring across
  Forsinard, Flanders Moss, and drained lowland bog trials.

<div id="refs" class="references csl-bib-body hanging-indent">

<div id="ref-AbiteboulEtAl1995" class="csl-entry">

Abiteboul, Serge, Richard Hull, and Victor Vianu. 1995. *Foundations of
Databases*. Addison-Wesley.

</div>

<div id="ref-ButtigiegEtAl2013" class="csl-entry">

Buttigieg, Pier Luigi, Norman Morrison, Barry Smith, Christopher J.
Mungall, and Suzanna E. Lewis. 2013. “The Environment Ontology:
Contextualising Biological and Biomedical Entities.” *Journal of
Biomedical Semantics* 4: 43. <https://doi.org/10.1186/2041-1480-4-43>.

</div>

<div id="ref-DeRaedtEtAl2007" class="csl-entry">

De Raedt, Luc, Angelika Kimmig, and Hannu Toivonen. 2007. “ProbLog: A
Probabilistic Prolog and Its Application in Link Discovery.”
*Proceedings of the 20th International Joint Conference on Artificial
Intelligence (IJCAI)*, 2468–73.

</div>

<div id="ref-NewmanPeresNeto2026" class="csl-entry">

Newman, Erica A., and Pedro R. Peres-Neto. 2026. “Essentially Contested
Concepts in Ecology.” *Ecological Monographs*, ahead of print.
<https://doi.org/10.1002/ecm.70098>.

</div>

</div>
