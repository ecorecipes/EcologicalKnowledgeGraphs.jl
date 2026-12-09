# Northeastern Atlantic Marine Food Web Knowledge Graph
Simon Frost

- [1. Loading the Marine Food Web & Inspecting
  Profiles](#1-loading-the-marine-food-web--inspecting-profiles)
- [2. Per-Entry Provenance Audit](#2-per-entry-provenance-audit)
- [3. SHACL-Inspired Survey & Provenance Contract
  Validation](#3-shacl-inspired-survey--provenance-contract-validation)
- [4. Multi-Hop Food Chains & Illustrative Survey
  Abundance](#4-multi-hop-food-chains--illustrative-survey-abundance)
- [5. Stratified Datalog Reasoning & Weakest-Premise Provenance
  Materialisation](#5-stratified-datalog-reasoning--weakest-premise-provenance-materialisation)
- [6. Exact ProbLog Trophic Cascade & Conditional
  DecisionAnalysis](#6-exact-problog-trophic-cascade--conditional-decisionanalysis)
- [7. Zero-Dependency Semantic Web & Per-Entry PROV-O
  Export](#7-zero-dependency-semantic-web--per-entry-prov-o-export)
- [8. Limitations of This Model Class & Open-Set Multi-Model
  Triangulation](#8-limitations-of-this-model-class--open-set-multi-model-triangulation)

> **Scope and Epistemic Status.** This vignette analyses a single static
> knowledge-graph, stratified Datalog, and propositional ProbLog
> screening model built around `marine_food_web_kg()`. It is **not** an
> authoritative ecosystem forecast or an operational fisheries
> management prescription. The underlying graph explicitly mixes
> published northeastern Atlantic taxonomy and habitat typology
> (`:empirical`) and temperate trophic-level categories
> (`:meta_analysis`) with cross-system kelp–urchin generalisations and
> aggregated plankton guilds (`:proxy_taxon`), qualitative binary
> feeding links (`:expert_elicitation`), and synthetic illustrative
> survey records plus uncalibrated ProbLog cascade priors and utility
> weights (`:knowledge_gap`). Every entity and directed relation carries
> a machine-auditable `EntryProvenance` record so readers can
> distinguish empirical facts from placeholders before interpreting any
> downstream query or decision calculation.

Moving from structured survey records to provenance-audited logical
screening in a single pure-Julia pipeline, this vignette demonstrates:

1.  **Typed ecological schemas and concise entity profiles**
    (`marine_food_web_kg`, `graph_summary`, `entity_profile`).
2.  **Live per-entry scientific provenance auditing**
    (`provenance_audit`, `assert_complete_provenance`,
    `entity_provenance`, `edge_provenance`) distinguishing empirical
    taxonomy from synthetic illustrative surveys.
3.  **Declarative SHACL-inspired data and provenance contracts**
    (`validate_graph` with `require_provenance = true`) catching both
    incomplete and unattributed records.
4.  **Multi-hop property-path queries** (`one_or_more`, `inv_step`,
    `path_query`) and survey aggregation (`aggregate_by`).
5.  **Stratified `Datalog.jl` reasoning with minimal-depth proof trees
    and weakest-premise provenance propagation** (`reason_datalog`,
    `explain_derivation`, `materialize_datalog!`) (Abiteboul et al.
    1995).
6.  **Exact `Rational{BigInt}` `ProbLog.jl` trophic cascades** (Estes
    and Palmisano 1974; De Raedt et al. 2007) paired with conditional
    `DecisionAnalysis.jl` sensitivity quantities (`kg_decision_problem`,
    `evpi`, `evsi`, and `ChanceGuardrail`).
7.  **Zero-dependency W3C Turtle, per-entry PROV-O, and GraphViz DOT
    export** (`export_turtle`, `export_prov_o`, `to_dot`), followed by
    an explicit open-set review of mechanisms omitted by static graphs.

## 1. Loading the Marine Food Web & Inspecting Profiles

``` julia
using Datalog: Datalog
using DecisionAnalysis: ChanceGuardrail, Experiment, MaxExpectedUtility, decide, evpi,
    evsi, first_choice, guardrail_audit, probabilities
using EcologicalKnowledgeGraphs
using ProbLog: ProbLog

g = marine_food_web_kg()
sm = graph_summary(g)

md_table(
    ["Metric", "Value"],
    [
        ["Entities (total)", sm.n_entities],
        ["Species", sm.entity_counts[:Species]],
        ["Habitats", sm.entity_counts[:Habitat]],
        ["Trophic levels", sm.entity_counts[:TrophicLevel]],
        ["Illustrative survey observations", sm.entity_counts[:Observation]],
        ["Directed relations (total)", sm.n_relations],
        ["Feeding links (`feeds_on`)", sm.relation_counts[:feeds_on]],
        ["Symmetric competition links", sm.relation_counts[:competes_with]],
        ["Evidence & commitment ledgers attached", sm.has_evidence_ledger && sm.has_commitment_ledger],
    ],
)
```

| Metric                                 | Value |
|:---------------------------------------|------:|
| Entities (total)                       |    44 |
| Species                                |    14 |
| Habitats                               |     5 |
| Trophic levels                         |     5 |
| Illustrative survey observations       |    20 |
| Directed relations (total)             |    77 |
| Feeding links (`feeds_on`)             |    18 |
| Symmetric competition links            |     4 |
| Evidence & commitment ledgers attached |   yes |

Every entity supports a concise bounded description via
`entity_profile`:

``` julia
cod = entity_profile(g, :atlantic_cod)
println("Species: ", cod.entity.label, " (status = ", cod.properties[:conservation_status], ", size = ", cod.properties[:typical_size_cm], " cm)")
println("  Feeds on:   ", join([e.object for e in cod.outgoing if e.relation === :feeds_on], ", "))
println("  Preyed on:  ", join([e.subject for e in cod.incoming if e.relation === :feeds_on], ", "))
println("  Habitats:   ", join([e.object for e in cod.outgoing if e.relation === :inhabits], ", "))
```

    Species: Atlantic Cod (status = Vulnerable, size = 120.0 cm)
      Feeds on:   herring, shore_crab
      Preyed on:  grey_seal
      Habitats:   pelagic, kelp_forest

## 2. Per-Entry Provenance Audit

Rather than treating every triple in `marine_food_web_kg()` as equally
well supported, `EcologicalKnowledgeGraphs.jl` attaches an immutable
`EntryProvenance` annotation grounded in `ModelProvenance`’s five-grade
evidence typology to every single entity and edge. We audit coverage
programmatically with `provenance_audit` and
`assert_complete_provenance`:

``` julia
prov_audit = assert_complete_provenance(g)
println(prov_audit)
provenance_audit_table(g)
```

    ProvenanceAudit(:marine_food_web, entities=44/44, edges=77/77, complete=true)

| Evidence Grade | Entities | Edges | Total Entries | Share (%) |
|:---|---:|---:|---:|---:|
| `:empirical` | 16 | 31 | 47 | 38.8% |
| `:meta_analysis` | 5 | 0 | 5 | 4.1% |
| `:proxy_taxon` | 2 | 6 | 8 | 6.6% |
| `:expert_elicitation` | 0 | 20 | 20 | 16.5% |
| `:knowledge_gap` | 21 | 20 | 41 | 33.9% |
| **Total (attributed)** | 44/44 | 77/77 | 121/121 | 100.0% (`complete = true`) |

``` julia
png_figure(provenance_breakdown_plot(g; title = "Marine Food Web KG: Per-Entry Provenance Breakdown"))
```

<div id="fig-marine-provenance">

![](01_marine_food_web_knowledge_graph_files/figure-commonmark/fig-marine-provenance-output-1.png)

Figure 1: Per-entry `ModelProvenance` evidence-grade breakdown for
`marine_food_web_kg()` across all 44 entities and 77 directed edges.
Whilst taxonomic and habitat anchors are `:empirical` or
`:meta_analysis`, binary food-web topology relies on
`:expert_elicitation` / `:proxy_taxon` transfers, and all 20
illustrative survey observations (plus `:orca` IUCN Data Deficient
status) are explicitly flagged as `:knowledge_gap`.

</div>

Direct spot checks with `entity_provenance` and `edge_provenance`
confirm how contrasting epistemic grades coexist transparently inside
one graph:

``` julia
spot_rows = [
    ("Entity `:atlantic_cod`", entity_provenance(g, :atlantic_cod)),
    ("Entity `:phytoplankton`", entity_provenance(g, :phytoplankton)),
    ("Entity `:orca`", entity_provenance(g, :orca)),
    ("Entity `:obs_1` (survey)", entity_provenance(g, :obs_1)),
    ("Edge `sea_urchin --feeds_on--> kelp`", edge_provenance(g, :sea_urchin, :feeds_on, :kelp)),
    ("Edge `orca --feeds_on--> grey_seal`", edge_provenance(g, :orca, :feeds_on, :grey_seal)),
]

md_table(
    ["Graph Entry", "Grade", "Gap Class", "Citation Key", "Source Summary"],
    [
        [lbl, p.grade, p.gap_class, p.citation_key, p.source] for (lbl, p) in spot_rows
    ],
)
```

| Graph Entry | Grade | Gap Class | Citation Key | Source Summary |
|:---|---:|---:|---:|---:|
| Entity `:atlantic_cod` | `:empirical` | — | NEAtlanticMarineTaxonomy | NE Atlantic coastal marine fauna and flora reference traits |
| Entity `:phytoplankton` | `:proxy_taxon` | — | NEAtlanticMarineTaxonomy | Aggregated pelagic plankton functional group |
| Entity `:orca` | `:knowledge_gap` | `:structural` | NEAtlanticMarineTaxonomy | NE Atlantic killer whale ecotype status |
| Entity `:obs_1` (survey) | `:knowledge_gap` | `:observational_proxy` | IllustrativeMarineSurvey | Illustrative synthetic Scottish east-coast survey table |
| Edge `sea_urchin --feeds_on--> kelp` | `:proxy_taxon` | — | EstesPalmisano1974 | Estes & Palmisano (1974) Science kelp-urchin grazing paradigm transferred to NE Atlantic |
| Edge `orca --feeds_on--> grey_seal` | `:expert_elicitation` | — | NEAtlanticFoodWebSynthesis | Qualitative NE Atlantic coastal food-web topology |

Notice that nearly half of all entities (`21/44`, including all 20
synthetic coastal monitoring records and `:orca`) and just over a
quarter of all edges (`20/77`) are graded `:knowledge_gap`, whilst the
18 directed `:feeds_on` links and 4 symmetric `:competes_with` edges are
graded `:expert_elicitation` or `:proxy_taxon`. Making that split
explicit guards against mistaking an illustrative survey table for
calibrated field monitoring data.

## 3. SHACL-Inspired Survey & Provenance Contract Validation

Before analysing observations, we validate the graph against an explicit
SHACL-inspired contract that sets `require_provenance = true`, enforcing
both structural completeness (every `:Observation` must link to exactly
one `:Species`, carry a non-negative integer `:count`, and specify a
survey `:date`) and mandatory per-entry attribution:

``` julia
obs_contract = ValidationSchema(
    [
        NodeShape(
            :Observation;
            relations = [
                RelationConstraint(:observed_species; min_count = 1, max_count = 1, target_kind = :Species),
            ],
            properties = [
                PropertyConstraint(:count; min_count = 1, value_type = Int, min_value = 0),
                PropertyConstraint(:date; min_count = 1, value_type = String),
            ],
        ),
    ];
    require_provenance = true,
)

rep_clean = validate_graph(g, obs_contract)
println("Baseline survey + provenance validation conforms: ", rep_clean.conforms, " (checked ", rep_clean.checked_entities, " observations)")

# Inject an incomplete, unattributed survey record to verify fail-closed detection
g_test = copy(g)
add_entity!(g_test, :obs_incomplete, :Observation; properties = (site = "Unknown Site",))
rep_bad = validate_graph(g_test, obs_contract)
println("With incomplete unattributed observation — conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Baseline survey + provenance validation conforms: true (checked 20 observations)
    With incomplete unattributed observation — conforms: false (4 violations):
      - [observed_species] Entity :obs_incomplete has 0 :observed_species link(s), fewer than min_count = 1
      - [count] Entity :obs_incomplete is missing required property :count
      - [date] Entity :obs_incomplete is missing required property :date
      - [provenance] Entity :obs_incomplete is missing required EntryProvenance

The provenance gate catches the missing `EntryProvenance`
(`[:provenance]`) alongside the missing `:observed_species` relation,
`:count`, and `:date` properties, preventing unattributed records from
entering downstream reasoning silently.

## 4. Multi-Hop Food Chains & Illustrative Survey Abundance

Property paths evaluate arbitrary transitive chains (`feeds_on+`) and
inverse consumer pathways (`^feeds_on+`) without writing manual
recursion.

``` julia
orca_prey = path_query(g, :orca, one_or_more(:feeds_on))
phyto_deps = path_query(g, :phytoplankton, one_or_more(inv_step(:feeds_on)))
kelp_consumers = path_query(g, :kelp, one_or_more(inv_step(:feeds_on)))

println("Orca transitive food chain (", length(orca_prey), " species): ", join(orca_prey, ", "))
println("Species transitively dependent on phytoplankton (", length(phyto_deps), "): ", join(phyto_deps, ", "))
println("Direct & indirect consumers of kelp (", length(kelp_consumers), "): ", join(kelp_consumers, ", "))
```

    Orca transitive food chain (10 species): atlantic_cod, barnacle, blue_mussel, common_limpet, coralline_algae, grey_seal, herring, phytoplankton, shore_crab, zooplankton
    Species transitively dependent on phytoplankton (9): atlantic_cod, barnacle, blue_mussel, common_starfish, grey_seal, herring, orca, shore_crab, zooplankton
    Direct & indirect consumers of kelp (2): common_starfish, sea_urchin

``` julia
sp_counts = aggregate_by(g, :Observation, :observed_species, :count; agg = sum)
sp_sorted = sort(collect(sp_counts); by = last, rev = true)
top_k = sp_sorted[1:min(10, length(sp_sorted))]
top_labels = [entity(g, s).label for (s, _) in reverse(top_k)]
top_vals = [Float64(v) for (_, v) in reverse(top_k)]
y1 = collect(1:length(top_labels))

p1 = Plots.bar(
    y1,
    top_vals;
    orientation = :h,
    bar_width = 0.65,
    color = "#1F6AA5",
    alpha = 0.88,
    legend = false,
    yticks = (y1, top_labels),
    ylims = (0.3, length(y1) + 0.7),
    xlabel = "Illustrative surveyed count (all sites)",
    title = "Illustrative Survey Abundance (Top 10)",
    xlims = (0, maximum(top_vals) * 1.24),
)
for (idx, val) in enumerate(top_vals)
    Plots.annotate!(p1, val + maximum(top_vals) * 0.02, idx, Plots.text(string(Int(val)), 8, :left, "#1A202C"))
end

tl_rank = Dict(
    :producer => 1,
    :primary_consumer => 2,
    :secondary_consumer => 3,
    :tertiary_consumer => 4,
    :apex_predator => 5,
)
all_sp = entities(g; kind = :Species)
sort!(all_sp; by = e -> (tl_rank[first(neighbors(g, e.id, :has_trophic_level))], e.label))
sp_names = [e.label for e in all_sp]
n_prey = [length(path_query(g, e.id, one_or_more(:feeds_on))) for e in all_sp]
n_pred = [length(path_query(g, e.id, one_or_more(inv_step(:feeds_on)))) for e in all_sp]

y_pos = collect(1:length(all_sp))
p2 = Plots.bar(
    y_pos .- 0.18,
    n_prey;
    orientation = :h,
    bar_width = 0.34,
    color = "#2E8B57",
    label = "Transitive prey (feeds_on+)",
    yticks = (y_pos, sp_names),
    ylims = (0.3, length(y_pos) + 3.4),
    xlabel = "Number of species",
    title = "Multi-Hop Trophic Reach by Species",
    xlims = (0, max(maximum(n_prey), maximum(n_pred)) + 1.8),
    legend = :top,
    legend_columns = 1,
)
Plots.bar!(
    p2,
    y_pos .+ 0.18,
    n_pred;
    orientation = :h,
    bar_width = 0.34,
    color = "#C0392B",
    alpha = 0.85,
    label = "Transitive predators (^feeds_on+)",
)

fig1 = Plots.plot(
    p1,
    p2;
    layout = (1, 2),
    size = (960, 450),
    left_margin = 9Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig1)
```

<div id="fig-marine-survey-structure">

![](01_marine_food_web_knowledge_graph_files/figure-commonmark/fig-marine-survey-structure-output-1.png)

Figure 2: Left: total illustrative surveyed counts across the ten most
abundant taxa across four Fife/Angus sites (synthetic `:knowledge_gap`
placeholder records). Right: multi-hop trophic reach across all 14 NE
Atlantic species (prey transitively depended upon via `feeds_on+`
vs. transitive predators via `^feeds_on+`).

</div>

## 5. Stratified Datalog Reasoning & Weakest-Premise Provenance Materialisation

We lower the knowledge graph into `Datalog.jl` to derive transitive
trophic dependence (`depends_on`), shared-prey competition
(`shares_prey`), and observation-to-prey links (`surveyed_prey`), then
inspect both the minimal-depth proof tree and the conservative
weakest-premise provenance propagated when edges are written back via
`materialize_datalog!`.

``` julia
dl_rules = """
depends_on(X, Y) :- feeds_on(X, Y).
depends_on(X, Z) :- depends_on(X, Y), depends_on(Y, Z).
shares_prey(X, Y) :- feeds_on(X, Z), feeds_on(Y, Z), X != Y.
surveyed_prey(Obs, Prey) :- observed_species(Obs, Pred), feeds_on(Pred, Prey).
"""

dl_res = reason_datalog(g, dl_rules; track_provenance = true)
n_dep = length(Datalog.facts(dl_res, :depends_on))
n_share = length(Datalog.facts(dl_res, :shares_prey)) ÷ 2
println("Derived ", n_dep, " transitive depends_on pairs and ", n_share, " unordered shared-prey competitor pairs.")

proof = explain_derivation(dl_res, :depends_on, :orca, :phytoplankton)
println("\nMinimal-depth proof tree for depends_on(orca, phytoplankton) (depth = ", Datalog.proof_depth(proof), "):")
println(proof)

# Materialise derived relations onto a copy and inspect conservative provenance inheritance
g_mat = copy(g)
n_added_dep = materialize_datalog!(g_mat, dl_res, :depends_on)
n_added_surv = materialize_datalog!(g_mat, dl_res, :surveyed_prey)

p_dep_orca = edge_provenance(g_mat, :orca, :depends_on, :phytoplankton)
p_dep_urchin = edge_provenance(g_mat, :sea_urchin, :depends_on, :kelp)
p_surv_cod = edge_provenance(g_mat, :obs_12, :surveyed_prey, :herring)

println("\nMaterialised ", n_added_dep, " :depends_on and ", n_added_surv, " :surveyed_prey edges (complete = ", provenance_audit(g_mat).complete, ").")
println("  orca --depends_on--> phytoplankton:    ", p_dep_orca.grade, " (", p_dep_orca.note, ")")
println("  sea_urchin --depends_on--> kelp:       ", p_dep_urchin.grade, " (", p_dep_urchin.note, ")")
println("  obs_12 --surveyed_prey--> herring:     ", p_surv_cod.grade, " (gap_class = ", p_surv_cod.gap_class, ")")
```

    Derived 47 transitive depends_on pairs and 7 unordered shared-prey competitor pairs.

    Minimal-depth proof tree for depends_on(orca, phytoplankton) (depth = 3):
    depends_on(orca, phytoplankton) [rule 2]
      depends_on(orca, herring) [rule 2]
        depends_on(orca, grey_seal) [rule 1]
          feeds_on(orca, grey_seal) [EDB]
        depends_on(grey_seal, herring) [rule 1]
          feeds_on(grey_seal, herring) [EDB]
      depends_on(herring, phytoplankton) [rule 2]
        depends_on(herring, zooplankton) [rule 1]
          feeds_on(herring, zooplankton) [EDB]
        depends_on(zooplankton, phytoplankton) [rule 1]
          feeds_on(zooplankton, phytoplankton) [EDB]

    Materialised 47 :depends_on and 30 :surveyed_prey edges (complete = true).
      orca --depends_on--> phytoplankton:    expert_elicitation (Derived via stratified Datalog rule :depends_on (conservative weakest-premise grade across 4 premise(s)))
      sea_urchin --depends_on--> kelp:       proxy_taxon (Derived via stratified Datalog rule :depends_on (conservative weakest-premise grade across 1 premise(s)))
      obs_12 --surveyed_prey--> herring:     knowledge_gap (gap_class = observational_proxy)

Notice how `materialize_datalog!` prevents silent epistemic inflation:
`sea_urchin --depends_on--> kelp` inherits `:proxy_taxon` from its
single premise, `orca --depends_on--> phytoplankton` inherits
`:expert_elicitation` across its multi-hop chain, and
`obs_12 --surveyed_prey--> herring` drops conservatively to
`:knowledge_gap` because it rests on an illustrative survey observation.

## 6. Exact ProbLog Trophic Cascade & Conditional DecisionAnalysis

Following Estes & Palmisano (Estes and Palmisano 1974), we encode a
stylised kelp-forest predator–grazer–producer cascade in exact
`Rational{BigInt}` `ProbLog` arithmetic, comparing baseline conditioning
against causal `do`-interventions. Crucially, the propositional failure
probabilities, utility weights (`100` for `kelp_forest`, `30` for
`healthy_reef`), intervention cost (`45`), and acoustic-survey operating
characteristics below are **illustrative parameters**, not calibrated NE
Atlantic fisheries estimates. Accordingly, all expected-utility
rankings, EVPI, EVSI, and `ChanceGuardrail` shadow costs should be read
strictly as **conditional on this single rule-based model and
illustrative parameterisation**, rather than operational marine
management advice.

``` julia
kelp_cascade = ProbLog.parse_problog(
    """
    2/5::orca_predation.
    4/5::otters_present :- \\+orca_predation.
    1/5::otters_present :- orca_predation.
    17/20::urchins_present.
    9/10::kelp_present.
    7/10::mussels_present.

    urchins_controlled :- otters_present.
    urchin_barren :- urchins_present, \\+urchins_controlled.
    kelp_forest :- kelp_present, \\+urchin_barren.
    healthy_reef :- kelp_forest, mussels_present.
    degraded_reef :- urchin_barren.

    query(urchin_barren).
    query(kelp_forest).
    query(healthy_reef).
    query(degraded_reef).
    """,
)

policy_cmp = compare_policy_scenarios(
    kelp_cascade,
    [
        :baseline => nothing,
        :do_reintroduce => ["otters_present" => true],
        :do_remove => ["otters_present" => false],
    ];
    exact = true,
)

indicators = ["urchin_barren", "kelp_forest", "healthy_reef", "degraded_reef"]
md_table(
    ["Indicator", "Baseline", "do(Otters Present)", "do(Otters Absent)"],
    [
        [
            ind,
            policy_cmp[:baseline, ind],
            policy_cmp[:do_reintroduce, ind],
            policy_cmp[:do_remove, ind],
        ] for ind in indicators
    ];
    digits = 4,
)
```

| Indicator     |             Baseline | do(Otters Present) | do(Otters Absent) |
|:--------------|---------------------:|-------------------:|------------------:|
| urchin_barren |      187/500 (0.374) |          0/1 (0.0) |      17/20 (0.85) |
| kelp_forest   |   2817/5000 (0.5634) |         9/10 (0.9) |    27/200 (0.135) |
| healthy_reef  | 19719/50000 (0.3944) |      63/100 (0.63) | 189/2000 (0.0945) |
| degraded_reef |      187/500 (0.374) |          0/1 (0.0) |      17/20 (0.85) |

Wiring this illustrative cascade into `DecisionAnalysis.jl` quantifies
how sensitive policy choice is to the exogenous `orca_predation` state
and to an illustrative Safe Minimum Standard `ChanceGuardrail`
(`P(kelp_forest) >= 1/2` in every state):

``` julia
actions = [
    :do_nothing => Pair{String, Bool}[],
    :reintroduce_otters => ["otters_present" => true],
]
dp_marine = kg_decision_problem(
    kelp_cascade,
    actions,
    ["kelp_forest" => 100, "healthy_reef" => 30];
    exact = true,
    states = ["orca_predation"],
    action_costs = [:do_nothing => 0, :reintroduce_otters => 45],
    baseline = :do_nothing,
)
meu_res = decide(dp_marine, MaxExpectedUtility())
v_evpi = evpi(dp_marine)

# Illustrative acoustic survey for orca predation: 85% sensitivity, 90% specificity
exp_acoustic = Experiment(
    Rational{BigInt}[
        17 // 20 1 // 10;
        3 // 20 9 // 10
    ];
    signals = [:orca_detected, :no_orca_detected],
    states = dp_marine.payoff.states,
)
v_evsi = evsi(dp_marine, exp_acoustic)

dp_kelp_prob = kg_decision_problem(
    kelp_cascade,
    actions,
    ["kelp_forest" => 1];
    exact = true,
    states = ["orca_predation"],
)
guardrail = ChanceGuardrail(:kelp_floor, dp_kelp_prob.payoff, 1 // 2, 1 // 1)
audit = guardrail_audit(dp_marine, [guardrail])

md_table(
    ["Conditional Decision Quantity (Illustrative Priors)", "Exact Rational Value"],
    [
        ["Unconstrained MEU action (model-conditional)", first_choice(meu_res)],
        ["Exact EVPI (resolve orca predation state)", v_evpi],
        ["Exact EVSI (acoustic survey, 85% sens / 90% spec)", v_evsi],
        ["Guardrail-compliant pure action (`P(kelp) >= 0.5`)", audit.pure_action],
        ["Exact Safe Minimum Standard shadow cost", audit.shadow_cost_pure],
    ],
)
```

| Conditional Decision Quantity (Illustrative Priors) |  Exact Rational Value |
|:----------------------------------------------------|----------------------:|
| Unconstrained MEU action (model-conditional)        |         `:do_nothing` |
| Exact EVPI (resolve orca predation state)           |     7263/625 (11.621) |
| Exact EVSI (acoustic survey, 85% sens / 90% spec)   |  414423/50000 (8.288) |
| Guardrail-compliant pure action (`P(kelp) >= 0.5`)  | `:reintroduce_otters` |
| Exact Safe Minimum Standard shadow cost             |    21357/5000 (4.271) |

``` julia
ind_labels = ["Urchin\nBarren", "Kelp\nForest", "Healthy\nReef", "Degraded\nReef"]
p_base = [Float64(policy_cmp[:baseline, k]) for k in indicators]
p_yes = [Float64(policy_cmp[:do_reintroduce, k]) for k in indicators]
p_no = [Float64(policy_cmp[:do_remove, k]) for k in indicators]

x_ind = collect(1:4)
q1 = Plots.bar(
    x_ind .- 0.25,
    p_base;
    bar_width = 0.23,
    color = "#64748B",
    label = "Baseline",
    xticks = (x_ind, ind_labels),
    ylims = (0.0, 1.18),
    ylabel = "Exact probability",
    title = "Illustrative ProbLog Cascade Outcomes",
    legend = :top,
    legend_columns = 3,
)
Plots.bar!(q1, x_ind, p_yes; bar_width = 0.23, color = "#2E8B57", label = "do(Otters +)")
Plots.bar!(q1, x_ind .+ 0.25, p_no; bar_width = 0.23, color = "#C0392B", label = "do(Otters -)")

p_state = Float64.(probabilities(dp_marine.belief))
eu_do_nothing = sum(p_state[j] * Float64(dp_marine.payoff.Q[1, j]) for j in eachindex(p_state))
eu_reintro = sum(p_state[j] * Float64(dp_marine.payoff.Q[2, j]) for j in eachindex(p_state))
dec_labels = ["EU:\nBaseline", "EU:\nReintro.", "Exact\nEVPI", "Acoustic\nEVSI", "SMS\nShadow"]
dec_vals = [eu_do_nothing, eu_reintro, Float64(v_evpi), Float64(v_evsi), Float64(audit.shadow_cost_pure)]
dec_cols = ["#4A6FA5", "#2E8B57", "#D97706", "#0D9488", "#C0392B"]
x2 = collect(1:length(dec_labels))

q2 = Plots.bar(
    x2,
    dec_vals;
    bar_width = 0.62,
    color = dec_cols,
    legend = false,
    xticks = (x2, dec_labels),
    xlims = (0.4, 5.6),
    ylabel = "Illustrative utility units",
    title = "Conditional Value, VOI & Guardrail Cost",
    ylims = (0, maximum(dec_vals) * 1.22),
)
for (idx, val) in enumerate(dec_vals)
    Plots.annotate!(q2, idx, val + maximum(dec_vals) * 0.03, Plots.text(string(round(val; digits = 2)), 8, :center, "#1A202C"))
end

fig2 = Plots.plot(
    q1,
    q2;
    layout = (1, 2),
    size = (960, 440),
    left_margin = 7Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig2)
```

<div id="fig-marine-cascade-decision">

![](01_marine_food_web_knowledge_graph_files/figure-commonmark/fig-marine-cascade-decision-output-1.png)

Figure 3: Left: exact ProbLog indicator probabilities across baseline,
`do(otters_present = true)`, and `do(otters_present = false)` under
illustrative cascade priors. Right: model-conditional expected utility
by action alongside exact EVPI, acoustic-survey EVSI, and Safe Minimum
Standard shadow cost in illustrative utility units.

</div>

## 7. Zero-Dependency Semantic Web & Per-Entry PROV-O Export

The full knowledge graph, its `ModelProvenance` ledgers, and every
per-entity and per-edge `EntryProvenance` annotation serialise directly
to standards-compliant W3C Turtle, PROV-O, and GraphViz DOT with zero
external RDF or GraphViz binary dependencies:

``` julia
ttl = export_turtle(g)
prov = export_prov_o(g)
dot = to_dot(g; relations = [:feeds_on], title = "NE Atlantic Marine Food Web")

println("Turtle export:  ", length(split(ttl, '\n')), " lines (", length(ttl), " bytes)")
println("PROV-O export:  ", length(split(prov, '\n')), " lines (", length(prov), " bytes)")
println("GraphViz DOT:   ", length(split(dot, '\n')), " lines (", length(dot), " bytes)\n")

# Extract per-entry PROV-O blocks for :atlantic_cod and :obs_1
prov_lines = split(prov, '\n')
for anchor in ["ekg:atlantic_cod a prov:Entity", "ekg:obs_1 a prov:Entity"]
    idx = findfirst(l -> startswith(l, anchor), prov_lines)
    if idx !== nothing
        println("Per-entry PROV-O excerpt (", anchor, "):")
        for line in prov_lines[idx:min(idx + 12, length(prov_lines))]
            println("  ", line)
        end
    end
end
```

    Turtle export:  1585 lines (69695 bytes)
    PROV-O export:  2281 lines (111609 bytes)
    GraphViz DOT:   40 lines (2546 bytes)

    Per-entry PROV-O excerpt (ekg:atlantic_cod a prov:Entity):
      ekg:atlantic_cod a prov:Entity ;
          rdfs:label "Atlantic Cod" ;
          prov:wasDerivedFrom ekg:prov_entity_atlantic_cod ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:citationKey "NEAtlanticMarineTaxonomy" ;
          eco:source "NE Atlantic coastal marine fauna and flora reference traits" ;
          eco:note "Representative NE Atlantic taxon identity, habitat affinity, and typical adult size" .
      
      ekg:prov_entity_atlantic_cod a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:citationKey "NEAtlanticMarineTaxonomy" ;
    Per-entry PROV-O excerpt (ekg:obs_1 a prov:Entity):
      ekg:obs_1 a prov:Entity ;
          rdfs:label "obs_1" ;
          prov:wasDerivedFrom ekg:prov_entity_obs_1 ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "mixed" ;
          eco:gapClass "observational_proxy" ;
          eco:citationKey "IllustrativeMarineSurvey" ;
          eco:source "Illustrative synthetic Scottish east-coast survey table" ;
          eco:note "Illustrative synthetic placeholder counts for St Andrews, Arbroath, Bell Rock, and Crail pending empirical field survey ingestion" .
      
      ekg:prov_entity_obs_1 a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "mixed" ;

## 8. Limitations of This Model Class & Open-Set Multi-Model Triangulation

A typed knowledge graph paired with Datalog and propositional ProbLog
excels at data-contract enforcement, qualitative pathway auditing, and
transparent causal bookkeeping, yet it necessarily leaves out key
ecological mechanisms that govern real northeastern Atlantic coastal
ecosystems:

- **Continuous biomass and size-structured dynamics:** binary
  `:feeds_on` links collapse ontogenetic diet shifts (e.g. juvenile
  vs. adult *Gadus morhua* predation) and biomass pools into
  presence/absence relations.
- **Nonlinear predator–prey functional responses:** Type II/III handling
  times, interference competition, and kelp-urchin alternative stable
  states (hysteresis and tipping thresholds) cannot be captured by
  acyclic propositional ProbLog rules alone.
- **Recruitment stochasticity and environmental forcing:** inter-annual
  planktonic variability, ocean warming, and storm-driven kelp
  dislodgement introduce demographic and environmental variance absent
  from static binary graphs.
- **Spatial dispersal and metapopulation connectivity:** larval
  transport across the North Sea and haul-out movements of grey seals
  and killer whales violate the closed four-site unit boundary recorded
  in the graph’s `CommitmentLedger` (Newman and Peres-Neto 2026).
- **Fishery effort feedbacks:** fleet reallocation, quota compliance,
  and trophic down-fishing create dynamic human–natural feedbacks
  omitted from static policy actions.

In an open-set multi-model workflow within the `ecorecipes` ecosystem,
this knowledge graph should therefore serve as an **auditable structural
layer and screening gate**, triangulated against complementary dynamical
and decision-theoretic packages:

- `FoodWebDynamics.jl` for continuous bioenergetic allometric
  trophic-network ODEs and functional-response sensitivity;
- `MatrixCommunityModels.jl` for linearised press-perturbation and
  community-matrix stability analysis;
- `PopulationViability.jl` for stochastic extinction-risk trajectories
  of focal species such as Vulnerable *Gadus morhua*;
- `DynamicalResilience.jl` for tipping-point, basin-of-attraction, and
  early-warning indicators across kelp-forest versus urchin-barren
  regimes; and
- `AdaptiveManagement.jl` for sequential closed-loop learning and
  dynamic fisheries control as empirical survey data replace the current
  `:knowledge_gap` placeholders.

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

<div id="ref-EstesPalmisano1974" class="csl-entry">

Estes, James A., and John F. Palmisano. 1974. “Sea Otters: Their Role in
Structuring Nearshore Communities.” *Science* 185 (4156): 1058–60.
<https://doi.org/10.1126/science.185.4156.1058>.

</div>

<div id="ref-NewmanPeresNeto2026" class="csl-entry">

Newman, Erica A., and Pedro R. Peres-Neto. 2026. “Essentially Contested
Concepts in Ecology.” *Ecological Monographs*, ahead of print.
<https://doi.org/10.1002/ecm.70098>.

</div>

</div>
