# UK Ash Dieback Knowledge Graph: Disease Triage and Causal Policy
Simon Frost

- [1. Loading the UK Ash Dieback Knowledge Graph & Validating
  Contracts](#1-loading-the-uk-ash-dieback-knowledge-graph--validating-contracts)
- [2. Woodland Surveillance Severity & Multi-Year
  Progression](#2-woodland-surveillance-severity--multi-year-progression)
- [3. Impact Pathways & Datalog Extinction-Risk
  Triage](#3-impact-pathways--datalog-extinction-risk-triage)
- [4. Exact ProbLog Woodland Outcomes & Causal `do(management)`
  Decisions](#4-exact-problog-woodland-outcomes--causal-domanagement-decisions)
- [5. Provenance & Interoperable
  Export](#5-provenance--interoperable-export)

Ash dieback (*Hymenoscyphus fraxineus*) threatens up to 80% of native UK
*Fraxinus excelsior* trees alongside hundreds of obligate and highly
associated woodland taxa (Mitchell et al. 2014; Stocks et al. 2019).
This vignette demonstrates how `EcologicalKnowledgeGraphs.jl` integrates
pathology, biodiversity dependency, Forest Research woodland
surveillance, stratified Datalog extinction-risk triage, and exact
`ProbLog` + `DecisionAnalysis` causal woodland management.

## 1. Loading the UK Ash Dieback Knowledge Graph & Validating Contracts

``` julia
using Datalog: Datalog
using DecisionAnalysis: ChanceGuardrail, Experiment, MaxExpectedUtility, decide, evpi,
    evsi, first_choice, guardrail_audit, probabilities
using EcologicalKnowledgeGraphs
using ProbLog: ProbLog

g = ash_dieback_kg()
sm = graph_summary(g)

md_table(
    ["Entity Class", "Count"],
    [
        ["Pathogens (*H. fraxineus*, *Armillaria mellea*)", sm.entity_counts[:Pathogen]],
        ["Tree species (3 ash + 5 candidate replacements)", sm.entity_counts[:TreeSpecies]],
        ["Dependent/associated woodland species", sm.entity_counts[:AssociatedSpecies]],
        ["Woodland monitoring sites", sm.entity_counts[:WoodlandSite]],
        ["Forest Research surveillance observations", sm.entity_counts[:SurveyObservation]],
        ["Symptoms & disease stages", sm.entity_counts[:Symptom] + sm.entity_counts[:DiseaseStage]],
    ],
)
```

| Entity Class                                    | Count |
|:------------------------------------------------|------:|
| Pathogens (*H. fraxineus*, *Armillaria mellea*) |     2 |
| Tree species (3 ash + 5 candidate replacements) |     8 |
| Dependent/associated woodland species           |    15 |
| Woodland monitoring sites                       |     8 |
| Forest Research surveillance observations       |    12 |
| Symptoms & disease stages                       |    11 |

Our built-in `EcoSchema` enforces `0 <= infection_pct <= 100`,
`0 <= crown_loss_pct <= 100`, and `tree_count >= 0`, alongside an
explicit survey contract requiring both `:observed_at` and
`:has_disease_stage` links:

``` julia
survey_contract = ValidationSchema([
    NodeShape(
        :SurveyObservation;
        relations = [
            RelationConstraint(:observed_at; min_count = 1, max_count = 1, target_kind = :WoodlandSite),
            RelationConstraint(:has_disease_stage; min_count = 1, max_count = 1, target_kind = :DiseaseStage),
        ],
        properties = [
            PropertyConstraint(:infection_pct; min_count = 1, value_type = Int, min_value = 0, max_value = 100),
            PropertyConstraint(:crown_loss_pct; min_count = 1, value_type = Int, min_value = 0, max_value = 100),
            PropertyConstraint(:survey_date; min_count = 1, value_type = String),
        ],
    ),
])

println("Built-in schema validation conforms:  ", validate_graph(g).conforms)
println("Survey contract validation conforms:  ", validate_graph(g, survey_contract).conforms)

g_bad = copy(g)
add_entity!(
    g_bad,
    :survey_corrupt,
    :SurveyObservation;
    properties = (infection_pct = 125, surveyor = "Unknown"),
)
rep_bad = validate_graph(g_bad, survey_contract)
println("Corrupt survey check — conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Built-in schema validation conforms:  true
    Survey contract validation conforms:  true
    Corrupt survey check — conforms: false (5 violations):
      - [observed_at] Entity :survey_corrupt has 0 :observed_at link(s), fewer than min_count = 1
      - [has_disease_stage] Entity :survey_corrupt has 0 :has_disease_stage link(s), fewer than min_count = 1
      - [infection_pct] Property :infection_pct on :survey_corrupt = 125 exceeds max_value 100.0
      - [crown_loss_pct] Entity :survey_corrupt is missing required property :crown_loss_pct
      - [survey_date] Entity :survey_corrupt is missing required property :survey_date

## 2. Woodland Surveillance Severity & Multi-Year Progression

``` julia
obs_list = entities(g; kind = :SurveyObservation)
rows_sev = Any[]
for obs in obs_list
    site_id = first(neighbors(g, obs.id, :observed_at))
    stg_id = first(neighbors(g, obs.id, :has_disease_stage))
    site_ent = entity(g, site_id)
    push!(
        rows_sev,
        (
            site = site_ent.label,
            region = site_ent.properties[:region],
            date = obs.properties[:survey_date],
            inf = obs.properties[:infection_pct],
            crown = obs.properties[:crown_loss_pct],
            stage = String(stg_id),
        ),
    )
end
sort!(rows_sev; by = r -> r.inf, rev = true)

md_table(
    ["Woodland Site", "Region", "Survey Date", "Infection %", "Crown Loss %", "Stage"],
    [[r.site, r.region, r.date, r.inf, r.crown, r.stage] for r in rows_sev[1:6]],
)
```

| Woodland Site   |         Region | Survey Date | Infection % | Crown Loss % |  Stage |
|:----------------|---------------:|------------:|------------:|-------------:|-------:|
| Epping Forest   | Greater London |  2024-08-05 |          95 |           92 |   dead |
| Epping Forest   | Greater London |  2023-08-01 |          88 |           75 | severe |
| Thetford Forest |    East Anglia |  2024-06-12 |          85 |           70 | severe |
| Wyre Forest     |  West Midlands |  2023-07-01 |          82 |           71 | severe |
| Thetford Forest |    East Anglia |  2023-06-15 |          78 |           62 | severe |
| Ashdown Forest  |     South East |  2024-06-18 |          68 |           52 | severe |

``` julia
site_order = [
    :epping, :thetford, :wyre, :ashdown, :delamere, :coed_y_brenin, :glenmore, :killarney,
]
site_labels = [entity(g, s).label for s in reverse(site_order)]
inf_2023 = Float64[]
inf_2024 = Float64[]
for s in reverse(site_order)
    v23 = NaN
    v24 = NaN
    for obs in obs_list
        first(neighbors(g, obs.id, :observed_at)) === s || continue
        dt = obs.properties[:survey_date]
        if startswith(dt, "2023")
            v23 = Float64(obs.properties[:infection_pct])
        elseif startswith(dt, "2024")
            v24 = Float64(obs.properties[:infection_pct])
        end
    end
    push!(inf_2023, v23)
    push!(inf_2024, v24)
end

ys = collect(1:length(site_labels))
p1 = Plots.bar(
    ys .- 0.18,
    inf_2023;
    orientation = :h,
    bar_width = 0.34,
    color = "#4A6FA5",
    label = "2023 survey",
    yticks = (ys, site_labels),
    ylims = (0.3, length(site_labels) + 0.7),
    xlims = (0, 108),
    xlabel = "Stand infection (%)",
    title = "UK Woodland Infection Progression",
    legend = :bottomright,
)
valid24 = findall(!isnan, inf_2024)
Plots.bar!(
    p1,
    ys[valid24] .+ 0.18,
    inf_2024[valid24];
    orientation = :h,
    bar_width = 0.34,
    color = "#C0392B",
    alpha = 0.88,
    label = "2024 resurvey",
)
Plots.plot!(
    p1,
    [70.0, 70.0],
    [0.3, length(site_labels) + 0.7];
    linestyle = :dash,
    color = "#1A202C",
    linewidth = 1.6,
    label = "70% critical cutoff",
)

stage_styles = [
    ("early", "#2E8B57", :circle),
    ("moderate", "#D97706", :diamond),
    ("severe", "#C0392B", :utriangle),
    ("dead", "#1A202C", :square),
]
p2 = Plots.plot(;
    xlims = (0, 105),
    ylims = (0, 105),
    xlabel = "Stand infection (%)",
    ylabel = "Canopy crown loss (%)",
    title = "Severity vs Canopy Crown Loss",
    legend = :topleft,
)
for (stg, col, mk) in stage_styles
    xs = [Float64(r.inf) for r in rows_sev if r.stage == stg]
    yc = [Float64(r.crown) for r in rows_sev if r.stage == stg]
    isempty(xs) && continue
    Plots.scatter!(
        p2,
        xs,
        yc;
        color = col,
        marker = mk,
        markersize = 7,
        markerstrokewidth = 1,
        label = uppercasefirst(stg),
    )
end
Plots.plot!(p2, [0.0, 100.0], [0.0, 100.0]; linestyle = :dot, color = "#94A3B8", label = "1:1 reference")
Plots.annotate!(p2, 91, 96, Plots.text("Epping '24", 8, :right, "#1A202C"))
Plots.annotate!(p2, 18, 4, Plots.text("Glenmore '23", 8, :left, "#2E8B57"))

fig1 = Plots.plot(
    p1,
    p2;
    layout = (1, 2),
    size = (960, 440),
    left_margin = 9Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig1)
```

<div id="fig-ash-surveillance-severity">

![](02_uk_ash_dieback_knowledge_graph_files/figure-commonmark/fig-ash-surveillance-severity-output-1.png)

Figure 1: Left: Forest Research woodland ash dieback infection
percentages across eight UK/Irish sites in 2023 and 2024, showing the
70% critical-triage threshold. Right: crown loss vs infection severity
across all 12 surveys coloured by disease stage.

</div>

## 3. Impact Pathways & Datalog Extinction-Risk Triage

Using the composite property path `affects / ^depends_on`, we trace
every taxon exposed through *Hymenoscyphus fraxineus* infection of
*Fraxinus excelsior*, then apply stratified `Datalog.jl` rules to
separate critical extinction priorities from moderate decline risks and
critically infected woodlands.

``` julia
threatened = path_query(
    g,
    :hymenoscyphus_fraxineus,
    path_seq(EdgeStep(:affects), inv_step(:depends_on)),
)
replacements = predecessors(g, :fraxinus_excelsior, :replacement_for)
println("Species exposed via affects/^depends_on: ", length(threatened))
println("Candidate native replacement trees:      ", join([entity(g, r).label for r in replacements], ", "))

triage_rules = """
threatened_status(critical).
threatened_status(endangered).
threatened_status(vulnerable).

faces_risk(Sp, ash_dieback_extinction) :-
    associated_species(Sp),
    host_specificity(Sp, "obligate").

faces_risk(Sp, critical_extinction) :-
    faces_risk(Sp, ash_dieback_extinction),
    has_status(Sp, St),
    threatened_status(St).

faces_risk(Sp, population_decline) :-
    associated_species(Sp),
    host_specificity(Sp, "high").

critical_site(Site) :-
    observed_at(Obs, Site),
    infection_pct(Obs, Pct),
    Pct > 70.
"""

dl_ash = reason_datalog(g, triage_rules; track_provenance = true)
crit_sp = sort([t[1] for t in Datalog.facts(dl_ash, :faces_risk) if t[2] === :critical_extinction])
crit_sites = sort([t[1] for t in Datalog.facts(dl_ash, :critical_site)])

println("\nCritical extinction-risk obligate specialists (", length(crit_sp), "):")
for sp in crit_sp
    e = entity(g, sp)
    st = first(neighbors(g, sp, :has_status))
    println("  - ", e.label, " (", e.properties[:taxon_group], ", status = ", st, ")")
end
println("Critically infected woodlands (>70%): ", join([entity(g, s).label for s in crit_sites], ", "))

proof_lichen = explain_derivation(dl_ash, :faces_risk, :lecanora_sublivescens, :critical_extinction)
println("\nProof tree for Ash Lichen (Lecanora sublivescens):")
println(proof_lichen)
```

    Species exposed via affects/^depends_on: 15
    Candidate native replacement trees:      Pedunculate Oak, Field Maple, Small-leaved Lime, Rowan, Common Alder

    Critical extinction-risk obligate specialists (4):
      - Centre-barred Sallow (moth, status = vulnerable)
      - Jewel Beetle (beetle, status = endangered)
      - Ash Lichen (lichen, status = critical)
      - Triangle-marked Tortrix (moth, status = vulnerable)
    Critically infected woodlands (>70%): Epping Forest, Thetford Forest, Wyre Forest

    Proof tree for Ash Lichen (Lecanora sublivescens):
    faces_risk(lecanora_sublivescens, critical_extinction) [rule 2]
      faces_risk(lecanora_sublivescens, ash_dieback_extinction) [rule 1]
        associated_species(lecanora_sublivescens) [EDB]
        host_specificity(lecanora_sublivescens, "obligate") [EDB]
      has_status(lecanora_sublivescens, critical) [EDB]
      threatened_status(critical) [EDB]

## 4. Exact ProbLog Woodland Outcomes & Causal `do(management)` Decisions

We encode woodland infection, *Armillaria* co-infection, genetic
resistance, and active silvicultural management in exact
`Rational{BigInt}` `ProbLog`, contrasting causal
`do(management_intervention = true)` against baseline and a wet-summer
no-management worst case, and then compute exact expected utility, EVPI,
seasonal-forecast EVSI, and a tree-survival `ChanceGuardrail` via
`DecisionAnalysis.jl`.

``` julia
woodland_prog = ProbLog.parse_problog(
    """
    1/20::genetic_resistance.
    9/10::pathogen_present.
    3/10::management_intervention.
    2/5::secondary_infection.
    3/5::wet_summer.

    spore_dispersal :- pathogen_present, wet_summer.
    infection :- spore_dispersal, \\+genetic_resistance.
    rapid_decline :- infection, secondary_infection.
    slow_decline :- infection, \\+secondary_infection, \\+management_intervention.
    managed_decline :- infection, management_intervention, \\+secondary_infection.
    tree_survival :- \\+infection.
    tree_survival :- management_intervention, \\+rapid_decline.

    query(infection).
    query(rapid_decline).
    query(slow_decline).
    query(managed_decline).
    query(tree_survival).
    """,
)

ash_cmp = compare_policy_scenarios(
    woodland_prog,
    [
        :baseline => nothing,
        :do_managed => (interventions = ["management_intervention" => true],),
        :worst_case => (
            interventions = ["management_intervention" => false],
            evidence = ["wet_summer" => true],
        ),
    ];
    exact = true,
)

outcomes_list = ["infection", "rapid_decline", "slow_decline", "managed_decline", "tree_survival"]
md_table(
    ["Woodland Outcome", "Baseline", "do(Active Management)", "No Mgmt + Wet Summer"],
    [
        [
            k,
            ash_cmp[:baseline, k],
            ash_cmp[:do_managed, k],
            ash_cmp[:worst_case, k],
        ] for k in outcomes_list
    ];
    digits = 4,
)
```

| Woodland Outcome | Baseline | do(Active Management) | No Mgmt + Wet Summer |
|:---|---:|---:|---:|
| infection | 513/1000 (0.513) | 513/1000 (0.513) | 171/200 (0.855) |
| rapid_decline | 513/2500 (0.2052) | 513/2500 (0.2052) | 171/500 (0.342) |
| slow_decline | 10773/50000 (0.2155) | 0/1 (0.0) | 513/1000 (0.513) |
| managed_decline | 4617/50000 (0.0923) | 1539/5000 (0.3078) | 0/1 (0.0) |
| tree_survival | 28967/50000 (0.5793) | 1987/2500 (0.7948) | 29/200 (0.145) |

Now wire the same exact `ProbLog` woodland model into
`DecisionAnalysis.jl`, treating `wet_summer` as the uncertain seasonal
climate state and comparing `:no_management` against
`:active_management` (costing 38 conservation-budget units, where
`tree_survival` yields 90 units and `rapid_decline` incurs a -40
biodiversity penalty):

``` julia
ash_actions = [
    :no_management => ["management_intervention" => false],
    :active_management => ["management_intervention" => true],
]
dp_ash = kg_decision_problem(
    woodland_prog,
    ash_actions,
    ["tree_survival" => 90, "rapid_decline" => -40];
    exact = true,
    states = ["wet_summer"],
    action_costs = [:no_management => 0, :active_management => 38],
    baseline = :no_management,
)

res_ash_meu = decide(dp_ash, MaxExpectedUtility())
v_ash_evpi = evpi(dp_ash)

# Met Office seasonal rainfall forecast: 80% accuracy on wet vs dry summer
exp_weather = Experiment(
    Rational{BigInt}[
        4 // 5 1 // 5;
        1 // 5 4 // 5
    ];
    signals = [:forecast_wet, :forecast_dry],
    states = dp_ash.payoff.states,
)
v_ash_evsi = evsi(dp_ash, exp_weather)

dp_surv_prob = kg_decision_problem(
    woodland_prog,
    ash_actions,
    ["tree_survival" => 1];
    exact = true,
    states = ["wet_summer"],
)
gr_surv = ChanceGuardrail(:survival_floor, dp_surv_prob.payoff, 3 // 5, 1 // 1)
audit_ash = guardrail_audit(dp_ash, [gr_surv])

md_table(
    ["Decision Metric", "Exact Value"],
    [
        ["MEU optimal woodland policy", first_choice(res_ash_meu)],
        ["Exact EVPI (knowing wet vs dry summer)", v_ash_evpi],
        ["Exact EVSI (80%-accurate seasonal forecast)", v_ash_evsi],
        ["Guardrail-compliant action (`P(survival) >= 0.6`)", audit_ash.pure_action],
        ["Guardrail shadow cost", audit_ash.shadow_cost_pure],
    ],
)
```

| Decision Metric                                   |          Exact Value |
|:--------------------------------------------------|---------------------:|
| MEU optimal woodland policy                       |     `:no_management` |
| Exact EVPI (knowing wet vs dry summer)            |     2451/500 (4.902) |
| Exact EVSI (80%-accurate seasonal forecast)       |      551/625 (0.882) |
| Guardrail-compliant action (`P(survival) >= 0.6`) | `:active_management` |
| Guardrail shadow cost                             |    5149/500 (10.298) |

``` julia
out_labels = ["Infection", "Rapid\nDecline", "Slow\nDecline", "Managed\nDecline", "Tree\nSurvival"]
v_base = [Float64(ash_cmp[:baseline, k]) for k in outcomes_list]
v_man = [Float64(ash_cmp[:do_managed, k]) for k in outcomes_list]
v_bad = [Float64(ash_cmp[:worst_case, k]) for k in outcomes_list]

xo = collect(1:5)
r1 = Plots.bar(
    xo .- 0.25,
    v_base;
    bar_width = 0.23,
    color = "#64748B",
    label = "Baseline",
    xticks = (xo, out_labels),
    ylims = (0.0, 1.18),
    ylabel = "Exact probability",
    title = "Exact ProbLog Woodland Outcomes",
    legend = :top,
    legend_columns = 3,
)
Plots.bar!(r1, xo, v_man; bar_width = 0.23, color = "#2E8B57", label = "do(Managed)")
Plots.bar!(r1, xo .+ 0.25, v_bad; bar_width = 0.23, color = "#C0392B", label = "Worst Case")

# State-conditional utilities from dp_ash.payoff.Q
q_mat = Float64.(dp_ash.payoff.Q)
st_labels = [s === :wet_summer_true ? "Wet Summer\n(P = 0.6)" : "Dry Summer\n(P = 0.4)" for s in dp_ash.payoff.states]
xs2 = collect(1:length(st_labels))
y_lo = min(0.0, minimum(q_mat)) - 14.0
y_hi = maximum(q_mat) + 28.0
r2 = Plots.bar(
    xs2 .- 0.18,
    q_mat[1, :];
    bar_width = 0.34,
    color = "#C0392B",
    label = "No Management",
    xticks = (xs2, st_labels),
    xlims = (0.4, 2.6),
    ylabel = "Net utility (after cost)",
    title = "Payoffs (EVPI = $(round(Float64(v_ash_evpi); digits = 2)), EVSI = $(round(Float64(v_ash_evsi); digits = 2)))",
    ylims = (y_lo, y_hi),
    legend = :top,
    legend_columns = 2,
)
Plots.bar!(r2, xs2 .+ 0.18, q_mat[2, :]; bar_width = 0.34, color = "#2E8B57", label = "Active Management")
Plots.hline!(r2, [0.0]; color = "#1A202C", linewidth = 1, label = false)
for j in 1:length(st_labels)
    v1 = q_mat[1, j]
    v2 = q_mat[2, j]
    Plots.annotate!(r2, j - 0.18, v1 + (v1 >= 0 ? 3.5 : -6.0), Plots.text(string(round(v1; digits = 1)), 8, :center, "#1A202C"))
    Plots.annotate!(r2, j + 0.18, v2 + (v2 >= 0 ? 3.5 : -6.0), Plots.text(string(round(v2; digits = 1)), 8, :center, "#1A202C"))
end

fig2 = Plots.plot(
    r1,
    r2;
    layout = (1, 2),
    size = (960, 440),
    left_margin = 7Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig2)
```

<div id="fig-ash-problog-management">

![](02_uk_ash_dieback_knowledge_graph_files/figure-commonmark/fig-ash-problog-management-output-1.png)

Figure 2: Left: exact ProbLog ash woodland outcome probabilities across
baseline, `do(active management)`, and wet-summer un-managed worst case.
Right: conditional expected utility under wet vs dry summer states
alongside exact EVPI and seasonal-forecast EVSI.

</div>

## 5. Provenance & Interoperable Export

``` julia
prov_ash = export_prov_o(g)
jld_ash = export_jsonld(g)
println("Ash dieback PROV-O: ", length(split(prov_ash, '\n')), " lines (", length(prov_ash), " bytes)")
println("Ash dieback JSON-LD: ", length(split(jld_ash, '\n')), " lines (", length(jld_ash), " bytes)")
```

    Ash dieback PROV-O: 73 lines (3581 bytes)
    Ash dieback JSON-LD: 544 lines (17315 bytes)

<div id="refs" class="references csl-bib-body hanging-indent">

<div id="ref-MitchellEtAl2014" class="csl-entry">

Mitchell, R. J., J. K. Beaton, P. E. Bellamy, et al. 2014. “Ash Dieback
in the UK: A Review of the Ecological and Conservation Implications and
Potential Management Options.” *Biological Conservation* 175: 95–109.
<https://doi.org/10.1016/j.biocon.2014.04.019>.

</div>

<div id="ref-StocksEtAl2019" class="csl-entry">

Stocks, Jonathan J., Carey L. Metheringham, William J. Plumb, et al.
2019. “Genomic Basis of European Ash Tree Resistance to Ash Dieback
Fungus.” *Nature Ecology & Evolution* 3: 1686–96.
<https://doi.org/10.1038/s41559-019-1036-6>.

</div>

</div>
