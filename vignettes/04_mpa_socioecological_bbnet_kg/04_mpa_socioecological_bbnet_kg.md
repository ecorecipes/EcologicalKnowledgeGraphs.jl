# Marine Protected Area Socio-Ecological Network Knowledge Graph
Simon Frost

- [Ecological question](#ecological-question)
  - [Key terms used in this vignette](#key-terms-used-in-this-vignette)
- [1. Loading the MPA Network & Per-Entry Provenance
  Audit](#1-loading-the-mpa-network--per-entry-provenance-audit)
- [2. Datalog Governance & Spillover
  Cascades](#2-datalog-governance--spillover-cascades)
- [3. Stafford `bbnet_propagate` Scenarios & Sign-Corrected Exact
  ProbLog](#3-stafford-bbnet_propagate-scenarios--sign-corrected-exact-problog)
- [4. Feedback Loops, ODE Dynamics & Exact Bayesian
  Counterfactuals](#4-feedback-loops-ode-dynamics--exact-bayesian-counterfactuals)
- [5. Per-Entry W3C PROV-O Export](#5-per-entry-w3c-prov-o-export)
- [6. Limitations of This Model Class & Open-Set Multi-Model
  Triangulation](#6-limitations-of-this-model-class--open-set-multi-model-triangulation)

## Ecological question

> **If managers restrict lobster potting or finfish trawling inside a
> Marine Protected Area (MPA), how do those rules ripple through
> predators, prey, recreational diving, and local fishery income—and how
> strongly do our conclusions depend on which mathematical model we use
> to propagate the same stakeholder network?**

Closing or restricting a fishery triggers tightly coupled ecological and
social feedback loops: fewer traps or trawls change predator abundance
(finfish and seals), crustacean recruitment, invertebrate grazing,
recreational diving demand, and local revenue all at once (Stafford et
al. 2015).

> **Scope and Epistemic Status.** Every entity and link in
> `bbnet_to_kg(mpa_bbnet())` — all 39 entities (11 socio-ecological
> nodes plus 28 interaction records) and 112 directed edges — carries
> evidence grade `:expert_elicitation` (Stafford et al. 2015 qualitative
> `-4..+4` scores, DOI `10.1111/2041-210X.12411`, (Stafford et al.
> 2015)). It encodes **one stylised stakeholder mental model**, **not**
> an empirical stock assessment or legal policy prescription. Because
> the 11-node graph contains **25 feedback loops**, running the exact
> same elicited weights across six different formalisms shows clearly
> where modelling choices (breaking cycles, heuristic belief updates, or
> nonlinear ODE feedbacks) agree or diverge.

### Key terms used in this vignette

| Term | Plain-language meaning |
|:---|:---|
| **`bbnet` (Bayesian belief network heuristic)** | Stafford et al.’s (2015) qualitative scoring framework where experts score each interaction from `-4` (strong suppression) to `+4` (strong facilitation) and iteratively update node beliefs (`bbnet_propagate`). |
| **Reified interaction** | Representing a weighted arrow (`A -> B`) as its own entity node so we can attach an ordinal score, polarity, and citation directly to the link. |
| **Provenance grade (`:expert_elicitation`)** | A `ModelProvenance` label distinguishing expert scores from empirical field data (`:empirical`) or uncalibrated placeholders (`:knowledge_gap`). |
| **SHACL-style contract validation** | Automated checks (`validate_graph`) verifying that every weight stays in `-4..+4` and every record carries provenance. |
| **Stratified Datalog** | A declarative logic language (`reason_datalog`) that derives multi-step indirect effects and prints exact step-by-step proof trees (`explain_derivation`). |
| **ProbLog (`Rational{BigInt}`)** | Exact probabilistic logic programming (`bbnet_to_problog`) that computes exact rational cascade probabilities using reduced ordered binary decision diagrams (ROBDDs). |
| **Order polytope & HillCube ODE** | Tools from `CausalLoopDiagrams.jl` and `LogicalEcologicalNetworks.jl` that convert ranked link strengths into continuous differential-equation ensembles (`hill_cube`) and Boolean attractors (`fixed_points`). |
| **Cycle-broken DAG & `do`-intervention** | Removing feedback cycles (`acyclic_bbnet`) so the network can be compiled into a Bayesian network (`to_bayesian_network`) for Pearl causal `do_intervention` queries. |

This vignette evaluates the 11-node MPA network (`mpa_bbnet()`) in six
steps:

1.  **Provenance and schema audit** (`provenance_audit`,
    `assert_complete_provenance`, `validate_graph`);
2.  **Datalog governance and spillover rules** (`reason_datalog`,
    `explain_derivation`, `materialize_datalog!`; (Abiteboul et al.
    1995));
3.  **Stafford `bbnet_propagate` policy scenarios** comparing No
    Potting, No Take Zone, No Take + Dive-Tourism Engagement, and
    Intense Fishing Pressure;
4.  **Exact rational `ProbLog.jl` cascades** (`bbnet_to_problog`; (De
    Raedt et al. 2007));
5.  **Feedback-loop, Boolean, and continuous ODE dynamics** via
    `CausalLoopDiagrams.jl` and `LogicalEcologicalNetworks.jl`; and
6.  **Bayesian network `do_intervention` counterfactuals** on the
    cycle-broken DAG (`acyclic_bbnet`, `to_bayesian_network`), compared
    directly against `bbnet_propagate` and `HillCube`.

## 1. Loading the MPA Network & Per-Entry Provenance Audit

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

mpa = mpa_bbnet()
mpa_kg = bbnet_to_kg(mpa)
sm = graph_summary(mpa_kg)
prov_audit = assert_complete_provenance(mpa_kg)

println("MPA KG: ", sm.n_entities, " entities (", sm.entity_counts[:Node], " nodes + ", sm.entity_counts[:Interaction], " reified interactions), ", sm.n_relations, " directed edges.")
println(prov_audit)
provenance_audit_table(mpa_kg)
```

    MPA KG: 39 entities (11 nodes + 28 reified interactions), 112 directed edges.
    ProvenanceAudit(:mpa_management, entities=39/39, edges=112/112, complete=true)

| Evidence Grade | Entities | Edges | Total Entries | Share (%) |
|:---|---:|---:|---:|---:|
| `:empirical` | 0 | 0 | 0 | 0.0% |
| `:meta_analysis` | 0 | 0 | 0 | 0.0% |
| `:proxy_taxon` | 0 | 0 | 0 | 0.0% |
| `:expert_elicitation` | 39 | 112 | 151 | 100.0% |
| `:knowledge_gap` | 0 | 0 | 0 | 0.0% |
| **Total (attributed)** | 39/39 | 112/112 | 151/151 | 100.0% (`complete = true`) |

``` julia
png_figure(provenance_breakdown_plot(mpa_kg; title = "MPA Socio-Ecological bbnet KG: Per-Entry Provenance"))
```

<div id="fig-mpa-provenance">

![](04_mpa_socioecological_bbnet_kg_files/figure-commonmark/fig-mpa-provenance-output-1.png)

Figure 1: Per-entry `ModelProvenance` evidence-grade breakdown for
`bbnet_to_kg(mpa_bbnet())`. Every one of the 39 entities and 112
directed edges is graded `:expert_elicitation` (100% attributed, zero
`:empirical` stock parameters), documenting transparently that all
downstream inference is conditional on a single expert-elicited mental
model.

</div>

Spot checks via `entity_provenance`, `edge_provenance`, and
provenance-enforced `validate_graph` confirm complete attribution and
fail-closed detection of both invalid weights and unattributed entries:

``` julia
spot_mpa = [
    ("Node `:lobster_fishery`", entity_provenance(mpa_kg, :lobster_fishery)),
    ("Node `:revenue`", entity_provenance(mpa_kg, :revenue)),
    ("Edge `lobster_fishery --facilitates--> revenue`", edge_provenance(mpa_kg, :lobster_fishery, :facilitates, :revenue)),
    ("Edge `lobster_fishery --suppresses--> lobster`", edge_provenance(mpa_kg, :lobster_fishery, :suppresses, :lobster)),
]
md_table(
    ["Graph Entry", "Grade", "Uncertainty Axis", "Citation Key", "DOI"],
    [[lbl, p.grade, p.uncertainty_axis, p.citation_key, p.doi] for (lbl, p) in spot_mpa],
)

mpa_bad = copy(mpa_kg)
set_property!(mpa_bad, :interaction_1, :weight, 6)
add_entity!(mpa_bad, :unattributed_patrol, :Node; label = "Unattributed Patrol", properties = (role = :Governance,))
rep_bad = validate_graph(mpa_bad)
println("Baseline MPA KG conforms: ", validate_graph(mpa_kg).conforms)
println("Perturbed MPA KG conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Baseline MPA KG conforms: true
    Perturbed MPA KG conforms: false (2 violations):
      - [weight] Property :weight on :interaction_1 = 6 exceeds max_value 4.0
      - [provenance] Entity :unattributed_patrol is missing required EntryProvenance

## 2. Datalog Governance & Spillover Cascades

Stratified `Datalog.jl` traces two-step facilitation and suppression
pathways connecting fishery levers to non-target ecological and
recreational stakeholders, with minimal-depth proof trees and
conservative `:expert_elicitation` provenance inheritance upon
materialisation:

``` julia
mpa_rules = """
indirect_facilitates(X, Z) :- facilitates(X, Y), facilitates(Y, Z), X != Z.
indirect_facilitates(X, Z) :- suppresses(X, Y), suppresses(Y, Z), X != Z.
indirect_suppresses(X, Z) :- facilitates(X, Y), suppresses(Y, Z), X != Z.
indirect_suppresses(X, Z) :- suppresses(X, Y), facilitates(Y, Z), X != Z.
fishery_spillover_suppression(F, Target) :- role(F, Fishery), indirect_suppresses(F, Target).
"""

dl_mpa = reason_datalog(mpa_kg, mpa_rules; track_provenance = true)
lob_supp = sort([t[2] for t in Datalog.facts(dl_mpa, :indirect_suppresses) if t[1] === :lobster_fishery])
lob_fac = sort([t[2] for t in Datalog.facts(dl_mpa, :indirect_facilitates) if t[1] === :lobster_fishery])
fin_fac = sort([t[2] for t in Datalog.facts(dl_mpa, :indirect_facilitates) if t[1] === :finfish_fishery])

println("Lobster fishery indirect suppressions: ", join(lob_supp, ", "))
println("Lobster fishery indirect facilitations: ", join(lob_fac, ", "))
println("Finfish fishery indirect facilitations: ", join(fin_fac, ", "))
println("\nProof tree for indirect_suppresses(lobster_fishery, divers):")
println(explain_derivation(dl_mpa, :indirect_suppresses, :lobster_fishery, :divers))

mpa_mat = copy(mpa_kg)
n_is = materialize_datalog!(mpa_mat, dl_mpa, :indirect_suppresses)
p_is = edge_provenance(mpa_mat, :lobster_fishery, :indirect_suppresses, :divers)
println("Materialised ", n_is, " :indirect_suppresses edges; lobster_fishery -> divers grade = ", p_is.grade, " (complete = ", provenance_audit(mpa_mat).complete, ").")
```

    Lobster fishery indirect suppressions: divers
    Lobster fishery indirect facilitations: lobster, snails, spiny_lobster
    Finfish fishery indirect facilitations: lobster_recruitment

    Proof tree for indirect_suppresses(lobster_fishery, divers):
    indirect_suppresses(lobster_fishery, divers) [rule 4]
      suppresses(lobster_fishery, spiny_lobster) [EDB]
      facilitates(spiny_lobster, divers) [EDB]
    Materialised 18 :indirect_suppresses edges; lobster_fishery -> divers grade = expert_elicitation (complete = true).

## 3. Stafford `bbnet_propagate` Scenarios & Sign-Corrected Exact ProbLog

We evaluate four contrasting MPA governance scenarios under Stafford et
al. (2015) `bbnet_propagate`:

- **No Potting** (`lobster_fishery = -4`),
- **No Take Zone** (`lobster_fishery = -4, finfish_fishery = -4`),
- **No Take + Dive-Tourism Promotion**
  (`lobster_fishery = -4, finfish_fishery = -4, divers = +3`),
- **Intense Fishing Pressure**
  (`lobster_fishery = +3, finfish_fishery = +3`).

Alongside the heuristic propagation, sign-corrected exact `ProbLog`
(`bbnet_to_problog`) quantifies direct and multi-hop signed pathway
probabilities without the naive `scale_to_prob` sign inversion:

``` julia
mpa_sc = Dict(mpa_scenarios())
res_nopot = bbnet_propagate(mpa, mpa_sc[:no_potting]; iterations = 4)
res_notake = bbnet_propagate(mpa, mpa_sc[:no_take]; iterations = 4)
res_ecotour = bbnet_propagate(
    mpa,
    Dict(:lobster_fishery => -4, :finfish_fishery => -4, :divers => 3);
    iterations = 4,
)
res_pressure = bbnet_propagate(
    mpa,
    Dict(:lobster_fishery => 3, :finfish_fishery => 3);
    iterations = 4,
)

md_table(
    ["MPA Node", "No Potting (Δ)", "No Take (Δ)", "No Take + Divers (Δ)", "Fishing Pressure (Δ)"],
    [
        [
            mpa.node_labels[i],
            res_nopot.delta_scale[i],
            res_notake.delta_scale[i],
            res_ecotour.delta_scale[i],
            res_pressure.delta_scale[i],
        ] for i in 1:length(mpa.node_ids)
    ];
    digits = 2,
)
```

| MPA Node | No Potting (Δ) | No Take (Δ) | No Take + Divers (Δ) | Fishing Pressure (Δ) |
|:---|---:|---:|---:|---:|
| Lobster fishery | -8 | -8 | -8 | 6 |
| Finfish fishery | 0 | -8 | -8 | 6 |
| Fish density | 0 | 4.8 | 4.8 | -3.6 |
| Seals | 0 | 2.88 | 2.88 | -2.16 |
| Lobster Recruitment | 0 | -1.92 | -1.92 | 1.44 |
| Divers | 4.73 | 4.73 | 6 | -3.65 |
| Spiny lobster | 4.8 | 4.8 | 4.49 | -3.6 |
| Lobster | 6.4 | 6.4 | 5.97 | -4.8 |
| Snails | -4.73 | -4.73 | -4.45 | 3.65 |
| Algae | 1.89 | 1.89 | 1.78 | -1.46 |
| Revenue | -6.4 | -7.26 | -6.77 | 5.74 |

``` julia
mpa_queries = [
    "facilitates(lobster_fishery, revenue)",
    "suppresses(lobster_fishery, lobster)",
    "suppresses(lobster_fishery, spiny_lobster)",
    "indirect_suppression(lobster_fishery, divers)",
    "indirect_facilitation(lobster_fishery, snails)",
    "three_step_suppression(lobster_fishery, algae)",
    "indirect_facilitation(finfish_fishery, lobster_recruitment)",
    "indirect_suppression(finfish_fishery, seals)",
]
mpa_pl = bbnet_to_problog(mpa; queries = mpa_queries)
mpa_pl_res = evaluate_cascade(mpa_pl; exact = true)

md_table(
    ["Signed MPA Pathway Query", "Exact Rational Probability"],
    [[q, mpa_pl_res[q]] for q in mpa_queries];
    digits = 4,
)
```

| Signed MPA Pathway Query | Exact Rational Probability |
|:---|---:|
| facilitates(lobster_fishery, revenue) | 4/5 (0.8) |
| suppresses(lobster_fishery, lobster) | 4/5 (0.8) |
| suppresses(lobster*fishery, spiny*lobster) | 3/5 (0.6) |
| indirect*suppression(lobster*fishery, divers) | 417/625 (0.6672) |
| indirect*facilitation(lobster*fishery, snails) | 417/625 (0.6672) |
| three*step*suppression(lobster_fishery, algae) | 834/3125 (0.2669) |
| indirect*facilitation(finfish*fishery, lobster_recruitment) | 6/25 (0.24) |
| indirect*suppression(finfish*fishery, seals) | 9/25 (0.36) |

``` julia
m_rev = collect(length(mpa.node_ids):-1:1)
m_lbls = mpa.node_labels[m_rev]
ym = collect(1:length(m_lbls))

u1 = Plots.bar(
    ym .- 0.27,
    res_nopot.delta_scale[m_rev];
    orientation = :h,
    bar_width = 0.22,
    color = "#0072B2",
    label = "No Potting",
    yticks = (ym, m_lbls),
    ylims = (0.2, length(m_lbls) + 3.1),
    xlims = (-9.2, 8.6),
    xlabel = "Stafford Δ Scale",
    title = "MPA Governance Scenarios (bbnet)",
    legend = :top,
    legend_columns = 2,
)
Plots.bar!(u1, ym, res_notake.delta_scale[m_rev]; orientation = :h, bar_width = 0.22, color = "#009E73", label = "No Take")
Plots.bar!(u1, ym .+ 0.27, res_pressure.delta_scale[m_rev]; orientation = :h, bar_width = 0.22, color = "#D55E00", alpha = 0.88, label = "Fishing +3")
Plots.plot!(u1, [0.0, 0.0], [0.2, length(m_lbls) + 0.6]; color = "#1A202C", linewidth = 1, label = false)

pl_short = [
    "LobF → Rev (+)",
    "LobF → Lob (-)",
    "LobF → SpLob (-)",
    "LobF → Div (2-)",
    "LobF → Sna (2+)",
    "LobF → Alg (3-)",
    "FinF → LobR (2+)",
    "FinF → Seal (2-)",
]
pl_vals = [Float64(mpa_pl_res[q]) for q in reverse(mpa_queries)]
pl_lbls = reverse(pl_short)
yp = collect(1:length(pl_lbls))

u2 = Plots.bar(
    yp,
    pl_vals;
    orientation = :h,
    bar_width = 0.62,
    color = "#4A6FA5",
    alpha = 0.90,
    legend = false,
    yticks = (yp, pl_lbls),
    ylims = (0.3, length(pl_lbls) + 0.7),
    xlims = (0.0, 1.02),
    xlabel = "Exact ProbLog probability",
    title = "Sign-Corrected MPA Cascade Pathways",
)
for (idx, val) in enumerate(pl_vals)
    Plots.annotate!(u2, val + 0.02, idx, Plots.text(string(round(val; digits = 3)), 8, :left, "#1A202C"))
end

fig1 = Plots.plot(
    u1,
    u2;
    layout = (1, 2),
    size = (980, 470),
    left_margin = 10Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig1)
```

<div id="fig-mpa-scenarios-and-problog">

![](04_mpa_socioecological_bbnet_kg_files/figure-commonmark/fig-mpa-scenarios-and-problog-output-1.png)

Figure 2: Left: Stafford et al. (2015) `bbnet_propagate` Δ-scale
responses across four stylised MPA governance scenarios, illustrating
the trade-off between crustacean/fish recovery and short-term fishery
revenue. Right: exact sign-corrected `ProbLog` pathway probabilities
linking fishing pressure to ecological and stakeholder outcomes.

</div>

## 4. Feedback Loops, ODE Dynamics & Exact Bayesian Counterfactuals

Unlike a simple food chain, `mpa_bbnet()` is densely cyclic:
`CausalLoopDiagrams.jl` identifies **25 distinct directed feedback
loops** across the 11 nodes and 28 links (including predator–prey loops
between `fish_density` and `seals`, bidirectional
crustacean–diver–snail–algae loops, and the
`algae -> lobster_fishery (+3)` habitat feedback). Consequently:

- Converting `mpa_bbnet()` to a static acyclic `BayesianNetwork` via
  `acyclic_bbnet` must remove **8 of the 28 edges (28.6%)** — explicitly
  reported below;
- Preserving all 28 edges in `LogicalEcologicalNetworks.jl`
  (`BooleanNetwork` + continuous `HillCube` ODEs) allows strong
  reinforcing and balancing loops (particularly
  `fish_density -> seals (+3)` and
  `fish_density -> lobster_recruitment (-2)`) to operate continuously
  without Stafford’s monotone update clamp.

``` julia
# 1. CausalLoopDiagrams: enumerate all feedback loops and sample order polytope
cld_mpa = to_causal_loop_diagram(mpa)
rcld_mpa = to_ranked_causal_loop_diagram(mpa; scale_to_3 = true)
op_mpa = sample_rank_magnitudes(rcld_mpa; n_samples = 20, rng = Xoshiro(42))
println(
    "MPA CLD: factors = ", nfactors(cld_mpa),
    ", links = ", nlinks(cld_mpa),
    ", feedback loops = ", length(loops(cld_mpa)),
    ", order-polytope constraints = ", length(order_polytope_constraints(rcld_mpa)),
    ", all 20 samples rank-valid = ", all(W -> verify_rank_order(rcld_mpa, W), op_mpa),
)

# 2. Fail-closed acyclicity check + exact BayesianNetwork counterfactuals
mpa_dag, dropped_mpa = acyclic_bbnet(mpa)
println("\nFeedback edges dropped to form MPA DAG (", length(dropped_mpa), " of 28):")
for (s, t, w) in dropped_mpa
    println("  - ", s, " -> ", t, " (w = ", w, ")")
end

bm_mpa = to_bayesian_network(mpa_dag)
println("Cycle-broken MPA BayesModel is acyclic: ", is_acyclic(bm_mpa))
bm_nopot = do_intervention(bm_mpa, :lobster_fishery => :low)
bm_notake = do_intervention(bm_nopot, :finfish_fishery => :low)
bn_nt_probs = [posterior(bm_notake, id)[:high] for id in mpa.node_ids]
bn_np_probs = [posterior(bm_nopot, id)[:high] for id in mpa.node_ids]

# 3. LogicalEcologicalNetworks: Boolean fixed point, HillCube ODE, and signed ensemble
bn_mpa = to_boolean_network(mpa)
fps_mpa = fixed_points(bn_mpa)
hc_mpa = hill_cube(bn_mpa; n = 4.0, k = 0.5)
u0_notake = Float64[id in (:lobster_fishery, :finfish_fishery) ? 0.05 : 0.50 for id in mpa.node_ids]
traj_nt = simulate_realization(hc_mpa, u0_notake, (0.0, 12.0))
srn_mpa = to_signed_ranked_network(mpa)
ens_mpa = realize_signed_ensemble(srn_mpa; family = :sigmoid_additive, n_samples = 20, rng = Xoshiro(42))
println("Boolean fixed points = ", length(fps_mpa), "; signed ODE ensemble draws = ", length(ens_mpa.realizations))

md_table(
    ["MPA Node", "bbnet No-Take P(↑)", "Exact BN No-Take P(:high)", "Exact BN No-Potting P(:high)", "HillCube No-Take x(12)"],
    [
        [
            mpa.node_labels[i],
            res_notake.final_probs[i],
            bn_nt_probs[i],
            bn_np_probs[i],
            final_abundance(traj_nt, mpa.node_ids[i]),
        ] for i in 1:length(mpa.node_ids)
    ];
    digits = 3,
)
```

    MPA CLD: factors = 11, links = 28, feedback loops = 25, order-polytope constraints = 22, all 20 samples rank-valid = true

    Feedback edges dropped to form MPA DAG (8 of 28):
      - spiny_lobster -> lobster (w = -1)
      - lobster -> spiny_lobster (w = -1)
      - divers -> spiny_lobster (w = -1)
      - snails -> algae (w = -2)
      - seals -> fish_density (w = -2)
      - divers -> lobster (w = -2)
      - spiny_lobster -> snails (w = -3)
      - snails -> lobster (w = 3)
    Cycle-broken MPA BayesModel is acyclic: true
    Boolean fixed points = 1; signed ODE ensemble draws = 20

| MPA Node | bbnet No-Take P(↑) | Exact BN No-Take P(:high) | Exact BN No-Potting P(:high) | HillCube No-Take x(12) |
|:---|---:|---:|---:|---:|
| Lobster fishery | 0.1 | 0.0 | 0.0 | 0.497 |
| Finfish fishery | 0.1 | 0.0 | 0.5 | 0.0 |
| Fish density | 0.74 | 0.8 | 0.5 | 1.0 |
| Seals | 0.644 | 0.68 | 0.5 | 1.0 |
| Lobster Recruitment | 0.404 | 0.38 | 0.5 | 0.0 |
| Divers | 0.736 | 0.551 | 0.639 | 0.007 |
| Spiny lobster | 0.74 | 0.513 | 0.61 | 0.122 |
| Lobster | 0.82 | 0.603 | 0.705 | 0.122 |
| Snails | 0.264 | 0.454 | 0.41 | 0.493 |
| Algae | 0.595 | 0.5 | 0.5 | 0.484 |
| Revenue | 0.137 | 0.058 | 0.275 | 0.524 |

Comparing the columns of that table exposes **three major structural
divergences** that would remain invisible if a single formalism were
treated as authoritative:

1.  **Divergence on `algae` under cycle breaking:** removing
    `snails -> algae (-2)` during DAG construction leaves `algae` with
    zero incoming edges in the Bayesian network, rendering
    `P(algae = :high) = 0.500` completely invariant to fishery closures
    — whereas `bbnet_propagate` predicts an algal increase (`0.595`) via
    reduced snail grazing.
2.  **Attenuation of crustacean recovery under No Take vs. No Potting in
    the Exact BN:** in `bbnet_propagate`, closing finfish trawling in
    addition to lobster potting leaves `lobster` (`0.820`) and
    `spiny_lobster` (`0.740`) unchanged; in the calibrated exact
    Bayesian network, however, closing finfish trawling raises
    `fish_density` (`0.800`) and `seals` (`0.680`) while lowering
    `lobster_recruitment` (`0.380`), pulling `spiny_lobster` down from
    `0.610` (No Potting) to `0.513` (No Take) and `lobster` from `0.705`
    to `0.603`.
3.  **Full reversal of `lobster`, `spiny_lobster`, and `divers` in
    un-clamped `HillCube` ODEs:** when all 28 edges evolve continuously
    without clamping `lobster_fishery` externally, `fish_density` and
    `seals` saturate at `1.0`, `lobster_recruitment` drops to `0.0`, and
    the `algae -> lobster_fishery (+3)` link pulls `lobster_fishery`
    back to `0.497`, driving `lobster` (`0.122`), `spiny_lobster`
    (`0.122`), and `divers` (`0.007`) strongly downward!

``` julia
d_bb_nt = res_notake.final_probs[m_rev] .- 0.5
d_bn_nt = bn_nt_probs[m_rev] .- 0.5

v1 = Plots.bar(
    ym .- 0.18,
    d_bb_nt;
    orientation = :h,
    bar_width = 0.34,
    color = "#0072B2",
    label = "Stafford bbnet (P - 0.5)",
    yticks = (ym, m_lbls),
    ylims = (0.2, length(m_lbls) + 3.1),
    xlims = (-0.58, 0.45),
    xlabel = "Shift from neutral baseline (0.5)",
    title = "No Take Zone: bbnet vs. Exact BN",
    legend = :top,
    legend_columns = 1,
)
Plots.bar!(
    v1,
    ym .+ 0.18,
    d_bn_nt;
    orientation = :h,
    bar_width = 0.34,
    color = "#E69F00",
    alpha = 0.90,
    label = "Exact BayesModel (P - 0.5)",
)
Plots.plot!(v1, [0.0, 0.0], [0.2, length(m_lbls) + 0.6]; color = "#1A202C", linewidth = 1, label = false)

mpa_focal = [
    (:fish_density, "Fish density", "#0072B2", :solid, 3),
    (:seals, "Seals", "#009E73", :dash, 2),
    (:lobster, "Lobster", "#D55E00", :solid, 3),
    (:divers, "Divers", "#CC79A7", :dashdot, 2),
    (:revenue, "Revenue", "#1A202C", :dot, 3),
]
v2 = Plots.plot(;
    xlabel = "Simulation time (t)",
    ylabel = "Normalised state x(t)",
    title = "HillCube ODE Response (All 28 Edges Intact)",
    yticks = 0.0:0.25:1.0,
    ylims = (-0.04, 1.42),
    legend = :top,
    legend_columns = 2,
)
for (sym, lbl, col, ls, lw) in mpa_focal
    Plots.plot!(
        v2,
        traj_nt.t,
        species_trajectory(traj_nt, sym);
        label = lbl,
        color = col,
        linestyle = ls,
        linewidth = lw,
    )
end

fig2 = Plots.plot(
    v1,
    v2;
    layout = (1, 2),
    size = (980, 460),
    left_margin = 10Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig2)
```

<div id="fig-mpa-triangulation">

![](04_mpa_socioecological_bbnet_kg_files/figure-commonmark/fig-mpa-triangulation-output-1.png)

Figure 3: Left: No Take Zone directional shifts relative to neutral
baseline (`0.5`) comparing Stafford `bbnet_propagate` against exact
`BayesianNetworks` inference on the cycle-broken MPA DAG (`8` feedback
edges removed). Right: un-clamped continuous `HillCube` ODE trajectories
(`LogicalEcologicalNetworks.jl`) initialised at low fishery pressure,
illustrating how intact predator–recruitment and algal–fishery feedbacks
reverse lobster and diver trajectories.

</div>

## 5. Per-Entry W3C PROV-O Export

Every node and reified interaction in `mpa_kg` exports its
`:expert_elicitation` grade and primary Stafford et al. (2015) DOI to
W3C PROV-O Turtle:

``` julia
prov_mpa = export_prov_o(mpa_kg)
println("MPA PROV-O export: ", length(split(prov_mpa, '\n')), " lines (", length(prov_mpa), " bytes)\n")
prov_lines = split(prov_mpa, '\n')
idx = findfirst(l -> startswith(l, "ekg:lobster_fishery a prov:Entity"), prov_lines)
if idx !== nothing
    for line in prov_lines[idx:min(idx + 12, length(prov_lines))]
        println("  ", line)
    end
end
```

    MPA PROV-O export: 2963 lines (152449 bytes)

      ekg:lobster_fishery a prov:Entity ;
          rdfs:label "Lobster fishery" ;
          prov:wasDerivedFrom ekg:prov_entity_lobster_fishery ;
          eco:evidenceGrade "expert_elicitation" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:citationKey "StaffordEtAl2015" ;
          eco:doi "10.1111/2041-210X.12411" ;
          eco:source "Stafford et al. (2015) Methods in Ecology and Evolution (bbnet::MPANetwork)" ;
          eco:note "Expert-elicited qualitative Marine Protected Area socio-ecological interaction scores on -4..+4 ordinal scale" .
      
      ekg:prov_entity_lobster_fishery a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "expert_elicitation" ;
          eco:uncertaintyAxis "epistemic" ;

## 6. Limitations of This Model Class & Open-Set Multi-Model Triangulation

Because `mpa_bbnet()` represents one qualitative stakeholder diagram
(`-4..+4`), it omits fundamental bioeconomic, spatial, and institutional
mechanisms that determine whether a real Marine Protected Area succeeds:

- **Age- and size-structured fish and crustacean stocks:** spillover and
  reproductive output depend strongly on big, old, fat, fecund female
  fish (BOFFFFs) and moulting/size classes of *Homarus gammarus* and
  *Palinurus elephas*, which cannot be collapsed into scalar binary
  states.
- **Larval export and spatial spillover kernels:** oceanographic
  advection and reserve geometry determine whether recruitment benefits
  remain inside the reserve or subsidise adjacent fished grounds.
- **Displaced fishing effort and spatial leakage:** closing a reserve
  frequently concentrates potting and trawling effort along MPA
  boundaries (“fishing the line”), altering both regional revenue and
  benthic mortality outside the zone.
- **Compliance and enforcement dynamics:** poaching probability depends
  dynamically on patrol budgets, fine structures, co-management
  legitimacy, and vessel monitoring rather than an exogenous switch.
- **Heterogeneous stakeholder value frames and essentially contested
  objectives:** fishers, recreational divers, conservation NGOs, and
  statutory regulators weigh short-term income, seal recovery, benthic
  integrity, and equity differently — a textbook instance of essentially
  contested ecological concepts (Newman and Peres-Neto 2026).

In an open-set multi-model governance workflow, `mpa_bbnet()` serves
best as a **transparent stakeholder scoping artefact**, triangulated
against complementary `ecorecipes` packages:

- `AdaptiveManagement.jl` for sequential closed-loop quota/closure
  control under learning;
- `DecisionAnalysis.jl` for explicit multi-criteria trade-offs, VOI, and
  precautionary guardrails across competing stakeholder utility
  functions;
- `PopulationViability.jl` and `MatrixProjectionModels.jl` for stage-
  and age-structured fishery stock and marine-mammal demography;
- `EcologicalCausalInference.jl` for quasi-experimental
  Before–After–Control–Impact (BACI) evaluation of real MPA monitoring
  datasets; and
- `ExpertElicitation.jl` for structured elicitation capturing
  inter-stakeholder disagreement rather than collapsing diverse mental
  models into a single weight matrix.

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
