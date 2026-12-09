# Stafford et al. (2015) Rocky Shore and MPA Triangulation
Simon Frost

- [1. Rocky Shore & MPA Networks as Validated Knowledge
  Graphs](#1-rocky-shore--mpa-networks-as-validated-knowledge-graphs)
- [2. Fixing the `RDFLib.jl` Vignette 20 Sign-Inversion Bug in
  ProbLog](#2-fixing-the-rdflibjl-vignette-20-sign-inversion-bug-in-problog)
- [3. Five-Paradigm Triangulation on the Rocky Shore
  Community](#3-five-paradigm-triangulation-on-the-rocky-shore-community)
- [4. MPA Management Network: No Potting vs No Take
  Zone](#4-mpa-management-network-no-potting-vs-no-take-zone)

In participatory marine conservation, Stafford et al. (Stafford et al.
2015) popularized an accessible `-4..+4` interaction-matrix
representation (`bbnet`) for exploring how perturbations cascade through
species and socio-ecological management networks. Because `bbnet`’s
iterative update rule is a heuristic rather than exact Bayesian
inference, robust ecological decision support demands **multi-paradigm
triangulation**.

This vignette builds both Stafford et al. (2015) benchmarks — the
**9-species Rocky Shore community** (19 interactions) and the **11-node
MPA Management Network** (28 interactions) — and triangulates them side
by side across **five independent formalisms**:

1.  **Typed KG + SHACL `-4..+4` contract validation + `Datalog.jl`**
    cascades;
2.  **Faithful Stafford et al. (2015) `bbnet_propagate`** heuristic
    perturbation updates;
3.  **Sign-corrected exact `Rational{BigInt}` `ProbLog.jl`**
    (`bbnet_to_problog`), explicitly diagnosing and fixing the
    sign-inversion bug of naive `scale_to_prob` encodings;
4.  **`CausalLoopDiagrams.jl` & `LogicalEcologicalNetworks.jl`**
    feedback-loop, order-polytope, Boolean attractor, and continuous
    `HillCube` ODE dynamics; and
5.  **Genuine exact Bayesian inference** (`BayesianNetworks.jl` +
    `BayesianNetworkInference.jl`) via calibrated logistic-odds CPTs
    (`to_bayesian_network`).

## 1. Rocky Shore & MPA Networks as Validated Knowledge Graphs

``` julia
using BayesianNetworkInference: posterior
using BayesianNetworks: do_intervention, is_acyclic, marginal
using CausalLoopDiagrams: loops, nfactors, nlinks, order_polytope_constraints,
    sample_rank_magnitudes, verify_rank_order
using Datalog: Datalog
using EcologicalKnowledgeGraphs
using LogicalEcologicalNetworks: final_abundance, fixed_points, hill_cube,
    realize_signed_ensemble, simulate_realization, species_trajectory
using Random: Xoshiro

rs = rocky_shore_bbnet()
mpa = mpa_bbnet()

rs_kg = bbnet_to_kg(rs)
mpa_kg = bbnet_to_kg(mpa)

println("Rocky Shore KG: ", graph_summary(rs_kg).n_entities, " entities, ", count(!isnothing, rs.interaction_matrix), " interactions; valid = ", validate_graph(rs_kg).conforms)
println("MPA Network KG: ", graph_summary(mpa_kg).n_entities, " entities, ", count(!isnothing, mpa.interaction_matrix), " interactions; valid = ", validate_graph(mpa_kg).conforms)

# Verify SHACL validation rejects weights outside -4..+4
rs_bad = copy(rs_kg)
set_property!(rs_bad, :interaction_1, :weight, -7)
rep_bad = validate_graph(rs_bad)
println("Out-of-range weight (-7) detected: conforms = ", rep_bad.conforms, " -> ", rep_bad.violations[1].message)
```

    Rocky Shore KG: 28 entities, 19 interactions; valid = true
    MPA Network KG: 39 entities, 28 interactions; valid = true
    Out-of-range weight (-7) detected: conforms = false -> Property :weight on :interaction_1 = -7 is below min_value -4.0

Datalog immediately recovers all indirect trophic cascades with
minimal-depth proofs:

``` julia
dl_rs = reason_datalog(
    rs_kg,
    """
    indirect_benefit(X, Z) :- suppresses(X, Y), suppresses(Y, Z), X != Z.
    three_step_suppression(X, W) :- indirect_benefit(X, Z), suppresses(Z, W), X != W.
    """;
    track_provenance = true,
)
println("Dogwhelk indirect benefits: ", join([t[2] for t in Datalog.facts(dl_rs, :indirect_benefit) if t[1] === :dogwhelk], ", "))
println("Proof for indirect_benefit(dogwhelk, green_algae):")
println(explain_derivation(dl_rs, :indirect_benefit, :dogwhelk, :green_algae))
```

    Dogwhelk indirect benefits: biofilm, green_algae, limpet, periwinkle, topshell
    Proof for indirect_benefit(dogwhelk, green_algae):
    indirect_benefit(dogwhelk, green_algae) [rule 1]
      suppresses(dogwhelk, topshell) [EDB]
      suppresses(topshell, green_algae) [EDB]

## 2. Fixing the `RDFLib.jl` Vignette 20 Sign-Inversion Bug in ProbLog

A subtle pitfall when translating a `-4..+4` matrix into ProbLog is
plugging raw negative weights directly into `bbnet_scale_to_prob(w)`
(`-4 -> 0.1`, `-1 -> 0.4`) and emitting `p::suppresses(u, v)`. That
**inverts** interaction strength: the strongest grazing link
(`limpet -> green_algae`, `w = -4`) receives probability **0.1**, while
the weakest link (`dogwhelk -> topshell`, `w = -1`) receives **0.4**!

`bbnet_to_problog` fixes this structurally by separating positive
facilitation (`w > 0 => facilitates(u, v)`) from negative suppression
(`w < 0 => suppresses(u, v)`) using the monotone exact rational
probability `abs(w) // 5` (`±1 => 0.2`, `±2 => 0.4`, `±3 => 0.6`,
`±4 => 0.8`), paired with exact signed cascade rules (`(-)(-) = +`,
`(+)(-) = -`).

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
    [
        [q, res_buggy[q], res_fixed[q]] for q in queries_rs
    ];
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

## 3. Five-Paradigm Triangulation on the Rocky Shore Community

We compare all five formalisms under **Dogwhelk Removal**
(`dogwhelk = -4` / `:low`):

1.  **Stafford `bbnet_propagate`** on the full 19-edge network;
2.  **Exact Bayesian Network**
    (`to_bayesian_network(rs; break_cycles = true)`): because static
    Bayesian networks must be acyclic, `EcologicalKnowledgeGraphs.jl`
    fails closed by default and explicitly reports the three weakest
    grazer-competition feedback edges removed by `acyclic_bbnet`;
3.  **`CausalLoopDiagrams.jl`**: preserves all feedback loops intact and
    samples uniform order-polytope interaction matrices respecting the
    `-3..+3` ordinal strength ranking;
4.  **`LogicalEcologicalNetworks.jl`**: compiles `rs` into a
    `BooleanNetwork` and runs continuous `HillCube` ODE trajectories
    (`n = 4, k = 0.5`).

``` julia
scens_rs = Dict(rocky_shore_scenarios())
prop_dw = bbnet_propagate(rs, scens_rs[:dogwhelk_removal]; iterations = 4)

# 1. Fail-closed acyclicity check + explicit cycle-broken BayesModel
rs_dag, dropped_edges = acyclic_bbnet(rs)
println("Feedback edges dropped to form Rocky Shore DAG (", length(dropped_edges), "): ", dropped_edges)

bm_rs = to_bayesian_network(rs_dag)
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

# 3. LogicalEcologicalNetworks Boolean + continuous HillCube ODE
bn_rs = to_boolean_network(rs)
hc_rs = hill_cube(bn_rs; n = 4.0, k = 0.5)
u0_dw_removed = Float64[id === :dogwhelk ? 0.05 : 0.50 for id in rs.node_ids]
traj_hc = simulate_realization(hc_rs, u0_dw_removed, (0.0, 12.0))
srn_rs = to_signed_ranked_network(rs)
ode_ens = realize_signed_ensemble(srn_rs; family = :sigmoid_additive, n_samples = 20, rng = Xoshiro(42))
println("Boolean fixed points = ", length(fixed_points(bn_rs)), "; signed ODE ensemble draws = ", length(ode_ens.realizations))

md_table(
    ["Species", "bbnet P(↑)", "Exact BN P(:high | do(Dw=low))", "HillCube x(t=12)"],
    [
        [
            rs.node_labels[i],
            prop_dw.final_probs[i],
            bn_probs[i],
            final_abundance(traj_hc, rs.node_ids[i]),
        ] for i in 1:length(rs.node_ids)
    ];
    digits = 3,
)
```

    Feedback edges dropped to form Rocky Shore DAG (3): [(:topshell, :periwinkle, -1), (:topshell, :limpet, -1), (:periwinkle, :limpet, -1)]
    CLD factors = 9, links = 19, feedback loops = 5, order-polytope constraints = 9, all 20 samples rank-valid = true
    Boolean fixed points = 4; signed ODE ensemble draws = 20

Species \| bbnet P(↑) \| Exact BN P(:high \| do(Dw=low)) \| HillCube
x(t=12) \| \|:–\|–:\|–:\|–:\| \| Dogwhelk \| 0.1 \| 0.0 \| 0.0 \| \|
Topshell \| 0.58 \| 0.493 \| 0.904 \| \| Limpet \| 0.66 \| 0.7 \| 1.0 \|
\| Periwinkle \| 0.66 \| 0.603 \| 0.122 \| \| Barnacle \| 0.74 \| 0.8 \|
1.0 \| \| Green Algae \| 0.32 \| 0.331 \| 0.094 \| \| Biofilm \| 0.32 \|
0.359 \| 0.094 \| \| Coralline Algae \| 0.608 \| 0.601 \| 0.984 \| \|
Fucoid Algae \| 0.536 \| 0.534 \| 0.984 \|

``` julia
rev_idx = collect(length(rs.node_ids):-1:1)
sp_lbls = rs.node_labels[rev_idx]
d_bbnet = prop_dw.final_probs[rev_idx] .- 0.5
d_bn = bn_probs[rev_idx] .- 0.5
y_sp = collect(1:length(sp_lbls))

t1 = Plots.bar(
    y_sp .- 0.18,
    d_bbnet;
    orientation = :h,
    bar_width = 0.34,
    color = "#1F6AA5",
    label = "Stafford bbnet (P - 0.5)",
    yticks = (y_sp, sp_lbls),
    ylims = (-1.6, length(sp_lbls) + 0.7),
    xlims = (-0.56, 0.42),
    xlabel = "Shift from neutral baseline (0.5)",
    title = "Dogwhelk Removal: bbnet vs Exact BN",
    legend = :bottomleft,
)
Plots.bar!(
    t1,
    y_sp .+ 0.18,
    d_bn;
    orientation = :h,
    bar_width = 0.34,
    color = "#D97706",
    alpha = 0.88,
    label = "Exact BayesModel (P - 0.5)",
)
Plots.plot!(t1, [0.0, 0.0], [-1.6, length(sp_lbls) + 0.7]; color = "#1A202C", linewidth = 1.2, label = false)

focal = [
    (:dogwhelk, "Dogwhelk (removed)", "#1A202C", :dash, 2.4),
    (:limpet, "Limpet (grazer)", "#2E8B57", :solid, 2.8),
    (:barnacle, "Barnacle (prey)", "#1F6AA5", :dot, 3.0),
    (:green_algae, "Green Algae", "#C0392B", :solid, 2.4),
    (:coralline_algae, "Coralline Algae", "#8E44AD", :dashdot, 2.4),
]
t2 = Plots.plot(;
    xlabel = "Simulation time (t)",
    ylabel = "Normalized abundance x(t)",
    title = "HillCube ODE Response (Dogwhelk Removed)",
    ylims = (-0.04, 1.08),
    legend = (0.52, 0.56),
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

fig1 = Plots.plot(
    t1,
    t2;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 9Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig1)
```

<div id="fig-rocky-shore-triangulation">

![](03_bbnet_rocky_shore_and_mpa_triangulation_files/figure-commonmark/fig-rocky-shore-triangulation-output-1.png)

Figure 1: Left: directional response under dogwhelk removal comparing
Stafford et al. (2015) heuristic `bbnet_propagate` (`P - 0.5`) against
exact Bayesian inference on the calibrated Rocky Shore DAG
(`P(:high | do(dogwhelk=:low)) - 0.5`). Right: continuous `HillCube` ODE
trajectories (`LogicalEcologicalNetworks.jl`) following dogwhelk
removal.

</div>

## 4. MPA Management Network: No Potting vs No Take Zone

Finally, we evaluate both Stafford et al. (2015) MPA closure policies
(`no_potting` and `no_take`) and visualise the contrast alongside our
sign-corrected ProbLog diagnostic.

``` julia
mpa_sc = Dict(mpa_scenarios())
res_nopot = bbnet_propagate(mpa, mpa_sc[:no_potting]; iterations = 4)
res_notake = bbnet_propagate(mpa, mpa_sc[:no_take]; iterations = 4)

mpa_pl = bbnet_to_problog(
    mpa;
    queries = [
        "facilitates(lobster_fishery, revenue)",
        "suppresses(lobster_fishery, lobster)",
        "indirect_suppression(lobster_fishery, divers)",
        "indirect_facilitation(lobster_fishery, snails)",
    ],
)
mpa_pl_res = evaluate_cascade(mpa_pl; exact = true)

md_table(
    ["MPA Node", "No Potting (Δ Scale)", "No Take Zone (Δ Scale)"],
    [
        [mpa.node_labels[i], res_nopot.delta_scale[i], res_notake.delta_scale[i]]
        for i in 1:length(mpa.node_ids)
    ];
    digits = 2,
)
```

| MPA Node            | No Potting (Δ Scale) | No Take Zone (Δ Scale) |
|:--------------------|---------------------:|-----------------------:|
| Lobster fishery     |                   -8 |                     -8 |
| Finfish fishery     |                    0 |                     -8 |
| Fish density        |                    0 |                    4.8 |
| Seals               |                    0 |                   2.88 |
| Lobster Recruitment |                    0 |                  -1.92 |
| Divers              |                 4.73 |                   4.73 |
| Spiny lobster       |                  4.8 |                    4.8 |
| Lobster             |                  6.4 |                    6.4 |
| Snails              |                -4.73 |                  -4.73 |
| Algae               |                 1.89 |                   1.89 |
| Revenue             |                 -6.4 |                  -7.26 |

``` julia
m_rev = collect(length(mpa.node_ids):-1:1)
m_lbls = mpa.node_labels[m_rev]
ym = collect(1:length(m_lbls))

u1 = Plots.bar(
    ym .- 0.18,
    res_nopot.delta_scale[m_rev];
    orientation = :h,
    bar_width = 0.34,
    color = "#4A6FA5",
    label = "No Potting",
    yticks = (ym, m_lbls),
    ylims = (0.2, length(m_lbls) + 0.7),
    xlims = (-9.0, 8.2),
    xlabel = "Stafford Δ Scale",
    title = "MPA Fishery Closure Scenarios",
    legend = :bottomright,
)
Plots.bar!(
    u1,
    ym .+ 0.18,
    res_notake.delta_scale[m_rev];
    orientation = :h,
    bar_width = 0.34,
    color = "#2E8B57",
    alpha = 0.88,
    label = "No Take Zone",
)
Plots.plot!(u1, [0.0, 0.0], [0.2, length(m_lbls) + 0.7]; color = "#1A202C", linewidth = 1.2, label = false)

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

u2 = Plots.bar(
    xq .- 0.18,
    v_bug;
    bar_width = 0.34,
    color = "#C0392B",
    alpha = 0.82,
    label = "Naive buggy scale_to_prob",
    xticks = (xq, short_q),
    tickfontsize = 8,
    xlims = (0.4, 5.6),
    ylims = (0.0, 1.12),
    ylabel = "Exact ProbLog probability",
    title = "Fixing the ProbLog Sign-Inversion Bug",
    legend = :topright,
)
Plots.bar!(
    u2,
    xq .+ 0.18,
    v_fix;
    bar_width = 0.34,
    color = "#2E8B57",
    label = "Sign-corrected bbnet_to_problog",
)

fig2 = Plots.plot(
    u1,
    u2;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 9Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig2)
```

<div id="fig-mpa-and-sign-fix">

![](03_bbnet_rocky_shore_and_mpa_triangulation_files/figure-commonmark/fig-mpa-and-sign-fix-output-1.png)

Figure 2: Left: Stafford et al. (2015) MPA node Δ-scale responses under
No Potting (lobster closure) vs No Take Zone (both fisheries closed).
Right: direct comparison of the broken naive `scale_to_prob` ProbLog
encoding against sign-corrected `bbnet_to_problog` exact probabilities.

</div>

<div id="refs" class="references csl-bib-body hanging-indent">

<div id="ref-StaffordEtAl2015" class="csl-entry">

Stafford, Richard, Rachel L. Williams, and Roger J. H. Herbert. 2015.
“Simple, Intuitive and Accessible Bayesian Belief Network Software for
Non-Specialists.” *Methods in Ecology and Evolution* 6 (9): 1065–71.
<https://doi.org/10.1111/2041-210X.12411>.

</div>

</div>
