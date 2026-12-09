# Rocky Shore Intertidal Community Knowledge Graph: Five-Paradigm Triangulation
Simon Frost

- [1. Loading the Rocky Shore Network & Per-Entry Provenance
  Audit](#1-loading-the-rocky-shore-network--per-entry-provenance-audit)
- [2. SHACL `-4..+4` & Provenance Contract Validation + Datalog
  Cascades](#2-shacl--44--provenance-contract-validation--datalog-cascades)
- [3. Diagnosing the ProbLog Sign-Inversion Bug & Stafford
  Scenarios](#3-diagnosing-the-problog-sign-inversion-bug--stafford-scenarios)
- [4. Five-Paradigm Triangulation: Where Formalisms Agree and
  Diverge](#4-five-paradigm-triangulation-where-formalisms-agree-and-diverge)
- [5. Per-Entry W3C PROV-O Export](#5-per-entry-w3c-prov-o-export)
- [6. Limitations of This Model Class & Open-Set Multi-Model
  Triangulation](#6-limitations-of-this-model-class--open-set-multi-model-triangulation)

> **Scope and Epistemic Status.** Every single node and interaction in
> `rocky_shore_bbnet()` — and therefore all 28 entities and 76 directed
> edges in `bbnet_to_kg(rocky_shore_bbnet())` — carries
> `ModelProvenance` evidence grade `:expert_elicitation` (Stafford et
> al. 2015 qualitative `-4..+4` ordinal interaction scores, DOI
> `10.1111/2041-210X.12411`, (Stafford et al. 2015)). There are **zero**
> direct empirical demographic or grazing-rate estimates in this graph.
> Rather than yielding one authoritative ecological forecast,
> translating this *single* expert-elicited interaction matrix into five
> distinct mathematical formalisms (`Datalog`, Stafford
> `bbnet_propagate`, sign-corrected exact `ProbLog`,
> `CausalLoopDiagrams` / `LogicalEcologicalNetworks` ODEs, and exact
> `BayesianNetworks`) directly exposes **structural model sensitivity**
> — making clear where directional inferences are robust across
> formalisms and where they reverse under different mathematical
> encodings.

In participatory marine conservation, Stafford et al. (Stafford et al.
2015) popularised an accessible `-4..+4` qualitative interaction-matrix
representation (`bbnet`) for exploring how perturbations propagate
across intertidal species networks. Because `bbnet`’s iterative update
rule is a heuristic rather than exact probabilistic inference or
mechanistic population dynamics, disciplined interpretation requires
both **complete provenance transparency** and **multi-paradigm
triangulation**.

This vignette focuses exclusively on the **9-species, 19-interaction
Rocky Shore intertidal community** (`rocky_shore_bbnet()`) and evaluates
it across five independent formalisms:

1.  **Typed KG, per-entry provenance auditing, SHACL `-4..+4` contract
    validation, and `Datalog.jl`** cascades with minimal-depth proof
    trees (Abiteboul et al. 1995);
2.  **Faithful Stafford et al. (2015) `bbnet_propagate`** heuristic
    perturbation updates across all three published intertidal
    scenarios;
3.  **Sign-corrected exact `Rational{BigInt}` `ProbLog.jl`**
    (`bbnet_to_problog`; (De Raedt et al. 2007)), explicitly diagnosing
    and fixing the sign-inversion bug of naive `scale_to_prob`
    encodings;
4.  **`CausalLoopDiagrams.jl` & `LogicalEcologicalNetworks.jl`**
    feedback-loop enumeration, order-polytope sampling, Boolean
    attractors, and continuous `HillCube` ODE dynamics; and
5.  **Exact Bayesian inference** (`BayesianNetworks.jl` +
    `BayesianNetworkInference.jl`) via calibrated logistic-odds CPTs on
    an explicitly cycle-broken DAG (`acyclic_bbnet`,
    `to_bayesian_network`).

## 1. Loading the Rocky Shore Network & Per-Entry Provenance Audit

``` julia
using BayesianNetworkInference: posterior
using BayesianNetworks: do_intervention, is_acyclic
using CausalLoopDiagrams: loops, nfactors, nlinks, order_polytope_constraints,
    sample_rank_magnitudes, verify_rank_order
using Datalog: Datalog
using EcologicalKnowledgeGraphs
using LogicalEcologicalNetworks: final_abundance, fixed_points, hill_cube,
    realize_signed_ensemble, simulate_realization, species_trajectory
using Random: Xoshiro

rs = rocky_shore_bbnet()
rs_kg = bbnet_to_kg(rs)
sm = graph_summary(rs_kg)
prov_audit = assert_complete_provenance(rs_kg)

println("Rocky Shore KG: ", sm.n_entities, " entities (", sm.entity_counts[:Node], " nodes + ", sm.entity_counts[:Interaction], " reified interactions), ", sm.n_relations, " directed edges.")
println(prov_audit)
provenance_audit_table(rs_kg)
```

    Rocky Shore KG: 28 entities (9 nodes + 19 reified interactions), 76 directed edges.
    ProvenanceAudit(:rocky_shore, entities=28/28, edges=76/76, complete=true)

| Evidence Grade | Entities | Edges | Total Entries | Share (%) |
|:---|---:|---:|---:|---:|
| `:empirical` | 0 | 0 | 0 | 0.0% |
| `:meta_analysis` | 0 | 0 | 0 | 0.0% |
| `:proxy_taxon` | 0 | 0 | 0 | 0.0% |
| `:expert_elicitation` | 28 | 76 | 104 | 100.0% |
| `:knowledge_gap` | 0 | 0 | 0 | 0.0% |
| **Total (attributed)** | 28/28 | 76/76 | 104/104 | 100.0% (`complete = true`) |

``` julia
png_figure(provenance_breakdown_plot(rs_kg; title = "Rocky Shore bbnet KG: Per-Entry Provenance Breakdown"))
```

<div id="fig-rocky-shore-provenance">

![](03_rocky_shore_intertidal_bbnet_kg_files/figure-commonmark/fig-rocky-shore-provenance-output-1.png)

Figure 1: Per-entry `ModelProvenance` evidence-grade breakdown for
`bbnet_to_kg(rocky_shore_bbnet())`. All 28 entities and all 76 directed
edges carry grade `:expert_elicitation` (100% attributed, zero
`:empirical` parameter estimates), making explicit that every downstream
calculation reflects an expert-elicited qualitative mental model.

</div>

Spot-checking individual entries confirms that every node, reified
interaction, and direct signed edge carries the same Stafford et
al. (2015) `:expert_elicitation` citation and DOI:

``` julia
spot_rs = [
    ("Node `:dogwhelk`", entity_provenance(rs_kg, :dogwhelk)),
    ("Reified `:interaction_1`", entity_provenance(rs_kg, :interaction_1)),
    ("Edge `limpet --suppresses--> green_algae`", edge_provenance(rs_kg, :limpet, :suppresses, :green_algae)),
]
md_table(
    ["Graph Entry", "Grade", "Uncertainty Axis", "Citation Key", "DOI"],
    [[lbl, p.grade, p.uncertainty_axis, p.citation_key, p.doi] for (lbl, p) in spot_rs],
)
```

| Graph Entry | Grade | Uncertainty Axis | Citation Key | DOI |
|:---|---:|---:|---:|---:|
| Node `:dogwhelk` | `:expert_elicitation` | `:epistemic` | StaffordEtAl2015 | 10.1111/2041-210X.12411 |
| Reified `:interaction_1` | `:expert_elicitation` | `:epistemic` | StaffordEtAl2015 | 10.1111/2041-210X.12411 |
| Edge `limpet --suppresses--> green_algae` | `:expert_elicitation` | `:epistemic` | StaffordEtAl2015 | 10.1111/2041-210X.12411 |

## 2. SHACL `-4..+4` & Provenance Contract Validation + Datalog Cascades

The `EcoSchema` generated by `bbnet_to_kg` sets
`require_provenance = true` and enforces integer interaction weights
strictly in `-4:4`. Both an out-of-range weight (`-7`) and an
unattributed node are caught immediately by `validate_graph`:

``` julia
println("Baseline Rocky Shore KG conforms (schema + provenance): ", validate_graph(rs_kg).conforms)

rs_bad = copy(rs_kg)
set_property!(rs_bad, :interaction_1, :weight, -7)
add_entity!(rs_bad, :unattributed_crab, :Node; label = "Unattributed Crab", properties = (role = :Predator,))
rep_bad = validate_graph(rs_bad)
println("Perturbed graph conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Baseline Rocky Shore KG conforms (schema + provenance): true
    Perturbed graph conforms: false (2 violations):
      - [weight] Property :weight on :interaction_1 = -7 is below min_value -4.0
      - [provenance] Entity :unattributed_crab is missing required EntryProvenance

Stratified `Datalog.jl` recovers all indirect trophic cascades with
minimal-depth proof trees, and `materialize_datalog!` conservatively
propagates `:expert_elicitation` onto every derived `indirect_benefit`
edge:

``` julia
dl_rs = reason_datalog(
    rs_kg,
    """
    indirect_benefit(X, Z) :- suppresses(X, Y), suppresses(Y, Z), X != Z.
    three_step_suppression(X, W) :- indirect_benefit(X, Z), suppresses(Z, W), X != W.
    """;
    track_provenance = true,
)
dw_benefits = sort([t[2] for t in Datalog.facts(dl_rs, :indirect_benefit) if t[1] === :dogwhelk])
println("Dogwhelk indirect benefits (2-step): ", join(dw_benefits, ", "))
println("\nMinimal-depth proof tree for indirect_benefit(dogwhelk, green_algae):")
println(explain_derivation(dl_rs, :indirect_benefit, :dogwhelk, :green_algae))

rs_mat = copy(rs_kg)
n_ib = materialize_datalog!(rs_mat, dl_rs, :indirect_benefit)
p_ib = edge_provenance(rs_mat, :dogwhelk, :indirect_benefit, :green_algae)
println("Materialised ", n_ib, " :indirect_benefit edges; dogwhelk -> green_algae grade = ", p_ib.grade, " (complete = ", provenance_audit(rs_mat).complete, ").")
```

    Dogwhelk indirect benefits (2-step): biofilm, green_algae, limpet, periwinkle, topshell

    Minimal-depth proof tree for indirect_benefit(dogwhelk, green_algae):
    indirect_benefit(dogwhelk, green_algae) [rule 1]
      suppresses(dogwhelk, topshell) [EDB]
      suppresses(topshell, green_algae) [EDB]
    Materialised 23 :indirect_benefit edges; dogwhelk -> green_algae grade = expert_elicitation (complete = true).

## 3. Diagnosing the ProbLog Sign-Inversion Bug & Stafford Scenarios

A subtle pitfall when translating a `-4..+4` matrix into `ProbLog` is
plugging raw negative weights directly into `bbnet_scale_to_prob(w)`
(`-4 -> 0.1`, `-1 -> 0.4`) and emitting `p::suppresses(u, v)`. That
**inverts** interaction strength: the strongest grazing link
(`limpet -> green_algae`, `w = -4`) receives suppression probability
**0.1**, whilst the weakest predation link (`dogwhelk -> topshell`,
`w = -1`) receives **0.4**.

`bbnet_to_problog` prevents this structurally by separating positive
facilitation (`w > 0 => facilitates(u, v)`) from negative suppression
(`w < 0 => suppresses(u, v)`) using monotone exact rational magnitude
probabilities `abs(w) // 5` (`±1 => 0.2`, `±2 => 0.4`, `±3 => 0.6`,
`±4 => 0.8`), paired with exact signed cascade rules (`(-)(-) = +`,
`(+)(-) = -`):

``` julia
queries_rs = [
    "suppresses(limpet, green_algae)",
    "suppresses(dogwhelk, barnacle)",
    "suppresses(dogwhelk, topshell)",
    "indirect_facilitation(dogwhelk, green_algae)",
    "three_step_suppression(dogwhelk, coralline_algae)",
]
prog_fixed = bbnet_to_problog(rs; queries = queries_rs)
res_fixed = evaluate_cascade(prog_fixed; exact = true)

# Reproduce the naive buggy encoding for direct comparison
prog_buggy = bbnet_to_problog(
    rs;
    magnitude_to_prob = w -> Rational{BigInt}(round(Int, 10 * bbnet_scale_to_prob(w)), 10),
    queries = queries_rs,
)
res_buggy = evaluate_cascade(prog_buggy; exact = true)

md_table(
    ["Interaction / Signed Cascade", "Naive Buggy (`scale_to_prob`)", "Sign-Corrected (`bbnet_to_problog`)"],
    [[q, res_buggy[q], res_fixed[q]] for q in queries_rs];
    digits = 4,
)
```

| Interaction / Signed Cascade | Naive Buggy (`scale_to_prob`) | Sign-Corrected (`bbnet_to_problog`) |
|:---|---:|---:|
| suppresses(limpet, green_algae) | 1/10 (0.1) | 4/5 (0.8) |
| suppresses(dogwhelk, barnacle) | 1/5 (0.2) | 3/5 (0.6) |
| suppresses(dogwhelk, topshell) | 2/5 (0.4) | 1/5 (0.2) |
| indirect*facilitation(dogwhelk, green*algae) | 20143/125000 (0.1611) | 8519/15625 (0.5452) |
| three*step*suppression(dogwhelk, coralline_algae) | 20143/625000 (0.0322) | 25557/78125 (0.3271) |

Alongside the ProbLog sign diagnostic, we evaluate all three Stafford et
al. (2015) perturbation scenarios via `bbnet_propagate`:
`:dogwhelk_removal` (`dogwhelk = -4`), `:periwinkle_increase`
(`periwinkle = +3`), and `:combined` (`dogwhelk = -4, periwinkle = +3`):

``` julia
scens_rs = Dict(rocky_shore_scenarios())
prop_dw = bbnet_propagate(rs, scens_rs[:dogwhelk_removal]; iterations = 4)
prop_pw = bbnet_propagate(rs, scens_rs[:periwinkle_increase]; iterations = 4)
prop_cb = bbnet_propagate(rs, scens_rs[:combined]; iterations = 4)

md_table(
    ["Species", "Dogwhelk Removal (Δ)", "Periwinkle Increase (Δ)", "Combined (Δ)"],
    [
        [
            rs.node_labels[i],
            prop_dw.delta_scale[i],
            prop_pw.delta_scale[i],
            prop_cb.delta_scale[i],
        ] for i in 1:length(rs.node_ids)
    ];
    digits = 2,
)
```

| Species         | Dogwhelk Removal (Δ) | Periwinkle Increase (Δ) | Combined (Δ) |
|:----------------|---------------------:|------------------------:|-------------:|
| Dogwhelk        |                   -8 |                       0 |           -8 |
| Topshell        |                  1.6 |                    -1.2 |          1.1 |
| Limpet          |                  3.2 |                    -1.2 |         2.79 |
| Periwinkle      |                  3.2 |                       6 |            6 |
| Barnacle        |                  4.8 |                       0 |          4.8 |
| Green Algae     |                 -3.6 |                    -3.6 |         -4.5 |
| Biofilm         |                 -3.6 |                    -3.6 |        -4.11 |
| Coralline Algae |                 2.16 |                    2.16 |          2.7 |
| Fucoid Algae    |                 0.72 |                    0.72 |          0.9 |

``` julia
short_q = [
    "Limp→GA\n(w=-4)",
    "Dw→Barn\n(w=-3)",
    "Dw→Top\n(w=-1)",
    "Indir. +\n(Dw→GA)",
    "3-Step -\n(Dw→CA)",
]
v_bug = [Float64(res_buggy[q]) for q in queries_rs]
v_fix = [Float64(res_fixed[q]) for q in queries_rs]
xq = collect(1:length(short_q))

p1 = Plots.bar(
    xq .- 0.18,
    v_bug;
    bar_width = 0.34,
    color = "#C0392B",
    alpha = 0.85,
    label = "Naive buggy scale_to_prob",
    xticks = (xq, short_q),
    tickfontsize = 8,
    xlims = (0.4, 5.6),
    ylims = (0.0, 1.18),
    ylabel = "Exact ProbLog probability",
    title = "Fixing the ProbLog Sign-Inversion Bug",
    legend = :top,
    legend_columns = 1,
)
Plots.bar!(
    p1,
    xq .+ 0.18,
    v_fix;
    bar_width = 0.34,
    color = "#2E8B57",
    label = "Sign-corrected bbnet_to_problog",
)

rev_idx = collect(length(rs.node_ids):-1:1)
sp_lbls = rs.node_labels[rev_idx]
ys = collect(1:length(sp_lbls))
p2 = Plots.bar(
    ys .- 0.25,
    prop_dw.delta_scale[rev_idx];
    orientation = :h,
    bar_width = 0.23,
    color = "#0072B2",
    label = "Dogwhelk -4",
    yticks = (ys, sp_lbls),
    ylims = (0.2, length(sp_lbls) + 2.8),
    xlims = (-9.0, 7.5),
    xlabel = "Stafford Δ Scale",
    title = "Stafford bbnet Scenario Responses",
    legend = :top,
    legend_columns = 2,
)
Plots.bar!(p2, ys, prop_pw.delta_scale[rev_idx]; orientation = :h, bar_width = 0.23, color = "#E69F00", label = "Periwinkle +3")
Plots.bar!(p2, ys .+ 0.25, prop_cb.delta_scale[rev_idx]; orientation = :h, bar_width = 0.23, color = "#009E73", label = "Combined")
Plots.plot!(p2, [0.0, 0.0], [0.2, length(sp_lbls) + 0.6]; color = "#1A202C", linewidth = 1, label = false)

fig1 = Plots.plot(
    p1,
    p2;
    layout = (1, 2),
    size = (980, 460),
    left_margin = 9Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig1)
```

<div id="fig-rocky-shore-problog-and-scenarios">

![](03_rocky_shore_intertidal_bbnet_kg_files/figure-commonmark/fig-rocky-shore-problog-and-scenarios-output-1.png)

Figure 2: Left: direct comparison of the inverted naive `scale_to_prob`
ProbLog encoding against sign-corrected `bbnet_to_problog` exact
rational probabilities on the rocky shore network. Right: Stafford et
al. (2015) `bbnet_propagate` Δ-scale community responses across all
three benchmark perturbation scenarios.

</div>

## 4. Five-Paradigm Triangulation: Where Formalisms Agree and Diverge

We now compare all remaining mathematical formalisms under **Dogwhelk
Removal** (`dogwhelk = -4` / `:low` / `x0 = 0.05`):

1.  **Stafford `bbnet_propagate`** on the full 19-edge cyclic network;
2.  **Exact Bayesian Network** (`acyclic_bbnet` +
    `to_bayesian_network`): static Bayesian networks must be acyclic, so
    `EcologicalKnowledgeGraphs.jl` fails closed on cyclic inputs and
    explicitly reports the three weakest grazer-competition feedback
    edges (`topshell -> periwinkle`, `topshell -> limpet`,
    `periwinkle -> limpet`, all `w = -1`) removed to form a DAG;
3.  **`CausalLoopDiagrams.jl`**: preserves all feedback loops intact and
    samples uniform order-polytope interaction matrices respecting the
    ordinal strength ranking;
4.  **`LogicalEcologicalNetworks.jl`**: compiles all 19 interactions
    into a `BooleanNetwork`, computes discrete attractors, simulates
    continuous `HillCube` ODE trajectories (`n = 4, k = 0.5`), and draws
    a signed ODE ensemble.

``` julia
# 1. Fail-closed acyclicity check + explicit cycle-broken BayesModel
rs_dag, dropped_edges = acyclic_bbnet(rs)
println("Feedback edges dropped to form Rocky Shore DAG (", length(dropped_edges), "): ", dropped_edges)

bm_rs = to_bayesian_network(rs_dag)
println("Cycle-broken BayesModel is acyclic: ", is_acyclic(bm_rs))
bm_dw_low = do_intervention(bm_rs, :dogwhelk => :low)
bn_probs = [posterior(bm_dw_low, id)[:high] for id in rs.node_ids]

# 2. CausalLoopDiagrams ordinal ranking & order-polytope sampling
cld_rs = to_causal_loop_diagram(rs)
rcld_rs = to_ranked_causal_loop_diagram(rs; scale_to_3 = true)
op_samples = sample_rank_magnitudes(rcld_rs; n_samples = 20, rng = Xoshiro(42))
println(
    "CLD factors = ", nfactors(cld_rs), ", links = ", nlinks(cld_rs),
    ", feedback loops = ", length(loops(cld_rs)),
    ", order-polytope constraints = ", length(order_polytope_constraints(rcld_rs)),
    ", all 20 samples rank-valid = ", all(W -> verify_rank_order(rcld_rs, W), op_samples),
)

# 3. LogicalEcologicalNetworks Boolean + continuous HillCube ODE + signed ensemble
bn_rs = to_boolean_network(rs)
hc_rs = hill_cube(bn_rs; n = 4.0, k = 0.5)
u0_dw_removed = Float64[id === :dogwhelk ? 0.05 : 0.50 for id in rs.node_ids]
traj_hc = simulate_realization(hc_rs, u0_dw_removed, (0.0, 12.0))
srn_rs = to_signed_ranked_network(rs)
ode_ens = realize_signed_ensemble(srn_rs; family = :sigmoid_additive, n_samples = 20, rng = Xoshiro(42))
println("Boolean fixed points = ", length(fixed_points(bn_rs)), "; signed ODE ensemble draws = ", length(ode_ens.realizations))

function dir_label(val, neutral)
    val > neutral + 0.005 && return "Increase"
    val < neutral - 0.005 && return "Decrease"
    return "Neutral"
end

md_table(
    ["Species", "bbnet P(↑)", "Exact BN P(:high)", "HillCube x(12)", "Cross-Paradigm Agreement"],
    [
        begin
            d1 = dir_label(prop_dw.final_probs[i], 0.5)
            d2 = dir_label(bn_probs[i], 0.5)
            d3 = dir_label(final_abundance(traj_hc, rs.node_ids[i]), 0.5)
            agree = (d1 == d2 == d3) ? "All 3 agree ($d1)" : "Diverges ($d1 / $d2 / $d3)"
            [
                rs.node_labels[i],
                prop_dw.final_probs[i],
                bn_probs[i],
                final_abundance(traj_hc, rs.node_ids[i]),
                agree,
            ]
        end for i in 1:length(rs.node_ids)
    ];
    digits = 3,
)
```

    Feedback edges dropped to form Rocky Shore DAG (3): [(:topshell, :periwinkle, -1), (:topshell, :limpet, -1), (:periwinkle, :limpet, -1)]
    Cycle-broken BayesModel is acyclic: true
    CLD factors = 9, links = 19, feedback loops = 5, order-polytope constraints = 9, all 20 samples rank-valid = true
    Boolean fixed points = 4; signed ODE ensemble draws = 20

| Species | bbnet P(↑) | Exact BN P(:high) | HillCube x(12) | Cross-Paradigm Agreement |
|:---|---:|---:|---:|---:|
| Dogwhelk | 0.1 | 0.0 | 0.0 | All 3 agree (Decrease) |
| Topshell | 0.58 | 0.493 | 0.904 | Diverges (Increase / Decrease / Increase) |
| Limpet | 0.66 | 0.7 | 1.0 | All 3 agree (Increase) |
| Periwinkle | 0.66 | 0.603 | 0.122 | Diverges (Increase / Increase / Decrease) |
| Barnacle | 0.74 | 0.8 | 1.0 | All 3 agree (Increase) |
| Green Algae | 0.32 | 0.331 | 0.094 | All 3 agree (Decrease) |
| Biofilm | 0.32 | 0.359 | 0.094 | All 3 agree (Decrease) |
| Coralline Algae | 0.608 | 0.601 | 0.984 | All 3 agree (Increase) |
| Fucoid Algae | 0.536 | 0.534 | 0.984 | All 3 agree (Increase) |

This comparison pinpoints **both** robust consensus and sharp structural
sensitivity across the three quantitative formalisms:

- **Cross-paradigm agreement (7 of 9 nodes):** removing dogwhelks
  consistently releases **limpets** and **barnacles**, intensifies
  grazing that depresses **green algae** and **biofilm**, and indirectly
  releases **coralline algae** and **fucoid algae** across Stafford
  `bbnet`, exact `BayesianNetworks`, and continuous `HillCube` ODEs.
- **Structural divergence on `topshell`:** `bbnet` (`0.580`) and
  `HillCube` (`0.904`) predict an increase, whereas the exact
  `BayesianNetwork` predicts a slight decrease (`0.493`). Breaking the
  3-grazer competition cycle deterministically removed
  `topshell -> limpet (-1)` and `topshell -> periwinkle (-1)` while
  retaining `limpet -> topshell (-2)` and `periwinkle -> topshell (-1)`,
  allowing indirect competition from released limpets to outweigh weak
  direct predation release (`-1`).
- **Structural divergence on `periwinkle`:** `bbnet` (`0.660`) and the
  exact DAG (`0.603`) predict an increase, whereas the continuous
  `HillCube` ODE (`0.122`) drives periwinkles down once limpets and
  topshells saturate near `1.0` and jointly suppress periwinkles under
  all 19 intact links.

``` julia
d_bbnet = prop_dw.final_probs[rev_idx] .- 0.5
d_bn = bn_probs[rev_idx] .- 0.5
y_sp = collect(1:length(sp_lbls))

t1 = Plots.bar(
    y_sp .- 0.18,
    d_bbnet;
    orientation = :h,
    bar_width = 0.34,
    color = "#0072B2",
    label = "Stafford bbnet (P - 0.5)",
    yticks = (y_sp, sp_lbls),
    ylims = (-1.6, length(sp_lbls) + 0.7),
    xlims = (-0.56, 0.42),
    xlabel = "Shift from neutral baseline (0.5)",
    title = "Dogwhelk Removal: bbnet vs. Exact BN",
    legend = :bottomleft,
)
Plots.bar!(
    t1,
    y_sp .+ 0.18,
    d_bn;
    orientation = :h,
    bar_width = 0.34,
    color = "#E69F00",
    alpha = 0.90,
    label = "Exact BayesModel (P - 0.5)",
)
Plots.plot!(t1, [0.0, 0.0], [-1.6, length(sp_lbls) + 0.7]; color = "#1A202C", linewidth = 1, label = false)

focal = [
    (:dogwhelk, "Dogwhelk", "#1A202C", :dash, 2),
    (:limpet, "Limpet", "#009E73", :solid, 3),
    (:periwinkle, "Periwinkle", "#E69F00", :solid, 2),
    (:green_algae, "Green Algae", "#D55E00", :dashdot, 2),
    (:coralline_algae, "Coralline Algae", "#CC79A7", :dot, 3),
]
t2 = Plots.plot(;
    xlabel = "Simulation time (t)",
    ylabel = "Normalised abundance x(t)",
    title = "HillCube ODE Response (Dogwhelk Removed)",
    yticks = 0.0:0.25:1.0,
    ylims = (-0.04, 1.42),
    legend = :top,
    legend_columns = 2,
)
for (sym, lbl, col, ls, lw) in focal
    Plots.plot!(
        t2,
        traj_hc.t,
        species_trajectory(traj_hc, sym);
        label = lbl,
        color = col,
        linestyle = ls,
        linewidth = lw,
    )
end

fig2 = Plots.plot(
    t1,
    t2;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 9Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig2)
```

<div id="fig-rocky-shore-triangulation">

![](03_rocky_shore_intertidal_bbnet_kg_files/figure-commonmark/fig-rocky-shore-triangulation-output-1.png)

Figure 3: Left: directional response under dogwhelk removal comparing
Stafford et al. (2015) heuristic `bbnet_propagate` (`P - 0.5`) against
exact Bayesian inference on the cycle-broken Rocky Shore DAG
(`P(:high | do(dogwhelk=:low)) - 0.5`), highlighting the structural
reversal on topshell. Right: continuous `HillCube` ODE trajectories
(`LogicalEcologicalNetworks.jl`) following dogwhelk removal, exposing
nonlinear competitive suppression of periwinkle.

</div>

## 5. Per-Entry W3C PROV-O Export

Exporting `rs_kg` via `export_prov_o` preserves the
`:expert_elicitation` grade and Stafford et al. (2015) DOI on every
entity and edge:

``` julia
prov_rs = export_prov_o(rs_kg)
println("Rocky Shore PROV-O: ", length(split(prov_rs, '\n')), " lines (", length(prov_rs), " bytes)\n")
prov_lines = split(prov_rs, '\n')
idx = findfirst(l -> startswith(l, "ekg:dogwhelk a prov:Entity"), prov_lines)
if idx !== nothing
    for line in prov_lines[idx:min(idx + 12, length(prov_lines))]
        println("  ", line)
    end
end
```

    Rocky Shore PROV-O: 2045 lines (100812 bytes)

      ekg:dogwhelk a prov:Entity ;
          rdfs:label "Dogwhelk" ;
          prov:wasDerivedFrom ekg:prov_entity_dogwhelk ;
          eco:evidenceGrade "expert_elicitation" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:citationKey "StaffordEtAl2015" ;
          eco:doi "10.1111/2041-210X.12411" ;
          eco:source "Stafford et al. (2015) Methods in Ecology and Evolution (bbnet::my_BBN)" ;
          eco:note "Expert-elicited qualitative rocky shore intertidal interaction scores on -4..+4 ordinal scale" .
      
      ekg:prov_entity_dogwhelk a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "expert_elicitation" ;
          eco:uncertaintyAxis "epistemic" ;

## 6. Limitations of This Model Class & Open-Set Multi-Model Triangulation

Even when triangulated across five formalisms, every model above shares
the same expert-elicited 9-species qualitative interaction graph and
therefore omits physical and demographic mechanisms central to real
rocky intertidal ecology:

- **Tidal-height zonation and physical stress gradients:** upper, mid,
  and lower littoral zones partition barnacles, limpets, fucoids, and
  coralline crusts across steep emersion gradients collapsed here into a
  single well-mixed patch.
- **Recruitment pulses and larval connectivity:** barnacle and gastropod
  abundance often tracks pelagic larval supply and settlement
  stochasticity rather than local adult predation alone.
- **Nonlinear thermal performance curves and desiccation thresholds:**
  intertidal heatwaves during low spring tides trigger sharp
  physiological mortality thresholds absent from static `-4..+4` scores.
- **Wave-exposure and facilitation context dependence:** canopy-forming
  fucoids can switch between shading competitors and ameliorating
  desiccation stress depending on exposure and shore aspect (Newman and
  Peres-Neto 2026).

Consequently, `rocky_shore_bbnet()` should be used as an **interactive
qualitative screening benchmark**, paired in an open-set workflow with
complementary `ecorecipes` packages:

- `FoodWebDynamics.jl` for continuous bioenergetic predator–prey and
  grazing functional responses;
- `LogicalEcologicalNetworks.jl` and `CausalLoopDiagrams.jl` for
  systematic ensemble sensitivity over feedback topologies and ordinal
  interaction weights;
- `MatrixCommunityModels.jl` for community-matrix press perturbations
  and sign-stability diagnostics;
- `DynamicalResilience.jl` for nonlinear thermal/desiccation tipping
  thresholds and alternative barnacle–algal states; and
- `ExpertElicitation.jl` for structured multi-expert elicitation
  protocols (IDEA / Cooke’s classical method) with explicit inter-expert
  disagreement intervals rather than a single consensus `-4..+4` matrix.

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

<div id="ref-NewmanPeresNeto2026" class="csl-entry">

Newman, Erica A., and Pedro R. Peres-Neto. 2026. “Essentially Contested
Concepts in Ecology.” *Ecological Monographs*, ahead of print.
<https://doi.org/10.1002/ecm.70098>.

</div>

<div id="ref-StaffordEtAl2015" class="csl-entry">

Stafford, Richard, Rachel L. Williams, and Roger J. H. Herbert. 2015.
“Simple, Intuitive and Accessible Bayesian Belief Network Software for
Non-Specialists.” *Methods in Ecology and Evolution* 6 (9): 1065–71.
<https://doi.org/10.1111/2041-210X.12411>.

</div>

</div>
