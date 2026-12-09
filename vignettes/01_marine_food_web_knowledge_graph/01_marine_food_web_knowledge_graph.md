# Northeastern Atlantic Marine Food Web Knowledge Graph
Simon Frost

- [1. Loading the Marine Food Web & Inspecting
  Profiles](#1-loading-the-marine-food-web--inspecting-profiles)
- [2. SHACL-Inspired Survey Contract
  Validation](#2-shacl-inspired-survey-contract-validation)
- [3. Multi-Hop Food Chains & Survey
  Abundance](#3-multi-hop-food-chains--survey-abundance)
- [4. Stratified Datalog Reasoning & Minimal-Depth Proof
  Trees](#4-stratified-datalog-reasoning--minimal-depth-proof-trees)
- [5. Exact ProbLog Trophic Cascade & DecisionAnalysis
  Integration](#5-exact-problog-trophic-cascade--decisionanalysis-integration)
- [6. Zero-Dependency Semantic Web & PROV-O
  Export](#6-zero-dependency-semantic-web--prov-o-export)

This vignette builds and analyses a **northeastern Atlantic coastal
marine food web** using `EcologicalKnowledgeGraphs.jl`. Moving from
structured survey records to formal conservation decisions in a single
pure-Julia pipeline, we demonstrate:

1.  **Typed ecological schemas and concise entity profiles**
    (`marine_food_web_kg`, `graph_summary`, `entity_profile`).
2.  **Declarative SHACL-inspired data contracts** (`validate_graph`)
    catching incomplete field observations.
3.  **Multi-hop property-path queries** (`one_or_more`, `inv_step`,
    `path_query`) and survey aggregation (`aggregate_by`).
4.  **Stratified `Datalog.jl` reasoning with minimal-depth proof trees**
    (`reason_datalog`, `explain_derivation`, `materialize_datalog!`)
    (Abiteboul et al. 1995).
5.  **Exact `Rational{BigInt}` `ProbLog.jl` trophic cascades** (Estes
    and Palmisano 1974; De Raedt et al. 2007) wired directly into
    `DecisionAnalysis.jl` (`kg_decision_problem`, `evpi`, `evsi`, and
    `ChanceGuardrail`).
6.  **Zero-dependency W3C Turtle, PROV-O, and GraphViz DOT export**
    (`export_turtle`, `export_prov_o`, `to_dot`).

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
        ["Field survey observations", sm.entity_counts[:Observation]],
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
| Field survey observations              |    20 |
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

## 2. SHACL-Inspired Survey Contract Validation

Before analysing field observations, we validate both the built-in
`EcoSchema` and an explicit observation contract requiring every
`:Observation` to link to exactly one `:Species`, carry a non-negative
integer `:count`, and specify a survey `:date`.

``` julia
obs_contract = ValidationSchema([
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
])

rep_clean = validate_graph(g, obs_contract)
println("Baseline survey validation conforms: ", rep_clean.conforms, " (checked ", rep_clean.checked_entities, " observations)")

# Inject an incomplete survey record to verify fail-closed detection
g_test = copy(g)
add_entity!(g_test, :obs_incomplete, :Observation; properties = (site = "Unknown Site",))
rep_bad = validate_graph(g_test, obs_contract)
println("With incomplete observation — conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Baseline survey validation conforms: true (checked 20 observations)
    With incomplete observation — conforms: false (3 violations):
      - [observed_species] Entity :obs_incomplete has 0 :observed_species link(s), fewer than min_count = 1
      - [count] Entity :obs_incomplete is missing required property :count
      - [date] Entity :obs_incomplete is missing required property :date

## 3. Multi-Hop Food Chains & Survey Abundance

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
    xlabel = "Total surveyed count (all sites)",
    title = "Field Survey Abundance (Top 10 Taxa)",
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

Figure 1: Left: total surveyed individual counts across the ten most
abundant taxa across four Fife/Angus coastal monitoring sites. Right:
multi-hop trophic reach across all 14 NE Atlantic species (prey
transitively depended upon via `feeds_on+` vs transitive predators via
`^feeds_on+`).

</div>

## 4. Stratified Datalog Reasoning & Minimal-Depth Proof Trees

We lower the knowledge graph into `Datalog.jl` to derive transitive
trophic dependence (`depends_on`) and shared-prey competition
(`shares_prey`), then inspect the minimal-depth proof tree explaining
why *Orcinus orca* depends on phytoplankton.

``` julia
dl_rules = """
depends_on(X, Y) :- feeds_on(X, Y).
depends_on(X, Z) :- depends_on(X, Y), depends_on(Y, Z).
shares_prey(X, Y) :- feeds_on(X, Z), feeds_on(Y, Z), X != Y.
"""

dl_res = reason_datalog(g, dl_rules; track_provenance = true)
n_dep = length(Datalog.facts(dl_res, :depends_on))
n_share = length(Datalog.facts(dl_res, :shares_prey)) ÷ 2
println("Derived ", n_dep, " transitive depends_on pairs and ", n_share, " unordered shared-prey competitor pairs.")

proof = explain_derivation(dl_res, :depends_on, :orca, :phytoplankton)
println("\nMinimal-depth proof tree for depends_on(orca, phytoplankton) (depth = ", Datalog.proof_depth(proof), "):")
println(proof)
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

## 5. Exact ProbLog Trophic Cascade & DecisionAnalysis Integration

Following Estes & Palmisano (Estes and Palmisano 1974), we encode the
kelp-forest predator–grazer–producer cascade in exact `Rational{BigInt}`
`ProbLog` arithmetic, comparing observational conditioning against
causal `do`-interventions, and then wire the cascade into
`DecisionAnalysis.jl` for exact expected utility, EVPI, acoustic-survey
EVSI, and Safe Minimum Standard (`ChanceGuardrail`) auditing.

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

Now we construct an exact `Rational{BigInt}` `DecisionProblem` where a
thriving kelp forest yields 100 conservation utility units, healthy
mussel-reef synergy yields 30 units, and otter reintroduction costs 45
units — and enforce a Safe Minimum Standard `ChanceGuardrail` requiring
`P(kelp_forest) >= 1/2` under every orca-predation state:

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

# Acoustic survey for orca predation: 85% sensitivity, 90% specificity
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
    ["Decision Quantity", "Exact Rational Value"],
    [
        ["Unconstrained MEU optimal action", first_choice(meu_res)],
        ["Exact EVPI (resolve orca predation state)", v_evpi],
        ["Exact EVSI (acoustic survey, 85% sens / 90% spec)", v_evsi],
        ["Guardrail-compliant pure action (`P(kelp) >= 0.5`)", audit.pure_action],
        ["Exact Safe Minimum Standard shadow cost", audit.shadow_cost_pure],
    ],
)
```

| Decision Quantity                                  |  Exact Rational Value |
|:---------------------------------------------------|----------------------:|
| Unconstrained MEU optimal action                   |         `:do_nothing` |
| Exact EVPI (resolve orca predation state)          |     7263/625 (11.621) |
| Exact EVSI (acoustic survey, 85% sens / 90% spec)  |  414423/50000 (8.288) |
| Guardrail-compliant pure action (`P(kelp) >= 0.5`) | `:reintroduce_otters` |
| Exact Safe Minimum Standard shadow cost            |    21357/5000 (4.271) |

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
    title = "Exact ProbLog Cascade Outcomes",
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
    ylabel = "Conservation utility units",
    title = "Decision Value, VOI & Guardrail Cost",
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

Figure 2: Left: exact ProbLog indicator probabilities across baseline,
`do(otters_present = true)`, and `do(otters_present = false)`. Right:
exact expected utility by action and value-of-information / guardrail
shadow-cost breakdown in conservation utility units.

</div>

## 6. Zero-Dependency Semantic Web & PROV-O Export

Finally, the full knowledge graph and its `ModelProvenance` ledgers
serialize directly to standards-compliant W3C Turtle and PROV-O with
zero external RDF or GraphViz binary dependencies:

``` julia
ttl = export_turtle(g)
prov = export_prov_o(g)
dot = to_dot(g; relations = [:feeds_on], title = "NE Atlantic Marine Food Web")

println("Turtle export:  ", length(split(ttl, '\n')), " lines (", length(ttl), " bytes)")
println("PROV-O export:  ", length(split(prov, '\n')), " lines (", length(prov), " bytes)")
println("GraphViz DOT:   ", length(split(dot, '\n')), " lines (", length(dot), " bytes)\n")
println("PROV-O excerpt:")
for line in Iterators.take(split(prov, '\n'), 18)
    println("  ", line)
end
```

    Turtle export:  342 lines (10669 bytes)
    PROV-O export:  83 lines (4058 bytes)
    GraphViz DOT:   40 lines (2546 bytes)

    PROV-O excerpt:
      @prefix ekg: <https://ecorecipes.org/kg/marine/> .
      @prefix prov: <http://www.w3.org/ns/prov#> .
      @prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .
      @prefix xsd: <http://www.w3.org/2001/XMLSchema#> .
      
      ekg:graph_marine_food_web a prov:Entity ;
          rdfs:label "marine_food_web" ;
          ekg:entityCount "44"^^xsd:integer ;
          ekg:relationCount "77"^^xsd:integer ;
          prov:wasGeneratedBy ekg:activity_build_marine_food_web ;
          prov:wasAttributedTo ekg:agent_EcologicalKnowledgeGraphs .
      
      ekg:activity_build_marine_food_web a prov:Activity ;
          rdfs:label "Knowledge graph assembly for marine_food_web" .
      
      ekg:agent_EcologicalKnowledgeGraphs a prov:SoftwareAgent ;
          rdfs:label "EcologicalKnowledgeGraphs.jl" .
      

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

</div>
