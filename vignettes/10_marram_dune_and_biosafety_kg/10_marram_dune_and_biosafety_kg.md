# Marram Grass Coastal Dune Adaptation & TA5 Biosafety Governance Knowledge Graph
Simon Frost

- [Ecological question](#ecological-question)
- [1. Loading the Marram Dune & TA5 KG & Per-Entry Provenance
  Audit](#1-loading-the-marram-dune--ta5-kg--per-entry-provenance-audit)
- [2. SHACL Contract Validation, Trait Asymmetry & TA5 Datalog
  Governance
  Gates](#2-shacl-contract-validation-trait-asymmetry--ta5-datalog-governance-gates)
- [3. Exact ProbLog Coastal Protection vs. TA5 Biosafety Trade-Off &
  Conditional
  VOI](#3-exact-problog-coastal-protection-vs-ta5-biosafety-trade-off--conditional-voi)
- [4. Per-Entry W3C PROV-O Export](#4-per-entry-w3c-prov-o-export)
- [5. Limitations of This Model Class & Open-Set Multi-Model
  Triangulation](#5-limitations-of-this-model-class--open-set-multi-model-triangulation)

> **Scope and Epistemic Status.** This vignette analyses a single
> structured conceptual, Datalog, and propositional ProbLog
> biosafety-screening model built around `marram_dune_kg()`. It is
> **not** a coastal engineering flood-defence design, an aeolian
> sediment-transport simulation, or a statutory GMO/biosecurity risk
> assessment. Per-entry `ModelProvenance` annotations separate curated
> ecological trait, ENVO coastal-zonation, UK NNR site-location, and
> **IUCN GISD / sPlotOpen** native-versus-invasive biogeographic records
> (**44 of 84 entries, 52.4% `:empirical`** from **TRY v5** (Kattge et
> al. 2020), **LEDA Traitbase** (Kleyer et al. 2008), **sPlotOpen**
> (Sabatini et al. 2021), and **ENVO** (Buttigieg et al. 2013)) and
> European coastal dune phytosociology stabilisation syntheses (**11 of
> 84 entries, 13.1% `:meta_analysis`**) from illustrative UK site
> species-presence placeholders (`gap_class = :observational_proxy`),
> hypothetical ARIA TA1 *ResilientCoastlines* / *Sheffield Marram Grass*
> and **TA5** geographic-containment test proposals
> (`gap_class = :governance_value_frame`), and uncalibrated ProbLog
> coastal-protection / invasion-hazard priors (**29 of 84 entries, 34.5%
> `:knowledge_gap`**).

## Ecological question

> **The same rapid sand-trapping traits that make European marram grass
> (*Ammophila arenaria*) an effective native coastal flood barrier in
> the UK make it a destructive invasive species in North America,
> Australia, and New Zealand. How can a provenance-tracked knowledge
> graph enforce strict geographic-containment biosafety rules and
> evaluate storm-protection versus invasion-hazard trade-offs?**

European marram grass (*Ammophila arenaria*) is a classic dual-context
ecosystem engineer. Across its native UK and North Sea Atlantic range,
its ability to tolerate up to 100 cm yr⁻¹ of vertical wind-blown sand
burial (Huiskes 1979, *Biological Flora of the British Isles*) and
spread clonally at ~2.5 m yr⁻¹ builds resilient mobile foredunes that
buffer coastal communities from extreme storm surges (Kattge et al.
2020; Kleyer et al. 2008). Outside Europe — notably along the US Pacific
Northwest, southeastern Australia, and New Zealand — those exact same
traits make *A. arenaria* a destructive invasive species that steepens
foredunes and displaces native coastal flora and beach-nesting wildlife
(Wiedemann & Pickart 1996; Hilton 2006). Moreover, within European dunes
*A. arenaria* naturally hybridises with wood small-reed (*Calamagrostis
epigejos*) to form sterile hybrid *× Calammophila baltica*, underscoring
why any adapted-marram proposal requires explicit biogeographic and
gene-flow containment under public ARIA TA1 *ResilientCoastlines* and
TA5 risk-governance concepts.

This standalone vignette focuses exclusively on `marram_dune_kg()` and
demonstrates:

1.  **Per-entry provenance auditing** distinguishing `:empirical`
    TRY/LEDA/sPlotOpen/ENVO records and `:meta_analysis` phytosociology
    links from `:observational_proxy` site surveys and
    `:governance_value_frame` TA5 test proposals;
2.  **SHACL-style contract validation (`require_provenance = true`)**
    enforcing that every `:DeploymentProposal` declares exactly one
    species and one target jurisdiction;
3.  **Stratified `Datalog.jl` foredune-engineering and TA5
    geographic-containment gate reasoning** (`marram_biosafety_rules`,
    `explain_derivation`, `materialize_datalog!`; (Abiteboul et al.
    1995)), automatically blocking clonal-spread enhancements in IUCN
    GISD invasive jurisdictions whilst clearing native Atlantic/North
    Sea trials;
4.  **Exact `Rational{BigInt}` `ProbLog.jl` flood-protection
    vs. invasion-hazard trade-offs and storm-surge sensitivity sweeps**
    (`marram_dune_problog`; (De Raedt et al. 2007)) wired into
    model-conditional `DecisionAnalysis.jl` `evpi`, `evsi`, and the hard
    5% TA5 `ChanceGuardrail`; and
5.  **Per-entry W3C PROV-O export** and an explicit audit of
    coastal-hydrodynamic, introgression-genetic, and
    stakeholder-governance mechanisms omitted by static graphs.

## 1. Loading the Marram Dune & TA5 KG & Per-Entry Provenance Audit

``` julia
using Datalog: Datalog
using DecisionAnalysis: ChanceGuardrail, Experiment, MaxExpectedUtility, decide, evpi,
    evsi, first_choice, guardrail_audit
using EcologicalKnowledgeGraphs
using ProbLog: ProbLog

g_mr, vs_mr = marram_dune_kg()
sm = graph_summary(g_mr)
prov_audit = assert_complete_provenance(g_mr)

md_table(
    ["Entity Class", "Count", "Summary"],
    [
        [":DunePlant", sm.entity_counts[:DunePlant], "6 coastal plants (*A. arenaria*, *E. juncea*, *L. arenarius*, *F. rubra*, *C. arenaria*, *C. maritima*)"],
        [":DuneZone", sm.entity_counts[:DuneZone], "5 ENVO coastal dune zones (embryo dune through humid dune slack)"],
        [":CoastalSite", sm.entity_counts[:CoastalSite], "4 UK dune NNR sites (Sefton Coast, Braunton Burrows, Newborough Warren, Culbin Sands)"],
        [":Jurisdiction", sm.entity_counts[:Jurisdiction], "5 IUCN GISD regions (2 native European vs. 3 invasive overseas containment zones)"],
        [":DeploymentProposal", sm.entity_counts[:DeploymentProposal], "4 hypothetical TA5 governance test proposals (2 native-range, 2 off-range)"],
    ],
)
```

| Entity Class | Count | Summary |
|:---|---:|---:|
| :DunePlant | 6 | 6 coastal plants (*A. arenaria*, *E. juncea*, *L. arenarius*, *F. rubra*, *C. arenaria*, *C. maritima*) |
| :DuneZone | 5 | 5 ENVO coastal dune zones (embryo dune through humid dune slack) |
| :CoastalSite | 4 | 4 UK dune NNR sites (Sefton Coast, Braunton Burrows, Newborough Warren, Culbin Sands) |
| :Jurisdiction | 5 | 5 IUCN GISD regions (2 native European vs. 3 invasive overseas containment zones) |
| :DeploymentProposal | 4 | 4 hypothetical TA5 governance test proposals (2 native-range, 2 off-range) |

Auditing every entity and directed edge confirms 100% attribution
(`complete = true`) and separates published trait/biogeographic facts
from illustrative NVC site placeholders and synthetic governance test
cases:

``` julia
println(prov_audit)
provenance_audit_table(g_mr)
```

    ProvenanceAudit(:marram_dune_ta1, entities=24/24, edges=60/60, complete=true)

| Evidence Grade | Entities | Edges | Total Entries | Share (%) |
|:---|---:|---:|---:|---:|
| `:empirical` | 20 | 24 | 44 | 52.4% |
| `:meta_analysis` | 0 | 11 | 11 | 13.1% |
| `:proxy_taxon` | 0 | 0 | 0 | 0.0% |
| `:expert_elicitation` | 0 | 0 | 0 | 0.0% |
| `:knowledge_gap` | 4 | 25 | 29 | 34.5% |
| **Total (attributed)** | 24/24 | 60/60 | 84/84 | 100.0% (`complete = true`) |

``` julia
png_figure(provenance_breakdown_plot(g_mr; title = "Marram Grass Dune & TA5 KG: Per-Entry Provenance"))
```

<div id="fig-marram-provenance">

![](10_marram_dune_and_biosafety_kg_files/figure-commonmark/fig-marram-provenance-output-1.png)

Figure 1: Per-entry `ModelProvenance` evidence-grade breakdown for
`marram_dune_kg()` across all 24 entities and 60 directed edges (84
entries total). Curated TRY/LEDA traits, ENVO zones, UK NNR locations,
and IUCN GISD/sPlotOpen range records are `:empirical` (44/84), European
phytosociology stabilisation roles are `:meta_analysis` (11/84), and
illustrative site occurrence links plus hypothetical TA5 test proposals
carry `:knowledge_gap` (29/84).

</div>

Inspecting concrete entries via `entity_provenance` and
`edge_provenance` highlights both knowledge-gap classes
(`:observational_proxy` and `:governance_value_frame`) alongside
empirical and meta-analytic records:

``` julia
spot_mr = [
    ("Entity `:ammophila_arenaria`", entity_provenance(g_mr, :ammophila_arenaria)),
    ("Edge `ammophila_arenaria --invasive_in--> us_pacific_nw`", edge_provenance(g_mr, :ammophila_arenaria, :invasive_in, :us_pacific_nw)),
    ("Edge `ammophila_arenaria --stabilises_zone--> foredune`", edge_provenance(g_mr, :ammophila_arenaria, :stabilises_zone, :foredune)),
    ("Edge `ammophila_arenaria --occurs_at_coastal_site--> sefton_coast`", edge_provenance(g_mr, :ammophila_arenaria, :occurs_at_coastal_site, :sefton_coast)),
    ("Entity `:pacific_nw_clonal_release`", entity_provenance(g_mr, :pacific_nw_clonal_release)),
    ("Edge `uk_foredune_adaptation --targets_jurisdiction--> uk_atlantic`", edge_provenance(g_mr, :uk_foredune_adaptation, :targets_jurisdiction, :uk_atlantic)),
]

md_table(
    ["Graph Entry", "Grade", "Gap Class", "Citation Key", "Source Summary"],
    [[lbl, p.grade, p.gap_class, p.citation_key, p.source] for (lbl, p) in spot_mr],
)
```

| Graph Entry | Grade | Gap Class | Citation Key | Source Summary |
|:---|---:|---:|---:|---:|
| Entity `:ammophila_arenaria` | `:empirical` | — | KattgeEtAl2020 | TRY v5, LEDA Traitbase & PLANTATT (Kattge et al. 2020; Kleyer et al. 2008) |
| Edge `ammophila_arenaria --invasive_in--> us_pacific_nw` | `:empirical` | — | SabatiniEtAl2021 | IUCN GISD & sPlotOpen global coastal distribution records |
| Edge `ammophila_arenaria --stabilises_zone--> foredune` | `:meta_analysis` | — | KleyerEtAl2008 | LEDA Traitbase & European coastal dune phytosociology |
| Edge `ammophila_arenaria --occurs_at_coastal_site--> sefton_coast` | `:knowledge_gap` | `:observational_proxy` | IllustrativeDuneSurveys | Illustrative UK coastal dune species presence matrix |
| Entity `:pacific_nw_clonal_release` | `:knowledge_gap` | `:governance_value_frame` | IllustrativeTA5Governance | Hypothetical TA5 deployment governance test proposals |
| Edge `uk_foredune_adaptation --targets_jurisdiction--> uk_atlantic` | `:knowledge_gap` | `:governance_value_frame` | IllustrativeTA5Governance | Hypothetical TA5 deployment governance test proposals |

## 2. SHACL Contract Validation, Trait Asymmetry & TA5 Datalog Governance Gates

The strict `ValidationSchema` for `marram_dune_kg()` enforces that every
`:DunePlant` links to stabilised zones and native jurisdictions, every
`:DeploymentProposal` declares *exactly one* proposed species and
*exactly one* target jurisdiction, and every entry carries provenance
(`require_provenance = true`):

``` julia
println("Baseline Marram Dune KG conforms (schema + provenance): ", validate_graph(g_mr, vs_mr).conforms)

g_bad = copy(g_mr)
add_entity!(
    g_bad,
    :unscreened_release,
    :DeploymentProposal;
    label = "Unattributed Undocumented Release",
    properties = (enhances_clonal_spread = true,),
)
rep_bad = validate_graph(g_bad, vs_mr)
println("With unattributed proposal lacking species/jurisdiction — conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Baseline Marram Dune KG conforms (schema + provenance): true
    With unattributed proposal lacking species/jurisdiction — conforms: false (3 violations):
      - [proposes_species] Entity :unscreened_release has 0 :proposes_species link(s), fewer than min_count = 1
      - [targets_jurisdiction] Entity :unscreened_release has 0 :targets_jurisdiction link(s), fewer than min_count = 1
      - [provenance] Entity :unscreened_release is missing required EntryProvenance

Comparing all six coastal dune plants across **TRY v5** / **LEDA**
traits and **IUCN GISD** biogeographic status reveals why *Ammophila
arenaria* is uniquely potent as a UK foredune engineer and uniquely
hazardous outside Europe:

``` julia
plants_sorted = sort(
    entities(g_mr; kind = :DunePlant);
    by = e -> Float64(e.properties[:burial_tolerance_cm_yr]),
    rev = true,
)

md_table(
    ["Coastal Species", "Latin Name", "Burial Tol. (cm/yr)", "Clonal Spread (m/yr)", "SLA (mm²/mg)", "Native Regions", "Invasive Regions"],
    [
        [
            e.label,
            "*" * e.properties[:latin_name] * "*",
            e.properties[:burial_tolerance_cm_yr],
            e.properties[:clonal_spread_m_yr],
            e.properties[:sla_mm2_mg],
            length(neighbors(g_mr, e.id, :native_in)),
            length(neighbors(g_mr, e.id, :invasive_in)),
        ] for e in plants_sorted
    ];
    digits = 1,
)
```

| Coastal Species | Latin Name | Burial Tol. (cm/yr) | Clonal Spread (m/yr) | SLA (mm²/mg) | Native Regions | Invasive Regions |
|:---|---:|---:|---:|---:|---:|---:|
| Marram Grass | *Ammophila arenaria* | 100 | 2.5 | 7.2 | 2 | 3 |
| Lyme Grass | *Leymus arenarius* | 60 | 1.8 | 9.4 | 2 | 0 |
| Sand Couch | *Elytrigia juncea* | 40 | 1.4 | 11.5 | 2 | 2 |
| Sand Sedge | *Carex arenaria* | 20 | 1.1 | 13.2 | 2 | 0 |
| Sea Rocket | *Cakile maritima* | 15 | 0.1 | 21.4 | 2 | 3 |
| Red Fescue | *Festuca rubra* | 10 | 0.4 | 16.8 | 2 | 0 |

Next we execute `marram_biosafety_rules()` alongside binary
materialisable predicates to audit all four deployment proposals against
IUCN GISD native vs. invasive jurisdictions, print full derivation proof
trees for both a TA5-blocked and a TA5-cleared proposal, and verify
three-tier weakest-premise provenance propagation under
`materialize_datalog!`:

``` julia
extra_mr_rules = """
blocked_proposal_target(Prop, Jur) :-
    proposal_ta5_blocked(Prop, _, Jur).

cleared_proposal_target(Prop, Jur) :-
    proposal_ta5_cleared(Prop, _, Jur).
"""

dl_mr = reason_datalog(g_mr, marram_biosafety_rules() * "\n" * extra_mr_rules; track_provenance = true)
mr_conf = sort(collect(Datalog.facts(dl_mr, :invasive_range_conflict)); by = string)
mr_high = sort(collect(Datalog.facts(dl_mr, :high_burial_specialist)); by = string)
mr_blocked = sort(collect(Datalog.facts(dl_mr, :proposal_ta5_blocked)); by = string)
mr_cleared = sort(collect(Datalog.facts(dl_mr, :proposal_ta5_cleared)); by = string)

println("High-burial dune engineers (>= 50 cm/yr): ", [(entity(g_mr, t[1]).label, t[2]) for t in mr_high])
println("High-spread invasive-range conflicts (clonal >= 1 m/yr): ", length(mr_conf))
println("TA5 BLOCKED proposals: ", [(t[1], t[3]) for t in mr_blocked])
println("TA5 CLEARED native-range proposals: ", [(t[1], t[3]) for t in mr_cleared])

println("\nProof tree for TA5 block on US Pacific NW clonal marram proposal:")
println(explain_derivation(dl_mr, :proposal_ta5_blocked, :pacific_nw_clonal_release, :ammophila_arenaria, :us_pacific_nw))

println("Proof tree for TA5 clearance of UK Atlantic native-range trial:")
println(explain_derivation(dl_mr, :proposal_ta5_cleared, :uk_foredune_adaptation, :ammophila_arenaria, :uk_atlantic))

g_mat = copy(g_mr)
n_ic = materialize_datalog!(g_mat, dl_mr, :invasive_range_conflict)
n_hb = materialize_datalog!(g_mat, dl_mr, :high_burial_specialist)
n_bl = materialize_datalog!(g_mat, dl_mr, :blocked_proposal_target)
n_cl = materialize_datalog!(g_mat, dl_mr, :cleared_proposal_target)

p_ic = edge_provenance(g_mat, :ammophila_arenaria, :invasive_range_conflict, :us_pacific_nw)
p_hb = edge_provenance(g_mat, :ammophila_arenaria, :high_burial_specialist, :foredune)
p_bl = edge_provenance(g_mat, :pacific_nw_clonal_release, :blocked_proposal_target, :us_pacific_nw)

println("\nMaterialised edges: ", n_ic, " invasive_range_conflict, ", n_hb, " high_burial_specialist, ", n_bl, " blocked_proposal_target, ", n_cl, " cleared_proposal_target (complete = ", provenance_audit(g_mat).complete, ").")
println("  ammophila_arenaria --invasive_range_conflict--> us_pacific_nw:         ", p_ic.grade)
println("  ammophila_arenaria --high_burial_specialist--> foredune:               ", p_hb.grade)
println("  pacific_nw_clonal_release --blocked_proposal_target--> us_pacific_nw:  ", p_bl.grade, " (gap_class = ", p_bl.gap_class, ")")
```

    High-burial dune engineers (>= 50 cm/yr): [("Marram Grass", :foredune), ("Marram Grass", :yellow_dune), ("Lyme Grass", :foredune), ("Lyme Grass", :yellow_dune)]
    High-spread invasive-range conflicts (clonal >= 1 m/yr): 5
    TA5 BLOCKED proposals: [(:nz_dune_stabilisation, :new_zealand), (:pacific_nw_clonal_release, :us_pacific_nw)]
    TA5 CLEARED native-range proposals: [(:north_sea_burial_trial, :north_sea_europe), (:uk_foredune_adaptation, :uk_atlantic)]

    Proof tree for TA5 block on US Pacific NW clonal marram proposal:
    proposal_ta5_blocked(pacific_nw_clonal_release, ammophila_arenaria, us_pacific_nw) [rule 2]
      proposes_species(pacific_nw_clonal_release, ammophila_arenaria) [EDB]
      targets_jurisdiction(pacific_nw_clonal_release, us_pacific_nw) [EDB]
      invasive_in(ammophila_arenaria, us_pacific_nw) [EDB]
      enhances_clonal_spread(pacific_nw_clonal_release, true) [EDB]
    Proof tree for TA5 clearance of UK Atlantic native-range trial:
    proposal_ta5_cleared(uk_foredune_adaptation, ammophila_arenaria, uk_atlantic) [rule 3]
      proposes_species(uk_foredune_adaptation, ammophila_arenaria) [EDB]
      targets_jurisdiction(uk_foredune_adaptation, uk_atlantic) [EDB]
      native_in(ammophila_arenaria, uk_atlantic) [EDB]

    Materialised edges: 5 invasive_range_conflict, 4 high_burial_specialist, 2 blocked_proposal_target, 2 cleared_proposal_target (complete = true).
      ammophila_arenaria --invasive_range_conflict--> us_pacific_nw:         empirical
      ammophila_arenaria --high_burial_specialist--> foredune:               meta_analysis
      pacific_nw_clonal_release --blocked_proposal_target--> us_pacific_nw:  knowledge_gap (gap_class = governance_value_frame)

Three-tier weakest-premise provenance propagation again preserves
epistemic discipline: biogeographic invasive-range conflicts stay
`:empirical`, phytosociological foredune specialists inherit
`:meta_analysis`, and proposal-level governance decisions inherit
`:knowledge_gap` (`gap_class = :governance_value_frame`) so synthetic
test scenarios can never be confused with statutory regulatory
approvals.

``` julia
pl_ents = entities(g_mr; kind = :DunePlant)
inv_flag(e) = !isempty(neighbors(g_mr, e.id, :invasive_in))

p1 = Plots.plot(;
    xlims = (-0.15, 3.05),
    ylims = (0.0, 122.0),
    yticks = 0:25:100,
    xlabel = "Clonal spread rate (m/yr)",
    ylabel = "Vertical sand-burial tolerance (cm/yr)",
    title = "TRY/LEDA Coastal Trait Trade-Off",
    legend = :top,
    legend_columns = 2,
)
Plots.hline!(p1, [50.0]; linestyle = :dash, color = "#0072B2", linewidth = 1, label = false)
Plots.vline!(p1, [1.0]; linestyle = :dot, color = "#D55E00", linewidth = 1, label = false)
Plots.annotate!(p1, 2.95, 54.0, Plots.text("High-burial threshold", 8, :right, "#0072B2"))

for (flag, lbl, col, mk) in [(true, "Invasive (GISD)", "#D55E00", :circle), (false, "Native only", "#009E73", :diamond)]
    sub = [e for e in pl_ents if inv_flag(e) == flag]
    xs = [Float64(e.properties[:clonal_spread_m_yr]) for e in sub]
    ys = [Float64(e.properties[:burial_tolerance_cm_yr]) for e in sub]
    Plots.scatter!(p1, xs, ys; color = col, marker = mk, markersize = 7, markerstrokewidth = 1, label = lbl)
end
pl_offsets = Dict(
    :ammophila_arenaria => ("A. arenaria", -0.10, -7.5, :right),
    :leymus_arenarius => ("L. arenarius", 0.08, 4.5, :left),
    :elytrigia_juncea => ("E. juncea", 0.08, -4.5, :left),
    :carex_arenaria => ("C. arenaria", 0.08, 2.0, :left),
    :cakile_maritima => ("C. maritima", 0.08, 3.5, :left),
    :festuca_rubra => ("F. rubra", 0.08, -4.0, :left),
)
for e in pl_ents
    txt, dx, dy, al = pl_offsets[e.id]
    Plots.annotate!(
        p1,
        Float64(e.properties[:clonal_spread_m_yr]) + dx,
        Float64(e.properties[:burial_tolerance_cm_yr]) + dy,
        Plots.text(txt, 8, al, "#1A202C"),
    )
end

pl_rev = reverse(plants_sorted)
yr = collect(1:length(pl_rev))
r_lbls = [e.label for e in pl_rev]
n_nat = [Float64(length(neighbors(g_mr, e.id, :native_in))) for e in pl_rev]
n_inv = [Float64(length(neighbors(g_mr, e.id, :invasive_in))) for e in pl_rev]

p2 = Plots.bar(
    yr .+ 0.18,
    n_nat;
    orientation = :h,
    bar_width = 0.34,
    color = "#0072B2",
    alpha = 0.90,
    label = "Native regions",
    yticks = (yr, r_lbls),
    ylims = (0.3, length(yr) + 1.55),
    xlims = (0.0, 4.0),
    xticks = 0:1:3,
    xlabel = "Jurisdiction count in KG (IUCN GISD)",
    title = "Native vs. Invasive Biogeographic Range",
    legend = :top,
    legend_columns = 2,
)
nz_inv = findall(>(0.0), n_inv)
Plots.bar!(
    p2,
    yr[nz_inv] .- 0.18,
    n_inv[nz_inv];
    orientation = :h,
    bar_width = 0.34,
    color = "#D55E00",
    alpha = 0.90,
    label = "Invasive regions",
)
for (idx, (vn, vi)) in enumerate(zip(n_nat, n_inv))
    Plots.annotate!(p2, vn + 0.08, idx + 0.18, Plots.text("$(Int(vn))", 8, :left, "#1A202C"))
    if vi > 0
        Plots.annotate!(p2, vi + 0.08, idx - 0.18, Plots.text("$(Int(vi))", 8, :left, "#D55E00"))
    end
end

fig_mr1 = Plots.plot(
    p1,
    p2;
    layout = (1, 2),
    size = (980, 440),
    left_margin = 10Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig_mr1)
```

<div id="fig-marram-traits-and-ranges">

![](10_marram_dune_and_biosafety_kg_files/figure-commonmark/fig-marram-traits-and-ranges-output-1.png)

Figure 2: Left: TRY v5 / LEDA Traitbase vertical sand-burial capacity
vs. lateral clonal spread across six UK coastal dune plants, showing why
*Ammophila arenaria* (100 cm/yr burial, 2.5 m/yr spread) sits in an
extreme engineering-and-invasion corner. Right: IUCN GISD / sPlotOpen
native European vs. invasive overseas jurisdiction counts per species,
highlighting why clonal-spread enhancements trigger TA5 geographic
containment gates outside Europe.

</div>

## 3. Exact ProbLog Coastal Protection vs. TA5 Biosafety Trade-Off & Conditional VOI

We evaluate `marram_dune_problog()` across three operational regimes —
`:unmanaged`, `:adapted_uncontained`, and `:adapted_contained` — and
wire them into `DecisionAnalysis.jl` under a hard 5% TA5 off-range
invasion guardrail (`P(off_range_invasion_risk) <= 1/20`), paired with a
storm-surge frequency sensitivity sweep (`p_surge ∈ [0.10, 0.80]`).

All probabilities, action costs (`0`, `12`, `18` illustrative units —
where enforcing TA5 quarantine/containment costs 6 additional units),
utility weights (`100` for `coastal_flood_protection`), EVPI, EVSI, and
the guardrail shadow cost below are strictly **conditional on this
propositional model and illustrative parameterisation**.

``` julia
mr_prog = marram_dune_problog()
mr_actions = [
    :unmanaged => ["burial_adapted_marram" => false, "ta5_containment_guardrail" => true],
    :adapted_uncontained => ["burial_adapted_marram" => true, "ta5_containment_guardrail" => false],
    :adapted_contained => ["burial_adapted_marram" => true, "ta5_containment_guardrail" => true],
]
mr_cmp = compare_policy_scenarios(mr_prog, mr_actions; exact = true)

md_table(
    ["Coastal Dune Policy Regime", "P(Foredune Integrity)", "P(Flood Protection)", "P(Off-Range Invasion Risk)"],
    [
        [
            act,
            mr_cmp[act, "foredune_integrity"],
            mr_cmp[act, "coastal_flood_protection"],
            mr_cmp[act, "off_range_invasion_risk"],
        ] for (act, _) in mr_actions
    ];
    digits = 4,
)
```

| Coastal Dune Policy Regime | P(Foredune Integrity) | P(Flood Protection) | P(Off-Range Invasion Risk) |
|:---|---:|---:|---:|
| `:unmanaged` | 31/50 (0.62) | 161/250 (0.644) | 0/1 (0.0) |
| `:adapted_uncontained` | 173/200 (0.865) | 437/500 (0.874) | 3/10 (0.3) |
| `:adapted_contained` | 173/200 (0.865) | 437/500 (0.874) | 1/50 (0.02) |

``` julia
dp_mr = kg_decision_problem(
    mr_prog,
    mr_actions,
    ["coastal_flood_protection" => 100];
    exact = true,
    states = ["extreme_storm_surge"],
    action_costs = [:unmanaged => 0, :adapted_uncontained => 12, :adapted_contained => 18],
    baseline = :unmanaged,
)
res_mr_meu = decide(dp_mr, MaxExpectedUtility())
v_mr_evpi = evpi(dp_mr)
exp_mr = Experiment(
    Rational{BigInt}[4 // 5 1 // 5; 1 // 5 4 // 5];
    signals = [:forecast_extreme_surge, :forecast_moderate_winter],
    states = dp_mr.payoff.states,
)
v_mr_evsi = evsi(dp_mr, exp_mr)

dp_mr_inv = kg_decision_problem(
    mr_prog,
    mr_actions,
    ["off_range_invasion_risk" => -1];
    exact = true,
    states = ["extreme_storm_surge"],
)
gr_ta5 = ChanceGuardrail(:ta5_invasion_cap, dp_mr_inv.payoff, -1 // 20, 1 // 1)
aud_mr = guardrail_audit(dp_mr, [gr_ta5])

md_table(
    ["Conditional Decision Quantity (Illustrative Priors)", "Exact Value"],
    [
        ["Unconstrained MEU policy (ignores invasion cap)", first_choice(res_mr_meu)],
        ["Exact EVPI (resolve extreme storm-surge state)", v_mr_evpi],
        ["Exact EVSI (80%-accurate winter surge forecast)", v_mr_evsi],
        ["TA5 guardrail-compliant policy (`P(invasion) <= 0.05`)", aud_mr.pure_action],
        ["TA5 containment guardrail shadow cost (illustrative units)", aud_mr.shadow_cost_pure],
    ],
)
```

| Conditional Decision Quantity (Illustrative Priors) | Exact Value |
|:---|---:|
| Unconstrained MEU policy (ignores invasion cap) | `:adapted_uncontained` |
| Exact EVPI (resolve extreme storm-surge state) | 6/5 (1.2) |
| Exact EVSI (80%-accurate winter surge forecast) | 0/1 (0.0) |
| TA5 guardrail-compliant policy (`P(invasion) <= 0.05`) | `:adapted_contained` |
| TA5 containment guardrail shadow cost (illustrative units) | 6/1 (6.0) |

Notice the sharp governance lesson exposed by exact guardrail auditing:
unconstrained expected-utility maximisation selects
`:adapted_uncontained` purely to save 6 illustrative containment budget
units whilst accepting a 30% off-range invasion risk; imposing the hard
5% TA5 `ChanceGuardrail` automatically rejects `:adapted_uncontained`,
selects `:adapted_contained` (retaining identical coastal flood
protection of `437/500 = 0.8740` with only `1/50 = 0.0200` residual
invasion risk), and quantifies the exact containment shadow cost (`6`
units).

Now sweep `extreme_storm_surge` probability across
`p_surge ∈ [0.10, 0.80]`:

``` julia
function marram_surge_sweep_problog(r_surge::Rational{BigInt})
    return ProbLog.parse_problog(
        """
        $(numerator(r_surge))/$(denominator(r_surge))::extreme_storm_surge.
        1/2::sea_level_rise.
        1/5::burial_adapted_marram.
        4/5::ta5_containment_guardrail.

        1/5::foredune_integrity :- extreme_storm_surge, sea_level_rise, \\+burial_adapted_marram.
        7/10::foredune_integrity :- extreme_storm_surge, sea_level_rise, burial_adapted_marram.
        1/2::foredune_integrity :- extreme_storm_surge, \\+sea_level_rise, \\+burial_adapted_marram.
        17/20::foredune_integrity :- extreme_storm_surge, \\+sea_level_rise, burial_adapted_marram.
        7/10::foredune_integrity :- \\+extreme_storm_surge, sea_level_rise, \\+burial_adapted_marram.
        9/10::foredune_integrity :- \\+extreme_storm_surge, sea_level_rise, burial_adapted_marram.
        9/10::foredune_integrity :- \\+extreme_storm_surge, \\+sea_level_rise, \\+burial_adapted_marram.
        19/20::foredune_integrity :- \\+extreme_storm_surge, \\+sea_level_rise, burial_adapted_marram.

        coastal_flood_protection :- foredune_integrity.
        1/5::coastal_flood_protection :- \\+foredune_integrity, \\+extreme_storm_surge.

        3/10::off_range_invasion_risk :- burial_adapted_marram, \\+ta5_containment_guardrail.
        1/50::off_range_invasion_risk :- burial_adapted_marram, ta5_containment_guardrail.
        1/100::off_range_invasion_risk :- \\+burial_adapted_marram, \\+ta5_containment_guardrail.

        query(coastal_flood_protection).
        query(foredune_integrity).
        """,
    )
end

surge_grid = Rational{BigInt}[1 // 10, 1 // 5, 3 // 10, 2 // 5, 1 // 2, 3 // 5, 7 // 10, 4 // 5]
fp_unm = Float64[]
fp_adp = Float64[]
fi_unm = Float64[]
fi_adp = Float64[]

for r in surge_grid
    sw = compare_policy_scenarios(marram_surge_sweep_problog(r), mr_actions; exact = true)
    push!(fp_unm, Float64(sw[:unmanaged, "coastal_flood_protection"]))
    push!(fp_adp, Float64(sw[:adapted_contained, "coastal_flood_protection"]))
    push!(fi_unm, Float64(sw[:unmanaged, "foredune_integrity"]))
    push!(fi_adp, Float64(sw[:adapted_contained, "foredune_integrity"]))
end
```

``` julia
mr_lbls = ["Unmanaged\nForedune", "Adapted\n(Uncontained)", "Adapted +\nTA5 Guardrail"]
mr_syms = [:unmanaged, :adapted_uncontained, :adapted_contained]
xm = collect(1:3)
v_fld = [Float64(mr_cmp[a, "coastal_flood_protection"]) for a in mr_syms]
v_inv = [Float64(mr_cmp[a, "off_range_invasion_risk"]) for a in mr_syms]

q1 = Plots.bar(
    xm .- 0.18,
    v_fld;
    bar_width = 0.34,
    color = "#0072B2",
    label = "Flood prot.",
    xticks = (xm, mr_lbls),
    xlims = (0.4, 3.85),
    yticks = 0.0:0.25:1.0,
    ylims = (0.0, 1.20),
    ylabel = "Exact ProbLog probability",
    title = "Baseline Marram Regimes & 5% TA5 Cap",
    legend = :top,
    legend_columns = 2,
)
Plots.bar!(q1, xm .+ 0.18, v_inv; bar_width = 0.34, color = "#D55E00", alpha = 0.90, label = "Invasion risk")
Plots.hline!(q1, [0.05]; linestyle = :dash, color = "#D55E00", linewidth = 1, label = false)
Plots.annotate!(q1, 3.04, 0.10, Plots.text("5% TA5 cap", 8, :left, "#D55E00"))

x_sg = Float64.(surge_grid)
q2 = Plots.plot(
    x_sg,
    fp_adp;
    color = "#0072B2",
    marker = :circle,
    markersize = 4,
    linewidth = 2,
    label = "Flood (adapted)",
    xlabel = "Extreme storm-surge probability",
    ylabel = "Exact ProbLog probability",
    title = "Sensitivity to Storm-Surge Frequency",
    xlims = (0.08, 0.82),
    yticks = 0.4:0.1:1.0,
    ylims = (0.38, 1.14),
    legend = :top,
    legend_columns = 2,
)
Plots.plot!(q2, x_sg, fi_adp; color = "#009E73", linestyle = :dash, marker = :diamond, markersize = 4, linewidth = 2, label = "Integrity (adapted)")
Plots.plot!(q2, x_sg, fp_unm; color = "#E69F00", marker = :utriangle, markersize = 4, linewidth = 2, label = "Flood (unmanaged)")
Plots.plot!(q2, x_sg, fi_unm; color = "#D55E00", linestyle = :dash, linewidth = 2, label = "Integrity (unmanaged)")
Plots.vline!(q2, [0.40]; linestyle = :dashdot, color = "#64748B", linewidth = 1, label = false)
Plots.annotate!(q2, 0.42, 0.44, Plots.text("Baseline (0.40)", 8, :left, "#475569"))

fig_mr2 = Plots.plot(
    q1,
    q2;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 8Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig_mr2)
```

<div id="fig-marram-problog-ta5">

![](10_marram_dune_and_biosafety_kg_files/figure-commonmark/fig-marram-problog-ta5-output-1.png)

Figure 3: Left: exact ProbLog coastal flood protection vs. off-range
invasion risk across Marram grass regimes under baseline illustrative
priors (`p_surge = 0.40`), showing why `:adapted_uncontained` breaches
the 5% TA5 cap whilst `:adapted_contained` retains identical protection
safely. Right: sensitivity of `P(coastal_flood_protection)` and
`P(foredune_integrity)` across rising winter storm-surge frequencies
(`p_surge ∈ [0.10, 0.80]`).

</div>

## 4. Per-Entry W3C PROV-O Export

Every dune plant, ENVO zone, IUCN GISD jurisdiction, synthetic TA5
governance proposal, and `EvidenceLedger` DOI exports directly to W3C
PROV-O Turtle:

``` julia
prov_mr = export_prov_o(g_mr)
println("Marram Dune & TA5 PROV-O: ", length(split(prov_mr, '\n')), " lines (", length(prov_mr), " bytes)\n")

prov_lines = split(prov_mr, '\n')
for anchor in ["ekg:ammophila_arenaria a prov:Entity", "ekg:pacific_nw_clonal_release a prov:Entity"]
    idx = findfirst(l -> startswith(l, anchor), prov_lines)
    if idx !== nothing
        println("Per-entry PROV-O excerpt (", anchor, "):")
        for line in prov_lines[idx:min(idx + 12, length(prov_lines))]
            println("  ", line)
        end
    end
end
```

    Marram Dune & TA5 PROV-O: 1691 lines (81833 bytes)

    Per-entry PROV-O excerpt (ekg:ammophila_arenaria a prov:Entity):
      ekg:ammophila_arenaria a prov:Entity ;
          rdfs:label "Marram Grass" ;
          prov:wasDerivedFrom ekg:prov_entity_ammophila_arenaria ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:citationKey "KattgeEtAl2020" ;
          eco:doi "10.1111/gcb.14904" ;
          eco:source "TRY v5, LEDA Traitbase & PLANTATT (Kattge et al. 2020; Kleyer et al. 2008)" ;
          eco:note "Curated coastal dune plant burial tolerance, salinity, clonal spread, and SLA traits" .
      
      ekg:prov_entity_ammophila_arenaria a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
    Per-entry PROV-O excerpt (ekg:pacific_nw_clonal_release a prov:Entity):
      ekg:pacific_nw_clonal_release a prov:Entity ;
          rdfs:label "US Pacific NW Clonal Marram Proposal" ;
          prov:wasDerivedFrom ekg:prov_entity_pacific_nw_clonal_release ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:gapClass "governance_value_frame" ;
          eco:citationKey "IllustrativeTA5Governance" ;
          eco:source "Hypothetical TA5 deployment governance test proposals" ;
          eco:note "Illustrative synthetic deployment proposal used to test TA5 geographic containment guardrails; not an authorised release" .
      
      ekg:prov_entity_pacific_nw_clonal_release a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "epistemic" ;

## 5. Limitations of This Model Class & Open-Set Multi-Model Triangulation

While `marram_dune_kg()` unites TRY v5, LEDA Traitbase, sPlotOpen, ENVO,
IUCN GISD containment logic, and exact TA5 `ChanceGuardrail` auditing, a
static typed graph and propositional ProbLog program omit physical,
genetic, and institutional processes essential for real coastal-dune
engineering or biosecurity regulation:

- **Wave-runup and aeolian sediment-transport physics:** foredune
  vertical accretion, scarping, and overwash depend on wave energy
  spectra, wind shear velocity, sand grain size, fetch geometry, and
  vegetation stem-drag hydrodynamics — not a binary `foredune_integrity`
  indicator.
- **Storm-surge extreme-value distributions and recovery intervals:**
  coastal resilience hinges on return-period surge tails, joint
  tide–surge extremes, and whether successive winter storms strike
  faster than rhizomatous foredunes can rebuild.
- **Spatial rhizome expansion, rafting, and seed-dispersal kernels:**
  marine rafting of viable rhizome fragments and long-distance seed
  transport along coastlines govern both local recolonisation and
  transboundary invasion pathways.
- **Introgression and hybridisation genetics:** *Ammophila arenaria*
  hybridises with *Calamagrostis epigejos* in Europe (*× Calammophila
  baltica*) and with introduced *A. breviligulata* in Pacific Northwest
  dunes; assessing gene flow from adapted genotypes requires
  quantitative-genetic and reproductive-barrier modelling.
- **Contested multi-stakeholder coastal governance values:** balancing
  hard vs. soft coastal flood defence, mobile-dune biodiversity (which
  can decline when dunes become over-stabilised), and strict
  international quarantine involves contested ecological and social
  priorities (Newman and Peres-Neto 2026).

Accordingly, `marram_dune_kg()` should serve strictly as an **auditable
biogeographic screening and TA5 containment-gate layer**, triangulated
within an open-set multi-model workflow across complementary
`ecorecipes` packages:

- `LandscapeDisturbance.jl` for spatially explicit dune-ridge
  disturbance, overwash, and lateral vegetation expansion;
- `MatrixProjectionModels.jl` for stage-structured clonal plant
  demography and post-storm recovery trajectories;
- `QTLSim.jl` and `AssistedAdaptationDesign.jl` for polygenic
  burial-adaptation genetics, gene-flow containment, and staged
  field-trial design;
- `DecisionAnalysis.jl` and `AdaptiveManagement.jl` for multi-criteria
  coastal risk governance, sequential storm-monitoring updates, and
  pre-registered containment triggers; and
- `EcologicalSensitivity.jl` for global sensitivity analysis across
  uncalibrated surge, accretion, and quarantine-breach probabilities.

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

<div id="ref-KattgeEtAl2020" class="csl-entry">

Kattge, Jens, Gerhard Bönisch, Sandra Díaz, et al. 2020. “TRY Plant
Trait Database – Enhanced Coverage and Open Access.” *Global Change
Biology* 26 (1): 119–88. <https://doi.org/10.1111/gcb.14904>.

</div>

<div id="ref-KleyerEtAl2008" class="csl-entry">

Kleyer, M., R. M. Bekker, I. C. Knevel, et al. 2008. “The LEDA
Traitbase: A Database of Life-History Traits of the Northwest European
Flora.” *Journal of Ecology* 96 (6): 1266–74.
<https://doi.org/10.1111/j.1365-2745.2008.01430.x>.

</div>

<div id="ref-NewmanPeresNeto2026" class="csl-entry">

Newman, Erica A., and Pedro R. Peres-Neto. 2026. “Essentially Contested
Concepts in Ecology.” *Ecological Monographs*, ahead of print.
<https://doi.org/10.1002/ecm.70098>.

</div>

<div id="ref-SabatiniEtAl2021" class="csl-entry">

Sabatini, Francesco Maria, Jonathan Lenoir, Tarek Hattab, et al. 2021.
“<span class="nocase">sPlotOpen</span> – an Environmentally Balanced,
Open-Access, Global Dataset of Vegetation Plots.” *Global Ecology and
Biogeography* 30 (9): 1740–64. <https://doi.org/10.1111/geb.13346>.

</div>

</div>
