# ARIA TA1 Trees, Peatland & Coastal Dune Knowledge Graphs: RNAi Off-Target Audits, FLOR-ID Dynamics, and TA5 Biosafety
Simon Frost

- [1. UK Oak Woodland RNAi Off-Target Audit & IMPULSA Priming
  VOI](#1-uk-oak-woodland-rnai-off-target-audit--impulsa-priming-voi)
- [2. FLOR-ID Reversible Flowering Dynamics & Kew SPEED Seed
  Priming](#2-flor-id-reversible-flowering-dynamics--kew-speed-seed-priming)
- [3. FutureMoss Peatland Trait Screening & Marram Grass TA5 Biosafety
  Guardrails](#3-futuremoss-peatland-trait-screening--marram-grass-ta5-biosafety-guardrails)

This vignette showcases four ARIA TA1 plant and habitat knowledge graphs
in `EcologicalKnowledgeGraphs.jl` `v0.1.1`, uniting structured
ecological databases with stratified `Datalog` biosafety auditing, live
`LogicalEcologicalNetworks` gene-regulatory ODE attractors, and exact
`ProbLog` + `DecisionAnalysis` VOI and guardrails:

1.  **UK Oak Woodland, Immunity & RNAi Off-Target KG** (*IMPULSA*,
    *Cardiff RNAi*, *Syntato*): integrating **OakEcol** (Mitchell et al.
    2019), **PHI-base** (Urban et al. 2025), and **FungalTraits** (Põlme
    et al. 2020) to flag off-target dsRNA homology in beneficial oak
    ectomycorrhizae;
2.  **Tree Flowering-Time Regulatory Network & Seed-Priming KG**
    (*Rothamsted Flowering Time* & *Kew SPEED*): compiling the 9-gene
    **FLOR-ID** / **KnetMiner** regulatory network (Bouché et al. 2016;
    Hassani-Pak et al. 2021) directly to `LogicalEcologicalNetworks`
    Boolean attractors and continuous `HillCube` ODEs alongside
    **Kew/SER SID** recalcitrant vs. orthodox seed-priming
    probabilities;
3.  **FutureMoss Peatland *Sphagnum* Drought & Carbon KG**
    (*FutureMoss*): combining **BRYOATT**, **Bengtsson et al.**
    functional traits, and **ENVO** (Buttigieg et al. 2013) to screen
    drought-resilient, decay-resistant donor bog mosses;
4.  **Marram Grass Coastal Dune & TA5 Biosafety KG** (*Sheffield Marram
    Grass* & TA5): combining **TRY v5** (Kattge et al. 2020), **LEDA**
    (Kleyer et al. 2008), **sPlotOpen** (Sabatini et al. 2021), and
    **IUCN GISD** native vs. invasive ranges to enforce hard TA5
    geographic containment guardrails.

## 1. UK Oak Woodland RNAi Off-Target Audit & IMPULSA Priming VOI

``` julia
using Datalog: Datalog
using DecisionAnalysis: ChanceGuardrail, Experiment, MaxExpectedUtility, decide, evpi,
    evsi, first_choice, guardrail_audit
using EcologicalKnowledgeGraphs
using LogicalEcologicalNetworks: final_abundance, fixed_points, hill_cube,
    simulate_realization, species_trajectory
using ProbLog: ProbLog

g_oak, vs_oak = oak_woodland_kg()
println("Oak Woodland KG conforms to ValidationSchema: ", validate_graph(g_oak, vs_oak).conforms)

dl_oak = reason_datalog(g_oak, oak_rnai_safety_rules(); track_provenance = true)
off_risks = sort(collect(Datalog.facts(dl_oak, :rnai_offtarget_risk)); by = string)
safe_tgts = sort(collect(Datalog.facts(dl_oak, :rnai_safe_target)); by = string)
prio_sp = sort([t[1] for t in Datalog.facts(dl_oak, :priority_oak_conservation)])
hot_sites = sort([t[1] for t in Datalog.facts(dl_oak, :high_risk_woodland)])

println("Flagged RNAi off-target ectomycorrhizal links: ", length(off_risks))
for t in off_risks
    println("  - ", t[1], " -> ", t[2], " (ortholog in ", entity(g_oak, t[3]).label, ")")
end
println("Clean pathogen-specific RNAi targets: ", [t[2] for t in safe_tgts])
println("Uncovered threatened obligate oak specialists: ", [entity(g_oak, s).label for s in prio_sp])
println("Drought x AOD high-risk woodlands: ", [entity(g_oak, s).label for s in hot_sites])

println("\nProof tree for CHS1 off-target risk in Cenococcum geophilum:")
println(
    explain_derivation(
        dl_oak,
        :rnai_offtarget_risk,
        :rnai_effector_spray,
        :phi_chitin_synthase_chs1,
        :cenococcum_geophilum,
    ),
)
```

    Oak Woodland KG conforms to ValidationSchema: true
    Flagged RNAi off-target ectomycorrhizal links: 4
      - rnai_effector_spray -> phi_chitin_synthase_chs1 (ortholog in Black Ectomycorrhiza)
      - rnai_effector_spray -> phi_chitin_synthase_chs1 (ortholog in Ochre Brittlegill)
      - rnai_effector_spray -> phi_mapk_pmk1 (ortholog in The Blusher)
      - rnai_effector_spray -> phi_mapk_pmk1 (ortholog in Amethyst Deceiver)
    Clean pathogen-specific RNAi targets: [:phi_csep_effector]
    Uncovered threatened obligate oak specialists: ["Invasive Oak Lichen", "Dark Crimson Underwing", "Variable Chafer"]
    Drought x AOD high-risk woodlands: ["Alice Holt Forest", "New Forest Ancient Oakwoods", "Sherwood Forest NNR"]

    Proof tree for CHS1 off-target risk in Cenococcum geophilum:
    rnai_offtarget_risk(rnai_effector_spray, phi_chitin_synthase_chs1, cenococcum_geophilum) [rule 1]
      targets_gene_family(rnai_effector_spray, phi_chitin_synthase_chs1) [EDB]
      has_ortholog(cenococcum_geophilum, phi_chitin_synthase_chs1) [EDB]
      fungal_guild(cenococcum_geophilum, ectomycorrhizal) [EDB]

Compare `impulsa_primedmax`, `rnai_spray`, and `no_intervention` in
exact `Rational{BigInt}` `ProbLog` (`oak_impulsa_problog()`) and audit a
5% ceiling on `offtarget_symbiont_loss` via
`DecisionAnalysis.ChanceGuardrail`:

``` julia
oak_prog = oak_impulsa_problog()
oak_actions = [
    :no_intervention => ["impulsa_primedmax" => false, "rnai_spray" => false],
    :rnai_spray => ["impulsa_primedmax" => false, "rnai_spray" => true],
    :impulsa_primedmax => ["impulsa_primedmax" => true, "rnai_spray" => false],
]
oak_cmp = compare_policy_scenarios(oak_prog, oak_actions; exact = true)

dp_oak = kg_decision_problem(
    oak_prog,
    oak_actions,
    ["oak_canopy_healthy" => 100, "aod_decline" => -40, "offtarget_symbiont_loss" => -30];
    exact = true,
    states = ["summer_drought"],
    action_costs = [:no_intervention => 0, :rnai_spray => 22, :impulsa_primedmax => 60],
    baseline = :no_intervention,
)
v_oak_evpi = evpi(dp_oak)
exp_oak = Experiment(
    Rational{BigInt}[4 // 5 1 // 5; 1 // 5 4 // 5];
    signals = [:forecast_drought, :forecast_normal],
    states = dp_oak.payoff.states,
)
v_oak_evsi = evsi(dp_oak, exp_oak)
dp_oak_off = kg_decision_problem(
    oak_prog,
    oak_actions,
    ["offtarget_symbiont_loss" => -1];
    exact = true,
    states = ["summer_drought"],
)
gr_ecm = ChanceGuardrail(:ecm_safety_cap, dp_oak_off.payoff, -1 // 20, 1 // 1)
aud_oak = guardrail_audit(dp_oak, [gr_ecm])
println(
    "Oak EVPI = ", fmt(v_oak_evpi; digits = 3),
    " | EVSI (80% drought forecast) = ", fmt(v_oak_evsi; digits = 3),
    " | ECM-safe policy = ", aud_oak.pure_action,
)

md_table(
    ["Oak Policy", "P(Mildew)", "P(AOD Decline)", "P(ECM Off-Target)", "P(Canopy Healthy)"],
    [
        [
            act,
            oak_cmp[act, "mildew_outbreak"],
            oak_cmp[act, "aod_decline"],
            oak_cmp[act, "offtarget_symbiont_loss"],
            oak_cmp[act, "oak_canopy_healthy"],
        ] for (act, _) in oak_actions
    ];
    digits = 4,
)
```

    Oak EVPI = 11847/2000 (5.924) | EVSI (80% drought forecast) = 24617/10000 (2.462) | ECM-safe policy = impulsa_primedmax

| Oak Policy | P(Mildew) | P(AOD Decline) | P(ECM Off-Target) | P(Canopy Healthy) |
|:---|---:|---:|---:|---:|
| `:no_intervention` | 14/25 (0.56) | 63/500 (0.126) | 0/1 (0.0) | 4807/12500 (0.3846) |
| `:rnai_spray` | 7/40 (0.175) | 102/625 (0.1632) | 3/20 (0.15) | 31053/50000 (0.6211) |
| `:impulsa_primedmax` | 7/50 (0.14) | 39/1000 (0.039) | 0/1 (0.0) | 961/1000 (0.961) |

## 2. FLOR-ID Reversible Flowering Dynamics & Kew SPEED Seed Priming

`flowering_regulatory_bbnet()` encodes the 9-gene **FLOR-ID** network
(`CO`, `FRI`, `FLC`, `SVP`, `FT`, `TFL1`, `SOC1`, `LFY`, `AP1`) directly
as a signed `BBNetModel`. Compiling it via `to_boolean_network` and
`hill_cube` yields discrete vegetative vs. floral attractors and
continuous gene-expression trajectories under photoperiod induction
(`CO` high, vernalisation repressors `FLC`/`FRI`/`SVP` low), while
`seed_priming_problog()` quantifies Kew SPEED drought-priming gains for
recalcitrant UK tree seeds such as oak acorns.

``` julia
g_fl, vs_fl = flowering_and_seed_kg()
fl_bb = flowering_regulatory_bbnet()
fl_bn = to_boolean_network(fl_bb)
fl_fps = fixed_points(fl_bn)
fl_hc = hill_cube(fl_bn; n = 4.0, k = 0.5)

u0_induce = Float64[id === :co ? 0.95 : (id in (:fri, :flc, :svp) ? 0.05 : 0.45) for id in fl_bb.node_ids]
traj_floral = simulate_realization(fl_hc, u0_induce, (0.0, 12.0))

sp_prog = seed_priming_problog()
sp_cmp = compare_policy_scenarios(
    sp_prog,
    [
        :recalc_unprimed_drought => (
            interventions = ["speed_priming" => false],
            evidence = ["recalcitrant_seed" => true, "spring_drought" => true],
        ),
        :recalc_primed_drought => (
            interventions = ["speed_priming" => true],
            evidence = ["recalcitrant_seed" => true, "spring_drought" => true],
        ),
        :ortho_primed_drought => (
            interventions = ["speed_priming" => true],
            evidence = ["recalcitrant_seed" => false, "spring_drought" => true],
        ),
    ];
    exact = true,
)

println("Flowering & Seed KG valid: ", validate_graph(g_fl, vs_fl).conforms)
println("FLOR-ID Boolean fixed points found: ", length(fl_fps))
println("Final floral identity activity under CO induction: AP1 = ", round(final_abundance(traj_floral, :ap1); digits = 3), ", LFY = ", round(final_abundance(traj_floral, :lfy); digits = 3), ", TFL1 = ", round(final_abundance(traj_floral, :tfl1); digits = 3))

md_table(
    ["Kew SPEED Seed Scenario (Spring Drought)", "P(Storage Loss)", "P(Drought Mortality)", "P(Seedling Established)"],
    [
        [
            lbl,
            sp_cmp[sym, "storage_viability_loss"],
            sp_cmp[sym, "drought_mortality"],
            sp_cmp[sym, "seedling_established"],
        ] for (sym, lbl) in [
            (:recalc_unprimed_drought, "Recalcitrant acorn — Unprimed"),
            (:recalc_primed_drought, "Recalcitrant acorn — SPEED Primed"),
            (:ortho_primed_drought, "Orthodox seed — SPEED Primed"),
        ]
    ];
    digits = 4,
)
```

    Flowering & Seed KG valid: true
    FLOR-ID Boolean fixed points found: 16
    Final floral identity activity under CO induction: AP1 = 1.0, LFY = 1.0, TFL1 = 0.0

| Kew SPEED Seed Scenario (Spring Drought) | P(Storage Loss) | P(Drought Mortality) | P(Seedling Established) |
|:---|---:|---:|---:|
| Recalcitrant acorn — Unprimed | 1/4 (0.25) | 9/16 (0.5625) | 3/16 (0.1875) |
| Recalcitrant acorn — SPEED Primed | 1/10 (0.1) | 27/100 (0.27) | 63/100 (0.63) |
| Orthodox seed — SPEED Primed | 1/20 (0.05) | 57/200 (0.285) | 133/200 (0.665) |

``` julia
oak_lbls = ["No\nIntervention", "RNAi\nSpray", "IMPULSA\nprimedmax"]
oak_syms = [:no_intervention, :rnai_spray, :impulsa_primedmax]
xo = collect(1:3)
v_hlth = [Float64(oak_cmp[a, "oak_canopy_healthy"]) for a in oak_syms]
v_aod = [Float64(oak_cmp[a, "aod_decline"]) for a in oak_syms]
v_ecm = [Float64(oak_cmp[a, "offtarget_symbiont_loss"]) for a in oak_syms]

q1 = Plots.bar(
    xo .- 0.24,
    v_hlth;
    bar_width = 0.22,
    color = "#2E8B57",
    label = "Healthy",
    xticks = (xo, oak_lbls),
    xlims = (0.4, 3.6),
    ylims = (0.0, 1.16),
    ylabel = "Exact ProbLog probability",
    title = "Oak Policies (EVPI = $(round(Float64(v_oak_evpi); digits = 2)), EVSI = $(round(Float64(v_oak_evsi); digits = 2)))",
    legend = :top,
    legend_columns = 3,
)
Plots.bar!(q1, xo, v_aod; bar_width = 0.22, color = "#D97706", label = "AOD Decline")
Plots.bar!(q1, xo .+ 0.24, v_ecm; bar_width = 0.22, color = "#C0392B", label = "ECM Risk")

fl_focal = [
    (:ft, "FT (Florigen)", "#1F6AA5", :solid, 2.6),
    (:soc1, "SOC1 (Integrator)", "#2E8B57", :dash, 2.4),
    (:lfy, "LFY (Meristem)", "#8E44AD", :dashdot, 2.4),
    (:ap1, "AP1 (Floral Identity)", "#D97706", :solid, 2.6),
    (:tfl1, "TFL1 (Repressor)", "#C0392B", :dot, 3.0),
]
q2 = Plots.plot(;
    xlabel = "Regulatory time (t)",
    ylabel = "Normalized expression x(t)",
    title = "FLOR-ID HillCube Floral Transition",
    ylims = (-0.04, 1.10),
    legend = (0.50, 0.54),
)
for (sym, lbl, col, ls, lw) in fl_focal
    Plots.plot!(
        q2,
        traj_floral.t,
        species_trajectory(traj_floral, sym);
        label = lbl,
        color = col,
        linestyle = ls,
        linewidth = lw,
    )
end

fig1 = Plots.plot(
    q1,
    q2;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 8Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig1)
```

<div id="fig-oak-and-florid-dynamics">

![](05_ta1_trees_peatland_and_dune_kgs_files/figure-commonmark/fig-oak-and-florid-dynamics-output-1.png)

Figure 1: Left: exact ProbLog UK oak woodland outcomes comparing no
intervention, foliar RNAi spray, and IMPULSA immune priming
(`primedmax`), showing that RNAi introduces non-zero ectomycorrhizal
off-target loss eliminated by priming. Right:
`LogicalEcologicalNetworks` continuous `HillCube` ODE trajectory of the
9-gene FLOR-ID regulatory network under photoperiod induction (`CO`
high, `FLC/FRI/SVP` low).

</div>

## 3. FutureMoss Peatland Trait Screening & Marram Grass TA5 Biosafety Guardrails

Finally, we combine `futuremoss_peatland_kg()` (**BRYOATT** +
**Bengtsson et al.** *Sphagnum* drought-recovery and decay-resistance
screening) with `marram_dune_kg()` (**LEDA** / **TRY** vertical
sand-burial traits + **IUCN GISD** native vs. invasive jurisdictions) to
enforce automated **TA5 geographic containment guardrails** in both
`Datalog` and `DecisionAnalysis`.

``` julia
g_fm, vs_fm = futuremoss_peatland_kg()
dl_fm = reason_datalog(g_fm, futuremoss_screening_rules(); track_provenance = true)
fm_donors = sort([t[1] for t in Datalog.facts(dl_fm, :drought_resilient_donor)])
fm_vuln = sort([t[1] for t in Datalog.facts(dl_fm, :drought_vulnerable_moss)])

g_mr, vs_mr = marram_dune_kg()
dl_mr = reason_datalog(g_mr, marram_biosafety_rules(); track_provenance = true)
mr_blocked = sort(collect(Datalog.facts(dl_mr, :proposal_ta5_blocked)); by = string)
mr_cleared = sort(collect(Datalog.facts(dl_mr, :proposal_ta5_cleared)); by = string)

println("FutureMoss KG valid: ", validate_graph(g_fm, vs_fm).conforms, " | Resilient donors: ", fm_donors)
println("FutureMoss drought-vulnerable hollow species: ", fm_vuln)
println("Marram Dune KG valid: ", validate_graph(g_mr, vs_mr).conforms)
println("TA5 BLOCKED proposals: ", [(t[1], t[3]) for t in mr_blocked])
println("TA5 CLEARED proposals: ", [(t[1], t[3]) for t in mr_cleared])

println("\nProof tree for TA5 block on US Pacific NW clonal marram proposal:")
println(
    explain_derivation(
        dl_mr,
        :proposal_ta5_blocked,
        :pacific_nw_clonal_release,
        :ammophila_arenaria,
        :us_pacific_nw,
    ),
)
```

    FutureMoss KG valid: true | Resilient donors: [:sphagnum_austinii, :sphagnum_capillifolium, :sphagnum_fuscum, :sphagnum_medium]
    FutureMoss drought-vulnerable hollow species: [:sphagnum_cuspidatum, :sphagnum_fallax]
    Marram Dune KG valid: true
    TA5 BLOCKED proposals: [(:nz_dune_stabilisation, :new_zealand), (:pacific_nw_clonal_release, :us_pacific_nw)]
    TA5 CLEARED proposals: [(:north_sea_burial_trial, :north_sea_europe), (:uk_foredune_adaptation, :uk_atlantic)]

    Proof tree for TA5 block on US Pacific NW clonal marram proposal:
    proposal_ta5_blocked(pacific_nw_clonal_release, ammophila_arenaria, us_pacific_nw) [rule 2]
      proposes_species(pacific_nw_clonal_release, ammophila_arenaria) [EDB]
      targets_jurisdiction(pacific_nw_clonal_release, us_pacific_nw) [EDB]
      invasive_in(ammophila_arenaria, us_pacific_nw) [EDB]
      enhances_clonal_spread(pacific_nw_clonal_release, true) [EDB]

Now evaluate exact `ProbLog` carbon-sink persistence
(`futuremoss_drought_problog()`) and coastal flood protection under the
hard 5% TA5 off-range invasion-risk guardrail (`marram_dune_problog()` +
`DecisionAnalysis`):

``` julia
fm_prog = futuremoss_drought_problog()
fm_cmp = compare_policy_scenarios(
    fm_prog,
    [
        :drained => ["water_table_rewetting" => false, "drought_tolerant_sphagnum" => false],
        :rewet_only => ["water_table_rewetting" => true, "drought_tolerant_sphagnum" => false],
        :futuremoss_combined => ["water_table_rewetting" => true, "drought_tolerant_sphagnum" => true],
    ];
    exact = true,
)

mr_prog = marram_dune_problog()
mr_actions = [
    :unmanaged => ["burial_adapted_marram" => false, "ta5_containment_guardrail" => true],
    :adapted_uncontained => ["burial_adapted_marram" => true, "ta5_containment_guardrail" => false],
    :adapted_contained => ["burial_adapted_marram" => true, "ta5_containment_guardrail" => true],
]
mr_cmp = compare_policy_scenarios(mr_prog, mr_actions; exact = true)

dp_mr = kg_decision_problem(
    mr_prog,
    mr_actions,
    ["coastal_flood_protection" => 100];
    exact = true,
    states = ["extreme_storm_surge"],
    action_costs = [:unmanaged => 0, :adapted_uncontained => 12, :adapted_contained => 18],
    baseline = :unmanaged,
)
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
    ["System & Policy", "Primary Benefit Outcome", "Risk / Secondary Outcome"],
    [
        [
            "FutureMoss — Drained baseline",
            "Carbon sink: $(fmt(fm_cmp[:drained, "carbon_sink_persists"]; digits = 3))",
            "CH4 oxidation: $(fmt(fm_cmp[:drained, "methane_oxidation_active"]; digits = 3))",
        ],
        [
            "FutureMoss — Rewet + Drought Sphagnum",
            "Carbon sink: $(fmt(fm_cmp[:futuremoss_combined, "carbon_sink_persists"]; digits = 3))",
            "CH4 oxidation: $(fmt(fm_cmp[:futuremoss_combined, "methane_oxidation_active"]; digits = 3))",
        ],
        [
            "Marram — Adapted (Uncontained, MEU = $(first_choice(decide(dp_mr, MaxExpectedUtility()))))",
            "Flood prot.: $(fmt(mr_cmp[:adapted_uncontained, "coastal_flood_protection"]; digits = 3))",
            "Invasion risk: $(fmt(mr_cmp[:adapted_uncontained, "off_range_invasion_risk"]; digits = 3))",
        ],
        [
            "Marram — Adapted + TA5 Guardrail (Safe = $(aud_mr.pure_action), shadow cost = $(fmt(aud_mr.shadow_cost_pure; digits = 2)))",
            "Flood prot.: $(fmt(mr_cmp[:adapted_contained, "coastal_flood_protection"]; digits = 3))",
            "Invasion risk: $(fmt(mr_cmp[:adapted_contained, "off_range_invasion_risk"]; digits = 3))",
        ],
    ],
)
```

| System & Policy | Primary Benefit Outcome | Risk / Secondary Outcome |
|:---|---:|---:|
| FutureMoss — Drained baseline | Carbon sink: 11/25 (0.44) | CH4 oxidation: 1/5 (0.2) |
| FutureMoss — Rewet + Drought Sphagnum | Carbon sink: 91/100 (0.91) | CH4 oxidation: 4/5 (0.8) |
| Marram — Adapted (Uncontained, MEU = adapted_uncontained) | Flood prot.: 437/500 (0.874) | Invasion risk: 3/10 (0.3) |
| Marram — Adapted + TA5 Guardrail (Safe = adapted_contained, shadow cost = 6/1 (6.0)) | Flood prot.: 437/500 (0.874) | Invasion risk: 1/50 (0.02) |

``` julia
moss_ents = entities(g_fm; kind = :SphagnumSpecies)
topo_styles = [
    (:hummock, "Hummock", "#B45309", :circle),
    (:lawn, "Lawn", "#2E8B57", :diamond),
    (:hollow, "Hollow", "#1F6AA5", :utriangle),
]
m1 = Plots.plot(;
    xlims = (10.0, 112.0),
    ylims = (0.24, 1.08),
    xlabel = "Desiccation recovery (%)",
    ylabel = "Litter decay resistance index",
    title = "FutureMoss Sphagnum Donor Screening",
    legend = :topleft,
)
Plots.plot!(m1, [70.0, 70.0], [0.70, 1.08]; linestyle = :dash, color = "#2E8B57", linewidth = 1.5, label = false)
Plots.plot!(m1, [70.0, 112.0], [0.70, 0.70]; linestyle = :dash, color = "#2E8B57", linewidth = 1.5, label = false)
Plots.annotate!(m1, 109.5, 1.03, Plots.text("Datalog donor quadrant", 8, :right, "#2E8B57"))

for (tp, lbl, col, mk) in topo_styles
    sub = [e for e in moss_ents if e.properties[:microtopography] === tp]
    xs = [Float64(e.properties[:desiccation_recovery_pct]) for e in sub]
    ys = [Float64(e.properties[:decay_resistance_index]) for e in sub]
    Plots.scatter!(m1, xs, ys; color = col, marker = mk, markersize = 8, markerstrokewidth = 1, label = lbl)
end
moss_labels = Dict(
    :sphagnum_austinii => ("S. austinii", -3.0, 0.035, :right),
    :sphagnum_fuscum => ("S. fuscum", 2.5, -0.025, :left),
    :sphagnum_capillifolium => ("S. capillifolium", 2.8, -0.005, :left),
    :sphagnum_medium => ("S. medium", 2.8, -0.015, :left),
    :sphagnum_papillosum => ("S. papillosum", -3.0, 0.022, :right),
    :sphagnum_subnitens => ("S. subnitens", -3.0, -0.015, :right),
    :sphagnum_fallax => ("S. fallax", 3.0, 0.015, :left),
    :sphagnum_cuspidatum => ("S. cuspidatum", 3.0, -0.025, :left),
)
for e in moss_ents
    txt, dx, dy, al = moss_labels[e.id]
    Plots.annotate!(
        m1,
        Float64(e.properties[:desiccation_recovery_pct]) + dx,
        Float64(e.properties[:decay_resistance_index]) + dy,
        Plots.text(txt, 8, al, "#1A202C"),
    )
end

mr_lbls = ["Unmanaged\nForedune", "Adapted\n(Uncontained)", "Adapted +\nTA5 Guardrail"]
mr_syms = [:unmanaged, :adapted_uncontained, :adapted_contained]
xm = collect(1:3)
v_fld = [Float64(mr_cmp[a, "coastal_flood_protection"]) for a in mr_syms]
v_inv = [Float64(mr_cmp[a, "off_range_invasion_risk"]) for a in mr_syms]

m2 = Plots.bar(
    xm .- 0.18,
    v_fld;
    bar_width = 0.34,
    color = "#1F6AA5",
    label = "Flood Protection",
    xticks = (xm, mr_lbls),
    xlims = (0.4, 3.74),
    ylims = (0.0, 1.16),
    ylabel = "Exact ProbLog probability",
    title = "Marram Grass & TA5 Containment Guardrail",
    legend = :top,
    legend_columns = 2,
)
Plots.bar!(
    m2,
    xm .+ 0.18,
    v_inv;
    bar_width = 0.34,
    color = "#C0392B",
    alpha = 0.88,
    label = "Invasion Risk",
)
Plots.hline!(m2, [0.05]; linestyle = :dash, color = "#C0392B", linewidth = 1.6, label = false)
Plots.annotate!(m2, 3.04, 0.11, Plots.text("5% TA5 cap", 8, :left, "#C0392B"))

fig2 = Plots.plot(
    m1,
    m2;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 8Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig2)
```

<div id="fig-futuremoss-and-marram-ta5">

![](05_ta1_trees_peatland_and_dune_kgs_files/figure-commonmark/fig-futuremoss-and-marram-ta5-output-1.png)

Figure 2: Left: FutureMoss UK *Sphagnum* functional trait space
(desiccation recovery % vs litter decay resistance index) coloured by
ENVO microtopography, illustrating the Datalog donor-screening quadrant
(`>= 70%` recovery, `>= 0.70` decay resistance). Right: exact ProbLog
coastal flood protection vs off-range invasion hazard across Marram
grass policies under the 5% TA5 containment guardrail.

</div>

<div id="refs" class="references csl-bib-body hanging-indent">

<div id="ref-BoucheEtAl2016" class="csl-entry">

Bouché, Frédéric, Guillaume Lobet, Pierre Tocquin, and Claire Périlleux.
2016. “FLOR-ID: An Interactive Database of Flowering-Time Gene Networks
in *Arabidopsis Thaliana*.” *Nucleic Acids Research* 44 (D1): D1167–71.
<https://doi.org/10.1093/nar/gkv1054>.

</div>

<div id="ref-ButtigiegEtAl2013" class="csl-entry">

Buttigieg, Pier Luigi, Norman Morrison, Barry Smith, Christopher J.
Mungall, and Suzanna E. Lewis. 2013. “The Environment Ontology:
Contextualising Biological and Biomedical Entities.” *Journal of
Biomedical Semantics* 4: 43. <https://doi.org/10.1186/2041-1480-4-43>.

</div>

<div id="ref-HassaniPakEtAl2021" class="csl-entry">

Hassani-Pak, Keywan, Ajit Singh, Marco Brandizi, et al. 2021.
“KnetMiner: A Comprehensive Approach for Supporting Evidence-Based Gene
Discovery and Complex Trait Analysis Across Species.” *Plant
Biotechnology Journal* 19 (8): 1670–78.
<https://doi.org/10.1111/pbi.13583>.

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

<div id="ref-MitchellEtAl2019OakEcol" class="csl-entry">

Mitchell, R. J., P. E. Bellamy, C. J. Ellis, et al. 2019. “OakEcol: A
Database of Oak-Associated Biodiversity Within the UK.” *Data in Brief*
25: 104120. <https://doi.org/10.1016/j.dib.2019.104120>.

</div>

<div id="ref-PolmeEtAl2020" class="csl-entry">

Põlme, Sergei, Kessy Abarenkov, R. Henrik Nilsson, et al. 2020.
“FungalTraits: A User-Friendly Traits Database of Fungi and Fungus-Like
Stramenopiles.” *Fungal Diversity* 105: 1–16.
<https://doi.org/10.1007/s13225-020-00466-2>.

</div>

<div id="ref-SabatiniEtAl2021" class="csl-entry">

Sabatini, Francesco Maria, Jonathan Lenoir, Tarek Hattab, et al. 2021.
“<span class="nocase">sPlotOpen</span> – an Environmentally Balanced,
Open-Access, Global Dataset of Vegetation Plots.” *Global Ecology and
Biogeography* 30 (9): 1740–64. <https://doi.org/10.1111/geb.13346>.

</div>

<div id="ref-UrbanEtAl2025" class="csl-entry">

Urban, Martin, Alayne Cuzick, James Seager, et al. 2025.
“<span class="nocase">PHI-base</span> in 2025: A Multi-Species
Pathogen-Host Interaction Database.” *Nucleic Acids Research* 53 (D1).
<https://doi.org/10.1093/nar/gkae1084>.

</div>

</div>
