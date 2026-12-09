# UK Ash Dieback Knowledge Graph: Disease Triage and Conditional Policy Analysis
Simon Frost

- [1. Loading the UK Ash Dieback Knowledge Graph & Per-Entry Provenance
  Audit](#1-loading-the-uk-ash-dieback-knowledge-graph--per-entry-provenance-audit)
- [2. SHACL-Inspired Surveillance & Provenance Contract
  Validation](#2-shacl-inspired-surveillance--provenance-contract-validation)
- [3. Illustrative Woodland Surveillance Severity & Multi-Year
  Progression](#3-illustrative-woodland-surveillance-severity--multi-year-progression)
- [4. Impact Pathways, Stratified Datalog Triage & Provenance
  Propagation](#4-impact-pathways-stratified-datalog-triage--provenance-propagation)
- [5. Exact ProbLog Woodland Outcomes & Conditional `do(management)`
  Decisions](#5-exact-problog-woodland-outcomes--conditional-domanagement-decisions)
- [6. Per-Entry W3C PROV-O & JSON-LD
  Export](#6-per-entry-w3c-prov-o--json-ld-export)
- [7. Limitations of This Model Class & Open-Set Multi-Model
  Triangulation](#7-limitations-of-this-model-class--open-set-multi-model-triangulation)

> **Scope and Epistemic Status.** This vignette analyses a single static
> knowledge-graph, stratified Datalog, and propositional ProbLog
> screening model built around `ash_dieback_kg()`. It is **not** an
> empirical forest-health forecast or an operational silvicultural
> felling prescription. The knowledge graph combines published UK
> ash-dieback pathology, biodiversity dependency, and tolerance
> literature (`:empirical` and `:meta_analysis`, grounded in Mitchell et
> al. (Mitchell et al. 2014), Stocks et al. (Stocks et al. 2019), and UK
> woodland biodiversity guidance such as Broome and Mitchell 2017) with
> **illustrative synthetic woodland monitoring records**
> (`:knowledge_gap`) and **uncalibrated ProbLog intervention
> probabilities, seasonal rainfall priors, and utility weights**. Every
> entity and relation carries an explicit `EntryProvenance` record so
> published ecological evidence remains cleanly separated from
> illustrative placeholders.

Ash dieback (*Hymenoscyphus fraxineus*) threatens up to 80% of native UK
*Fraxinus excelsior* trees alongside hundreds of obligate and highly
associated woodland taxa (Mitchell et al. 2014; Stocks et al. 2019).
This vignette demonstrates how `EcologicalKnowledgeGraphs.jl` integrates
pathology, biodiversity dependency, per-entry provenance auditing,
SHACL-inspired surveillance contracts, stratified Datalog triage with
weakest-premise provenance inheritance, and model-conditional
`ProbLog` + `DecisionAnalysis` sensitivity exploration.

## 1. Loading the UK Ash Dieback Knowledge Graph & Per-Entry Provenance Audit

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
        ["Illustrative surveillance observations", sm.entity_counts[:SurveyObservation]],
        ["Symptoms & disease stages", sm.entity_counts[:Symptom] + sm.entity_counts[:DiseaseStage]],
        ["Conservation status categories", sm.entity_counts[:ConservationStatus]],
    ],
)
```

| Entity Class                                    | Count |
|:------------------------------------------------|------:|
| Pathogens (*H. fraxineus*, *Armillaria mellea*) |     2 |
| Tree species (3 ash + 5 candidate replacements) |     8 |
| Dependent/associated woodland species           |    15 |
| Woodland monitoring sites                       |     8 |
| Illustrative surveillance observations          |    12 |
| Symptoms & disease stages                       |    11 |
| Conservation status categories                  |     4 |

Before executing any query or triage rule, we verify 100% per-entry
attribution via `assert_complete_provenance` and inspect the
evidence-grade breakdown across all 60 entities and 69 directed edges:

``` julia
prov_audit = assert_complete_provenance(g)
println(prov_audit)
provenance_audit_table(g)
```

    ProvenanceAudit(:uk_ash_dieback, entities=60/60, edges=69/69, complete=true)

| Evidence Grade | Entities | Edges | Total Entries | Share (%) |
|:---|---:|---:|---:|---:|
| `:empirical` | 47 | 39 | 86 | 66.7% |
| `:meta_analysis` | 1 | 6 | 7 | 5.4% |
| `:proxy_taxon` | 0 | 0 | 0 | 0.0% |
| `:expert_elicitation` | 0 | 0 | 0 | 0.0% |
| `:knowledge_gap` | 12 | 24 | 36 | 27.9% |
| **Total (attributed)** | 60/60 | 69/69 | 129/129 | 100.0% (`complete = true`) |

``` julia
png_figure(provenance_breakdown_plot(g; title = "UK Ash Dieback KG: Per-Entry Provenance Breakdown"))
```

<div id="fig-ash-provenance">

![](02_uk_ash_dieback_knowledge_graph_files/figure-commonmark/fig-ash-provenance-output-1.png)

Figure 1: Per-entry `ModelProvenance` evidence-grade breakdown for
`ash_dieback_kg()` across 60 entities and 69 directed edges. Published
pathology, host-specificity records, and woodland site anchors carry
`:empirical` or `:meta_analysis` grades, whereas all 12 illustrative
survey observations and their 24 site/stage links are transparently
marked `:knowledge_gap`.

</div>

Inspecting concrete entries with `entity_provenance` and
`edge_provenance` illustrates how empirical literature facts,
meta-analytic synthesis, and synthetic surveillance placeholders are
distinguished cleanly at record granularity:

``` julia
spot_ash = [
    ("Entity `:hymenoscyphus_fraxineus`", entity_provenance(g, :hymenoscyphus_fraxineus)),
    ("Entity `:fraxinus_ornus`", entity_provenance(g, :fraxinus_ornus)),
    ("Entity `:armillaria_mellea`", entity_provenance(g, :armillaria_mellea)),
    ("Entity `:lecanora_sublivescens`", entity_provenance(g, :lecanora_sublivescens)),
    ("Entity `:survey_12` (illustrative)", entity_provenance(g, :survey_12)),
    ("Edge `acer_campestre --replacement_for--> fraxinus_excelsior`", edge_provenance(g, :acer_campestre, :replacement_for, :fraxinus_excelsior)),
    ("Edge `survey_12 --observed_at--> epping`", edge_provenance(g, :survey_12, :observed_at, :epping)),
]

md_table(
    ["Graph Entry", "Grade", "Gap Class", "Citation Key", "Source Summary"],
    [
        [lbl, p.grade, p.gap_class, p.citation_key, p.source] for (lbl, p) in spot_ash
    ],
)
```

| Graph Entry | Grade | Gap Class | Citation Key | Source Summary |
|:---|---:|---:|---:|---:|
| Entity `:hymenoscyphus_fraxineus` | `:empirical` | — | MitchellEtAl2014 | Mitchell et al. (2014) Biological Conservation (AshEcol review) |
| Entity `:fraxinus_ornus` | `:empirical` | — | StocksEtAl2019 | Stocks et al. (2019) Nature Ecology & Evolution; Mitchell et al. (2014) |
| Entity `:armillaria_mellea` | `:meta_analysis` | — | MitchellEtAl2014 | Mitchell et al. (2014) Biological Conservation |
| Entity `:lecanora_sublivescens` | `:empirical` | — | MitchellEtAl2014 | Mitchell et al. (2014) Biological Conservation (AshEcol 955-species context) |
| Entity `:survey_12` (illustrative) | `:knowledge_gap` | `:observational_proxy` | IllustrativeAshSurvey | Illustrative synthetic 2023-2024 UK ash survey table |
| Edge `acer_campestre --replacement_for--> fraxinus_excelsior` | `:meta_analysis` | — | MitchellEtAl2014 | Mitchell et al. (2014) AshEcol replacement tree assessment |
| Edge `survey_12 --observed_at--> epping` | `:knowledge_gap` | `:observational_proxy` | IllustrativeAshSurvey | Illustrative synthetic 2023-2024 UK ash survey table |

## 2. SHACL-Inspired Surveillance & Provenance Contract Validation

Our built-in `EcoSchema` enforces `0 <= infection_pct <= 100`,
`0 <= crown_loss_pct <= 100`, `tree_count >= 0`, and
`require_provenance = true`. Below we also define an explicit
`ValidationSchema(...; require_provenance = true)` requiring both
`:observed_at` and `:has_disease_stage` links alongside mandatory
per-entry attribution, and inject a corrupt, unattributed survey record
to confirm fail-closed detection:

``` julia
survey_contract = ValidationSchema(
    [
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
    ];
    require_provenance = true,
)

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
println("Corrupt unattributed survey check — conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Built-in schema validation conforms:  true
    Survey contract validation conforms:  true
    Corrupt unattributed survey check — conforms: false (6 violations):
      - [observed_at] Entity :survey_corrupt has 0 :observed_at link(s), fewer than min_count = 1
      - [has_disease_stage] Entity :survey_corrupt has 0 :has_disease_stage link(s), fewer than min_count = 1
      - [infection_pct] Property :infection_pct on :survey_corrupt = 125 exceeds max_value 100.0
      - [crown_loss_pct] Entity :survey_corrupt is missing required property :crown_loss_pct
      - [survey_date] Entity :survey_corrupt is missing required property :survey_date
      - [provenance] Entity :survey_corrupt is missing required EntryProvenance

## 3. Illustrative Woodland Surveillance Severity & Multi-Year Progression

Remembering from Section 1 that the 12 `:SurveyObservation` records
carry grade `:knowledge_gap` (`gap_class = :observational_proxy`), we
summarise them here to show how structured surveillance queries and
multi-year progression charts operate once real Forest Research or
Observatree plot data are ingested through `ingest_table!`:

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
    label = "2023 (illustrative)",
    yticks = (ys, site_labels),
    ylims = (0.3, length(site_labels) + 0.7),
    xlims = (0, 108),
    xlabel = "Stand infection (%)",
    title = "Illustrative Woodland Infection Progression",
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
    label = "2024 (illustrative)",
)
Plots.plot!(
    p1,
    [70.0, 70.0],
    [0.3, length(site_labels) + 0.7];
    linestyle = :dash,
    color = "#1A202C",
    linewidth = 2,
    label = "70% triage cutoff",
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
    title = "Severity vs. Canopy Crown Loss",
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

Figure 2: Left: illustrative synthetic woodland ash dieback infection
percentages across eight UK/Irish sites in 2023 and 2024
(`:knowledge_gap` placeholder records), showing an illustrative 70%
critical-triage threshold. Right: crown loss vs. stand infection
severity across all 12 illustrative surveys coloured by disease stage.

</div>

## 4. Impact Pathways, Stratified Datalog Triage & Provenance Propagation

Using the composite property path `affects / ^depends_on`, we trace
every taxon exposed through *Hymenoscyphus fraxineus* infection of
*Fraxinus excelsior*, then apply stratified `Datalog.jl` rules
(Abiteboul et al. 1995) to separate critical extinction priorities from
moderate decline risks and critically infected woodlands. Materialising
three binary derived relations onto a graph copy (`threatens_species`,
`candidate_host_substitution`, and `critical_site_stage`) demonstrates
conservative weakest-premise provenance propagation across all three
contributing tiers (`:empirical`, `:meta_analysis`, and
`:knowledge_gap`):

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

threatens_species(Pathogen, Sp) :-
    affects(Pathogen, Tree),
    depends_on(Sp, Tree).

candidate_host_substitution(Sp, RepTree) :-
    depends_on(Sp, Ash),
    replacement_for(RepTree, Ash).

critical_site_stage(Site, Stage) :-
    observed_at(Obs, Site),
    has_disease_stage(Obs, Stage),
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
println("Critically infected woodlands (>70% illustrative cutoff): ", join([entity(g, s).label for s in crit_sites], ", "))

proof_lichen = explain_derivation(dl_ash, :faces_risk, :lecanora_sublivescens, :critical_extinction)
println("\nProof tree for Ash Lichen (Lecanora sublivescens):")
println(proof_lichen)

# Conservative weakest-premise provenance propagation under materialize_datalog!
g_mat = copy(g)
n_thr = materialize_datalog!(g_mat, dl_ash, :threatens_species)
n_sub = materialize_datalog!(g_mat, dl_ash, :candidate_host_substitution)
n_cst = materialize_datalog!(g_mat, dl_ash, :critical_site_stage)

p_thr = edge_provenance(g_mat, :hymenoscyphus_fraxineus, :threatens_species, :lecanora_sublivescens)
p_sub = edge_provenance(g_mat, :lecanora_sublivescens, :candidate_host_substitution, :acer_campestre)
p_cst = edge_provenance(g_mat, :epping, :critical_site_stage, :dead)

println("\nMaterialised edges: ", n_thr, " threatens_species, ", n_sub, " candidate_host_substitution, ", n_cst, " critical_site_stage (complete = ", provenance_audit(g_mat).complete, ").")
println("  hymenoscyphus_fraxineus --threatens_species--> lecanora_sublivescens: ", p_thr.grade)
println("  lecanora_sublivescens --candidate_host_substitution--> acer_campestre: ", p_sub.grade)
println("  epping --critical_site_stage--> dead:                                  ", p_cst.grade, " (gap_class = ", p_cst.gap_class, ")")
```

    Species exposed via affects/^depends_on: 15
    Candidate native replacement trees:      Pedunculate Oak, Field Maple, Small-leaved Lime, Rowan, Common Alder

    Critical extinction-risk obligate specialists (4):
      - Centre-barred Sallow (moth, status = vulnerable)
      - Jewel Beetle (beetle, status = endangered)
      - Ash Lichen (lichen, status = critical)
      - Triangle-marked Tortrix (moth, status = vulnerable)
    Critically infected woodlands (>70% illustrative cutoff): Epping Forest, Thetford Forest, Wyre Forest

    Proof tree for Ash Lichen (Lecanora sublivescens):
    faces_risk(lecanora_sublivescens, critical_extinction) [rule 2]
      faces_risk(lecanora_sublivescens, ash_dieback_extinction) [rule 1]
        associated_species(lecanora_sublivescens) [EDB]
        host_specificity(lecanora_sublivescens, "obligate") [EDB]
      has_status(lecanora_sublivescens, critical) [EDB]
      threatened_status(critical) [EDB]

    Materialised edges: 15 threatens_species, 75 candidate_host_substitution, 4 critical_site_stage (complete = true).
      hymenoscyphus_fraxineus --threatens_species--> lecanora_sublivescens: empirical
      lecanora_sublivescens --candidate_host_substitution--> acer_campestre: meta_analysis
      epping --critical_site_stage--> dead:                                  knowledge_gap (gap_class = observational_proxy)

Each derived relation faithfully preserves the weakest evidence grade
among its EDB premises: pathology-to-specialist exposure remains
`:empirical`, replacement-tree substitution inherits `:meta_analysis`,
and any site-level triage triggered by the illustrative survey table is
automatically flagged `:knowledge_gap`.

## 5. Exact ProbLog Woodland Outcomes & Conditional `do(management)` Decisions

Next we encode a stylised woodland infection model incorporating
*Armillaria* co-infection, host tolerance, seasonal wetness, and active
silvicultural management in exact `Rational{BigInt}` `ProbLog` (De Raedt
et al. 2007). The baseline tolerance prior (`1/20`) reflects the roughly
1–5% range reported for UK *Fraxinus excelsior* (Mitchell et al. 2014;
Stocks et al. 2019), whereas the seasonal wetness probability (`3/5`),
secondary co-infection probability (`2/5`), management efficacy,
intervention cost (`38` units), utility payoffs (`90` for
`tree_survival`, `-40` for `rapid_decline`), and seasonal forecast
accuracy (`80%`) are **illustrative screening parameters**. All policy
rankings, EVPI, EVSI, and guardrail shadow costs below are strictly
**conditional on this single propositional model and its illustrative
parameterisation** — not operational woodland management guidance.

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

Wiring this illustrative `ProbLog` model into `DecisionAnalysis.jl`
treats `wet_summer` as an uncertain seasonal climate state and contrasts
`:no_management` against `:active_management` under both unconstrained
MEU and a `ChanceGuardrail` requiring `P(tree_survival) >= 3/5`:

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

# Illustrative seasonal rainfall forecast: 80% accuracy on wet vs. dry summer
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
    ["Conditional Decision Metric (Illustrative Priors)", "Exact Value"],
    [
        ["MEU optimal policy (model-conditional)", first_choice(res_ash_meu)],
        ["Exact EVPI (knowing wet vs. dry summer)", v_ash_evpi],
        ["Exact EVSI (80%-accurate seasonal forecast)", v_ash_evsi],
        ["Guardrail-compliant action (`P(survival) >= 0.6`)", audit_ash.pure_action],
        ["Guardrail shadow cost", audit_ash.shadow_cost_pure],
    ],
)
```

| Conditional Decision Metric (Illustrative Priors) |          Exact Value |
|:--------------------------------------------------|---------------------:|
| MEU optimal policy (model-conditional)            |     `:no_management` |
| Exact EVPI (knowing wet vs. dry summer)           |     2451/500 (4.902) |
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
    title = "Illustrative ProbLog Woodland Outcomes",
    legend = :top,
    legend_columns = 3,
)
Plots.bar!(r1, xo, v_man; bar_width = 0.23, color = "#2E8B57", label = "Managed")
Plots.bar!(r1, xo .+ 0.25, v_bad; bar_width = 0.23, color = "#C0392B", label = "Worst Case")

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
    ylabel = "Illustrative net utility",
    title = "Conditional Payoffs (EVPI = $(round(Float64(v_ash_evpi); digits = 2)), EVSI = $(round(Float64(v_ash_evsi); digits = 2)))",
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

Figure 3: Left: exact ProbLog ash woodland outcome probabilities across
baseline, `do(active management)`, and wet-summer unmanaged worst case
under illustrative priors. Right: model-conditional expected utility
under wet vs. dry summer states alongside exact EVPI and
seasonal-forecast EVSI.

</div>

## 6. Per-Entry W3C PROV-O & JSON-LD Export

Every entity, directed relation, `EvidenceLedger` parameter, and
`CommitmentLedger` entry serialises losslessly to W3C PROV-O Turtle and
JSON-LD:

``` julia
prov_ash = export_prov_o(g)
jld_ash = export_jsonld(g)
println("Ash dieback PROV-O:  ", length(split(prov_ash, '\n')), " lines (", length(prov_ash), " bytes)")
println("Ash dieback JSON-LD: ", length(split(jld_ash, '\n')), " lines (", length(jld_ash), " bytes)\n")

prov_lines = split(prov_ash, '\n')
for anchor in ["ekg:lecanora_sublivescens a prov:Entity", "ekg:survey_12 a prov:Entity"]
    idx = findfirst(l -> startswith(l, anchor), prov_lines)
    if idx !== nothing
        println("Per-entry PROV-O excerpt (", anchor, "):")
        for line in prov_lines[idx:min(idx + 12, length(prov_lines))]
            println("  ", line)
        end
    end
end
```

    Ash dieback PROV-O:  2519 lines (124521 bytes)
    Ash dieback JSON-LD: 1925 lines (91558 bytes)

    Per-entry PROV-O excerpt (ekg:lecanora_sublivescens a prov:Entity):
      ekg:lecanora_sublivescens a prov:Entity ;
          rdfs:label "Ash Lichen" ;
          prov:wasDerivedFrom ekg:prov_entity_lecanora_sublivescens ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:citationKey "MitchellEtAl2014" ;
          eco:doi "10.1016/j.biocon.2014.04.019" ;
          eco:source "Mitchell et al. (2014) Biological Conservation (AshEcol 955-species context)" ;
          eco:note "Curated UK ash-associated species host-specificity tier and conservation status" .
      
      ekg:prov_entity_lecanora_sublivescens a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
    Per-entry PROV-O excerpt (ekg:survey_12 a prov:Entity):
      ekg:survey_12 a prov:Entity ;
          rdfs:label "survey_12" ;
          prov:wasDerivedFrom ekg:prov_entity_survey_12 ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "mixed" ;
          eco:gapClass "observational_proxy" ;
          eco:citationKey "IllustrativeAshSurvey" ;
          eco:source "Illustrative synthetic 2023-2024 UK ash survey table" ;
          eco:note "Illustrative synthetic placeholder survey counts, crown-loss percentages, and surveyor records pending empirical Forest Research plot data ingestion" .
      
      ekg:prov_entity_survey_12 a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "mixed" ;

## 7. Limitations of This Model Class & Open-Set Multi-Model Triangulation

While typed knowledge graphs and exact propositional ProbLog make
taxonomic dependencies, provenance boundaries, and triage thresholds
auditable, this static rule-based model omits crucial epidemiological,
genetic, and landscape processes governing UK ash decline:

- **Age- and size-structured canopy mortality:** juvenile ash saplings
  typically succumb far more rapidly than mature canopy trees, creating
  multi-decade recruitment bottlenecks not captured by single-period
  binary `tree_survival`.
- **Spore dispersal kernels and microclimatic heterogeneity:** *H.
  fraxineus* ascospore production from leaf-litter apothecia depends
  continuously on litter moisture, temperature, stand density, and wind
  dispersal across hedgerows and woodland patches.
- **Polygenic resistance heritability and selection:** durable tolerance
  in *F. excelsior* is polygenic (Stocks et al. 2019); natural
  selection, assortative mating, and seed-orchard deployment alter
  population-level resistance frequencies over generations rather than
  acting as a fixed `1/20` prior.
- **Landscape connectivity and replacement-tree colonisation lag:**
  whether obligate or highly associated lichens and invertebrates can
  actually track alternative hosts (such as *Acer campestre* or *Tilia
  cordata*) depends on spatial connectivity, bark chemistry maturation,
  and dispersal limitation — flagged explicitly as a `:structural`
  knowledge gap in `ash_dieback_kg()`.
- **Emerald ash borer arrival timing:** a secondary invasion by *Agrilus
  planipennis* would interact strongly with *H. fraxineus*-weakened
  canopies and fundamentally alter survival and management trade-offs.

For credible UK woodland decision support, `ash_dieback_kg()` should
therefore be triangulated within an open-set multi-model portfolio
across complementary `ecorecipes` packages:

- `AshDieback.jl` for mechanistic stand-level ash dieback epidemiology
  and genetic-tolerance dynamics;
- `WildlifeEpidemiology.jl` for multi-host spatial and compartmental
  pathogen dynamics;
- `LandscapeDisturbance.jl` for spatial woodland connectivity, spore
  spread, and disturbance regimes;
- `QTLSim.jl` for explicit polygenic resistance architecture and
  breeding/selection trajectories;
- `MatrixProjectionModels.jl` and `PopulationViability.jl` for age- and
  stage-structured woodland demography and specialist extinction risk;
  and
- `EcologicalSensitivity.jl` for global sensitivity analysis across
  uncertain demographic, dispersal, and management parameters.

<div id="refs" class="references csl-bib-body hanging-indent">

<div id="ref-AbiteboulEtAl1995" class="csl-entry">

Abiteboul, Serge, Richard Hull, and Victor Vianu. 1995. *Foundations of
Databases*. Addison-Wesley.

</div>

<div id="ref-DeRaedtEtAl2007" class="csl-entry">

De Raedt, Luc, Angelika Kimmig, and Hannu Toivonen. 2007. “ProbLog: A
Probabilistic Prolog and Its Application in Link Discovery.”
*Proceedings of the 20th International Joint Conference on Artificial
Intelligence (IJCAI)*, 2468–73.

</div>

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
