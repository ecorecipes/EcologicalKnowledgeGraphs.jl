# Tree Flowering-Time Regulatory Network & Seed-Priming Knowledge Graph
Simon Frost

- [1. Loading the Flowering & Seed-Priming KG & Per-Entry Provenance
  Audit](#1-loading-the-flowering--seed-priming-kg--per-entry-provenance-audit)
- [2. SHACL Contract Validation, Trait Overview & Stratified Datalog
  Screening](#2-shacl-contract-validation-trait-overview--stratified-datalog-screening)
- [3. Contrasting Three Model Classes on the Same 9-Gene FLOR-ID
  System](#3-contrasting-three-model-classes-on-the-same-9-gene-flor-id-system)
- [4. Exact ProbLog Seed-Priming Scenarios, Hydration-Window Sensitivity
  & Conditional
  VOI](#4-exact-problog-seed-priming-scenarios-hydration-window-sensitivity--conditional-voi)
- [5. Per-Entry W3C PROV-O Export](#5-per-entry-w3c-prov-o-export)
- [6. Limitations of This Model Class & Open-Set Multi-Model
  Triangulation](#6-limitations-of-this-model-class--open-set-multi-model-triangulation)

> **Scope and Epistemic Status.** This vignette analyses a single
> knowledge graph (`flowering_and_seed_kg()`), its companion signed
> regulatory network projection (`flowering_regulatory_bbnet()`), and a
> small propositional ProbLog seed-priming model
> (`seed_priming_problog()`). It is **not** an authoritative
> tree-breeding design, a physiological phenology simulator, or an
> operational silvicultural forecast. Notably, **60.5% of all graph
> entries (46 of 76)** carry `ModelProvenance` grade `:proxy_taxon`
> because the 9-gene *Arabidopsis thaliana* **FLOR-ID** regulatory
> topology (Bouché et al. 2016) and **KnetMiner** cross-species
> orthology links (Hassani-Pak et al. 2021) are projected onto temperate
> UK forest trees rather than derived from species-specific tree
> ChIP-seq or perturbation experiments. A further **15.8% (12 of 76)**
> carry `:knowledge_gap` — representing exploratory reversible
> `FT`/`TFL1` flowering-acceleration and recalcitrant seed-priming
> protocols aligned with public ARIA TA1 accelerated tree-flowering and
> resilient seed-priming concepts (labelled in the graph as *Rothamsted
> Flowering Time* and *Kew SPEED*) — alongside **15 `:empirical` entries
> (19.7%)** from FLOR-ID and the **Kew/SER Seed Information Database
> (SID)** and **3 `:expert_elicitation` entries (4.0%)** for orthodox
> seed priming. Every entity, edge, and derived relation exposes its
> provenance explicitly so model-transfer assumptions remain auditable.

Long juvenile phases — spanning 15 to 40 years in UK canopy trees such
as English oak (*Quercus robur*), European beech (*Fagus sylvatica*),
and common ash (*Fraxinus excelsior*) — impose a fundamental bottleneck
on selective breeding for pest, pathogen, and drought resilience, whilst
recalcitrant seeds such as oak acorns cannot be cryopreserved or dried
using conventional orthodox seed-bank protocols. Public ARIA TA1
research directions exploring reversible flowering-time acceleration
(*FastTrees* / *Rothamsted Flowering Time*) and controlled pre-sowing
seed priming (*SmartSeeds* / *Kew SPEED*) motivate formalising both the
conserved floral-transition network and species-specific seed storage
constraints in one transparent knowledge structure.

This standalone vignette focuses exclusively on
`flowering_and_seed_kg()` and its companion projection
`flowering_regulatory_bbnet()`, demonstrating:

1.  **Per-entry provenance auditing** exposing the heavy `:proxy_taxon`
    and `:knowledge_gap` share alongside `:empirical` database records
    and `:expert_elicitation` links;
2.  **SHACL-style contract validation (`require_provenance = true`)**,
    multi-hop property-path queries, and stratified `Datalog.jl`
    reasoning with derivation proof trees and weakest-premise provenance
    materialisation (Abiteboul et al. 1995);
3.  **Explicit multi-model comparison on the same 9-gene regulatory
    system**, contrasting static knowledge-graph path reachability,
    discrete `LogicalEcologicalNetworks.jl` Boolean attractors
    (`fixed_points`), and continuous `HillCube` ODE trajectories under
    competing vernalisation and photoperiod regimes;
4.  **Exact `Rational{BigInt}` `ProbLog.jl` seed-priming cascades**
    (`seed_priming_problog`; (De Raedt et al. 2007)) paired with a
    parametric sensitivity sweep over the uncalibrated recalcitrant
    acorn priming hydration window and model-conditional
    `DecisionAnalysis.jl` VOI and safety guardrails; and
5.  **Per-entry W3C PROV-O export** and an explicit audit of
    tree-physiology and quantitative-genetics mechanisms omitted by this
    model class.

## 1. Loading the Flowering & Seed-Priming KG & Per-Entry Provenance Audit

``` julia
using Datalog: Datalog
using DecisionAnalysis: ChanceGuardrail, Experiment, MaxExpectedUtility, decide, evpi,
    evsi, first_choice, guardrail_audit
using EcologicalKnowledgeGraphs
using LogicalEcologicalNetworks: final_abundance, fixed_points, hill_cube,
    simulate_realization, species_trajectory
using ProbLog: ProbLog

g_fl, vs_fl = flowering_and_seed_kg()
sm = graph_summary(g_fl)
prov_audit = assert_complete_provenance(g_fl)

md_table(
    ["Entity Class", "Count", "Summary"],
    [
        [
            ":FloweringGene",
            sm.entity_counts[:FloweringGene],
            "9 core FLOR-ID genes (`CO`, `FRI`, `FLC`, `SVP`, `FT`, `TFL1`, `SOC1`, `LFY`, `AP1`)",
        ],
        [
            ":TreeSpecies",
            sm.entity_counts[:TreeSpecies],
            "6 UK forest trees with Kew/SER SID storage, germination, and juvenile-phase traits",
        ],
        [
            ":Intervention",
            sm.entity_counts[:Intervention],
            "Reversible `FT`/`TFL1` acceleration and SPEED controlled seed drought priming",
        ],
    ],
)
```

| Entity Class | Count | Summary |
|:---|---:|---:|
| :FloweringGene | 9 | 9 core FLOR-ID genes (`CO`, `FRI`, `FLC`, `SVP`, `FT`, `TFL1`, `SOC1`, `LFY`, `AP1`) |
| :TreeSpecies | 6 | 6 UK forest trees with Kew/SER SID storage, germination, and juvenile-phase traits |
| :Intervention | 2 | Reversible `FT`/`TFL1` acceleration and SPEED controlled seed drought priming |

Auditing every entity and directed edge confirms 100% attribution
(`complete = true`) and immediately surfaces why this graph is an
exploratory cross-taxon transfer model rather than an empirical
forest-tree regulatory atlas:

``` julia
println(prov_audit)
provenance_audit_table(g_fl)
```

    ProvenanceAudit(:flowering_and_seed_ta1, entities=17/17, edges=59/59, complete=true)

| Evidence Grade | Entities | Edges | Total Entries | Share (%) |
|:---|---:|---:|---:|---:|
| `:empirical` | 15 | 0 | 15 | 19.7% |
| `:meta_analysis` | 0 | 0 | 0 | 0.0% |
| `:proxy_taxon` | 0 | 46 | 46 | 60.5% |
| `:expert_elicitation` | 0 | 3 | 3 | 4.0% |
| `:knowledge_gap` | 2 | 10 | 12 | 15.8% |
| **Total (attributed)** | 17/17 | 59/59 | 76/76 | 100.0% (`complete = true`) |

``` julia
png_figure(provenance_breakdown_plot(g_fl; title = "Flowering-Time & Seed-Priming KG: Per-Entry Provenance"))
```

<div id="fig-flowering-provenance">

<img
src="06_flowering_time_and_seed_priming_kg_files/figure-commonmark/fig-flowering-provenance-output-1.png"
width="1716" height="836" />

Figure 1: Per-entry `ModelProvenance` evidence-grade breakdown for
`flowering_and_seed_kg()` across all 17 entities and 59 directed edges
(76 entries total). Whilst gene definitions and UK tree seed-trait nodes
are `:empirical` (15/76), all 46 regulatory and cross-species orthology
edges carry `:proxy_taxon` (60.5%), orthodox SPEED priming links carry
`:expert_elicitation` (3/76), and candidate flowering-acceleration and
recalcitrant priming entries are explicitly flagged `:knowledge_gap`
(12/76).

</div>

Inspecting concrete entries via `entity_provenance` and
`edge_provenance` contrasts empirical trait records against
cross-species regulatory proxies and open hydration-window knowledge
gaps:

``` julia
spot_fl = [
    ("Entity `:quercus_robur`", entity_provenance(g_fl, :quercus_robur)),
    ("Edge `flc --represses--> ft`", edge_provenance(g_fl, :flc, :represses, :ft)),
    ("Edge `quercus_robur --has_ortholog_gene--> ft`", edge_provenance(g_fl, :quercus_robur, :has_ortholog_gene, :ft)),
    ("Edge `speed_drought_priming --applicable_to_tree--> betula_pendula`", edge_provenance(g_fl, :speed_drought_priming, :applicable_to_tree, :betula_pendula)),
    ("Entity `:reversible_ft_acceleration`", entity_provenance(g_fl, :reversible_ft_acceleration)),
    ("Edge `speed_drought_priming --applicable_to_tree--> quercus_robur`", edge_provenance(g_fl, :speed_drought_priming, :applicable_to_tree, :quercus_robur)),
]

md_table(
    ["Graph Entry", "Grade", "Gap Class", "Citation Key", "Source Summary"],
    [[lbl, p.grade, p.gap_class, p.citation_key, p.source] for (lbl, p) in spot_fl],
)
```

| Graph Entry | Grade | Gap Class | Citation Key | Source Summary |
|:---|---:|---:|---:|---:|
| Entity `:quercus_robur` | `:empirical` | — | KewSID | Kew / SER Seed Information Database (SID) & TreeGenes |
| Edge `flc --represses--> ft` | `:proxy_taxon` | — | BoucheEtAl2016 | FLOR-ID Arabidopsis regulatory topology transferred to UK forest trees |
| Edge `quercus_robur --has_ortholog_gene--> ft` | `:proxy_taxon` | — | HassaniPakEtAl2021 | KnetMiner / FLOR-ID cross-species orthology projection |
| Edge `speed_drought_priming --applicable_to_tree--> betula_pendula` | `:expert_elicitation` | — | ARIATA1KewSPEED | Kew SPEED seed-priming protocol (orthodox tree seed context) |
| Entity `:reversible_ft_acceleration` | `:knowledge_gap` | `:structural` | ARIATA1RothamstedFlowering | Candidate reversible FT/TFL1 flowering acceleration protocol |
| Edge `speed_drought_priming --applicable_to_tree--> quercus_robur` | `:knowledge_gap` | `:parametric` | ARIATA1KewSPEED | Kew SPEED priming candidate (recalcitrant/intermediate tree seed hydration gap) |

## 2. SHACL Contract Validation, Trait Overview & Stratified Datalog Screening

The `ValidationSchema` returned alongside `flowering_and_seed_kg()`
enforces both ecological integrity (every `:TreeSpecies` must carry
valid Kew/SER SID trait ranges and link to conserved flowering-time
orthologs) and mandatory per-entry attribution
(`require_provenance = true`):

``` julia
println("Baseline Flowering & Seed KG conforms (schema + provenance): ", validate_graph(g_fl, vs_fl).conforms)

g_bad = copy(g_fl)
add_entity!(
    g_bad,
    :unscreened_conifer,
    :TreeSpecies;
    label = "Unattributed Conifer",
    properties = (
        common_name = "Unattributed Conifer",
        latin_name = "Conifera sp.",
        seed_storage = :orthodox,
        desiccation_tolerant = true,
        germ_temp_opt_c = 18.0,
        generation_time_yr = 30,
        speed_priming_compatible = true,
    ),
)
rep_bad = validate_graph(g_bad, vs_fl)
println("With unattributed tree lacking ortholog links — conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Baseline Flowering & Seed KG conforms (schema + provenance): true
    With unattributed tree lacking ortholog links — conforms: false (2 violations):
      - [has_ortholog_gene] Entity :unscreened_conifer has 0 :has_ortholog_gene link(s), fewer than min_count = 1
      - [provenance] Entity :unscreened_conifer is missing required EntryProvenance

Summarising the six UK forest trees highlights the dual bottleneck of
long juvenile phases (up to 40 years in *Fagus sylvatica* and 25 years
in *Quercus robur*) and desiccation sensitivity in recalcitrant and
intermediate species:

``` julia
trees_sorted = sort(
    entities(g_fl; kind = :TreeSpecies);
    by = e -> e.properties[:generation_time_yr],
    rev = true,
)

md_table(
    ["UK Tree Species", "Latin Name", "Seed Storage", "Desiccation Tolerant", "Opt. Germ. (°C)", "Juvenile Phase (yr)"],
    [
        [
            e.label,
            "*" * e.properties[:latin_name] * "*",
            e.properties[:seed_storage],
            e.properties[:desiccation_tolerant],
            e.properties[:germ_temp_opt_c],
            e.properties[:generation_time_yr],
        ] for e in trees_sorted
    ];
    digits = 1,
)
```

| UK Tree Species | Latin Name | Seed Storage | Desiccation Tolerant | Opt. Germ. (°C) | Juvenile Phase (yr) |
|:---|---:|---:|---:|---:|---:|
| European Beech | *Fagus sylvatica* | `:intermediate` | no | 10 | 40 |
| English Oak | *Quercus robur* | `:recalcitrant` | no | 20 | 25 |
| Sycamore | *Acer pseudoplatanus* | `:recalcitrant` | no | 5 | 20 |
| Common Ash | *Fraxinus excelsior* | `:orthodox` | yes | 15 | 18 |
| Scots Pine | *Pinus sylvestris* | `:orthodox` | yes | 20 | 15 |
| Silver Birch | *Betula pendula* | `:orthodox` | yes | 20 | 8 |

Multi-hop property paths (`one_or_more(:activates)`) and stratified
`Datalog.jl` rules trace upstream floral activators
(`CO -> FT -> SOC1 -> LFY -> AP1`), identify trees facing both long
juvenile phases (`>= 15` years) and recalcitrant/intermediate seed
storage constraints, and verify weakest-premise provenance propagation
under `materialize_datalog!`:

``` julia
co_downstream = path_query(g_fl, :co, one_or_more(:activates))
flc_targets = path_query(g_fl, :flc, path_seq(EdgeStep(:represses), zero_or_more(:activates)))
println("Genes downstream of CO via pure activation paths: ", co_downstream)
println("Floral cascade genes inhibited downstream of FLC: ", flc_targets)

fl_rules = """
activates_trans(X, Y) :- activates(X, Y).
activates_trans(X, Z) :- activates(X, Y), activates_trans(Y, Z).

repression_cascade(Rep, Tgt) :- represses(Rep, Mid), activates_trans(Mid, Tgt).
repression_cascade(Rep, Tgt) :- represses(Rep, Tgt).

long_juvenile_tree(Tree) :-
    tree_species(Tree),
    generation_time_yr(Tree, Yr),
    Yr >= 15.

desiccation_sensitive_tree(Tree) :-
    tree_species(Tree),
    desiccation_tolerant(Tree, false).

dual_bottleneck_tree(Tree) :-
    long_juvenile_tree(Tree),
    desiccation_sensitive_tree(Tree).

intervention_modulates_ortholog(Intv, Tree) :-
    modulates_gene(Intv, Gene),
    has_ortholog_gene(Tree, Gene),
    applicable_to_tree(Intv, Tree).
"""

dl_fl = reason_datalog(g_fl, fl_rules; track_provenance = true)
dual_trees = sort([t[1] for t in Datalog.facts(dl_fl, :dual_bottleneck_tree)])
flc_floral = sort([t[2] for t in Datalog.facts(dl_fl, :repression_cascade) if t[1] === :flc])
intv_orth = sort(collect(Datalog.facts(dl_fl, :intervention_modulates_ortholog)); by = string)

println("Dual-bottleneck UK trees (juvenile >= 15 yr AND desiccation-sensitive): ", [entity(g_fl, t).label for t in dual_trees])
println("Genes in FLC repression cascade: ", flc_floral)
println("Trees linked to reversible_ft_acceleration via conserved orthologs: ", [entity(g_fl, t[2]).label for t in intv_orth])

println("\nProof tree for CO -> AP1 transitive activation:")
println(explain_derivation(dl_fl, :activates_trans, :co, :ap1))

g_mat = copy(g_fl)
n_act = materialize_datalog!(g_mat, dl_fl, :activates_trans)
n_int = materialize_datalog!(g_mat, dl_fl, :intervention_modulates_ortholog)
p_act = edge_provenance(g_mat, :co, :activates_trans, :ap1)
p_int = edge_provenance(g_mat, :reversible_ft_acceleration, :intervention_modulates_ortholog, :quercus_robur)

println("\nMaterialised edges: ", n_act, " activates_trans, ", n_int, " intervention_modulates_ortholog (complete = ", provenance_audit(g_mat).complete, ").")
println("  co --activates_trans--> ap1:                                       ", p_act.grade)
println("  reversible_ft_acceleration --intervention_modulates_ortholog--> oak: ", p_int.grade, " (gap_class = ", p_int.gap_class, ")")
```

    Genes downstream of CO via pure activation paths: [:ap1, :ft, :lfy, :soc1]
    Floral cascade genes inhibited downstream of FLC: [:ap1, :ft, :lfy, :soc1]
    Dual-bottleneck UK trees (juvenile >= 15 yr AND desiccation-sensitive): ["Sycamore", "European Beech", "English Oak"]
    Genes in FLC repression cascade: [:ap1, :ft, :lfy, :soc1]
    Trees linked to reversible_ft_acceleration via conserved orthologs: ["Sycamore", "European Beech", "Common Ash", "Scots Pine", "English Oak"]

    Proof tree for CO -> AP1 transitive activation:
    activates_trans(co, ap1) [rule 2]
      activates(co, ft) [EDB]
      activates_trans(ft, ap1) [rule 1]
        activates(ft, ap1) [EDB]

    Materialised edges: 14 activates_trans, 5 intervention_modulates_ortholog (complete = true).
      co --activates_trans--> ap1:                                       proxy_taxon
      reversible_ft_acceleration --intervention_modulates_ortholog--> oak: knowledge_gap (gap_class = structural)

Weakest-premise propagation behaves exactly as intended: transitive
FLOR-ID regulatory edges retain `:proxy_taxon` (reflecting the
*Arabidopsis*-to-tree projection), whereas any derived intervention link
touching `:reversible_ft_acceleration` conservatively downgrades to
`:knowledge_gap` (`gap_class = :structural`).

## 3. Contrasting Three Model Classes on the Same 9-Gene FLOR-ID System

Static KG path queries tell us *which* genes can reach `LFY` and `AP1`,
but cannot tell us whether the mutual repression loop between `TFL1` and
`AP1`/`LFY` locks the meristem into a bistable vegetative vs. floral
switch, nor how expression relaxes continuously in time. Here we project
the *exact same* 9-gene FLOR-ID network via
`flowering_regulatory_bbnet()` into two dynamical formalisms in
`LogicalEcologicalNetworks.jl`:

1.  **Discrete Boolean Network (`to_boolean_network`, `fixed_points`)**:
    enumerates all exact steady-state attractors across all $2^3 = 8$
    combinations of exogenous upstream cues `(CO, FRI, SVP)`.
2.  **Continuous `HillCube` ODEs (`hill_cube`,
    `simulate_realization`)**: integrates smooth Hill-function
    regulatory kinetics ($n = 4, k = 0.5$) under two contrasting
    ecological regimes — **photoperiod induction after vernalisation**
    (`CO = 0.95`, `FRI = FLC = SVP = 0.05`) versus **unvernalised
    repression / warm-winter failure** (`CO = 0.95`, `FRI = 0.95`,
    `FLC = 0.90`, `SVP = 0.70`) — plus a **transient `FT` pulse / `TFL1`
    silencing** intervention mimicking reversible flowering
    acceleration.

``` julia
fl_bb = flowering_regulatory_bbnet()
fl_bb_kg = bbnet_to_kg(fl_bb)
fl_bn = to_boolean_network(fl_bb)
fl_fps = fixed_points(fl_bn)
fl_hc = hill_cube(fl_bn; n = 4.0, k = 0.5)

println("FLOR-ID BBNet KG provenance: ", provenance_audit(fl_bb_kg))
println("Total exact Boolean fixed points across 2^3 external (CO, FRI, SVP) states: ", length(fl_fps))

idx_tfl1 = findfirst(==(:tfl1), fl_bb.node_ids)
idx_lfy = findfirst(==(:lfy), fl_bb.node_ids)
idx_ap1 = findfirst(==(:ap1), fl_bb.node_ids)
idx_co = findfirst(==(:co), fl_bb.node_ids)
idx_fri = findfirst(==(:fri), fl_bb.node_ids)
idx_svp = findfirst(==(:svp), fl_bb.node_ids)

n_veg = count(fp -> fp[idx_tfl1] && !fp[idx_lfy] && !fp[idx_ap1], fl_fps)
n_flo = count(fp -> !fp[idx_tfl1] && fp[idx_lfy] && fp[idx_ap1], fl_fps)
println("  Vegetative attractors (TFL1=1, LFY=0, AP1=0): ", n_veg)
println("  Floral attractors     (TFL1=0, LFY=1, AP1=1): ", n_flo)

# Continuous HillCube trajectories under two contrasting regimes
u0_induce = Float64[id === :co ? 0.95 : (id in (:fri, :flc, :svp) ? 0.05 : 0.45) for id in fl_bb.node_ids]
u0_unvern = Float64[
    id === :co ? 0.95 :
        (id === :fri ? 0.95 : (id === :flc ? 0.90 : (id === :svp ? 0.70 : 0.45)))
    for id in fl_bb.node_ids
]
u0_ft_accel = Float64[
    id in (:co, :ft) ? 0.95 :
        (id === :tfl1 ? 0.05 : (id in (:fri, :flc) ? 0.80 : 0.45))
    for id in fl_bb.node_ids
]

traj_induce = simulate_realization(fl_hc, u0_induce, (0.0, 12.0))
traj_unvern = simulate_realization(fl_hc, u0_unvern, (0.0, 12.0))
traj_accel = simulate_realization(fl_hc, u0_ft_accel, (0.0, 12.0))

md_table(
    ["HillCube Regulatory Scenario", "Final FT", "Final SOC1", "Final LFY", "Final AP1", "Final TFL1", "Meristem Fate"],
    [
        [
            "Vernalised + long-day (`CO` high, `FLC` low)",
            final_abundance(traj_induce, :ft),
            final_abundance(traj_induce, :soc1),
            final_abundance(traj_induce, :lfy),
            final_abundance(traj_induce, :ap1),
            final_abundance(traj_induce, :tfl1),
            "Floral commitment",
        ],
        [
            "Unvernalised (`FRI`/`FLC`/`SVP` high, `CO` high)",
            final_abundance(traj_unvern, :ft),
            final_abundance(traj_unvern, :soc1),
            final_abundance(traj_unvern, :lfy),
            final_abundance(traj_unvern, :ap1),
            final_abundance(traj_unvern, :tfl1),
            "Vegetative arrest",
        ],
        [
            "Transient `FT` pulse + `TFL1` suppression (high `FLC`)",
            final_abundance(traj_accel, :ft),
            final_abundance(traj_accel, :soc1),
            final_abundance(traj_accel, :lfy),
            final_abundance(traj_accel, :ap1),
            final_abundance(traj_accel, :tfl1),
            final_abundance(traj_accel, :ap1) > 0.5 ? "Floral lock-in" : "Vegetative",
        ],
    ];
    digits = 3,
)
```

    FLOR-ID BBNet KG provenance: ProvenanceAudit(:flor_id_flowering, entities=25/25, edges=64/64, complete=true)
    Total exact Boolean fixed points across 2^3 external (CO, FRI, SVP) states: 16
      Vegetative attractors (TFL1=1, LFY=0, AP1=0): 8
      Floral attractors     (TFL1=0, LFY=1, AP1=1): 8

| HillCube Regulatory Scenario | Final FT | Final SOC1 | Final LFY | Final AP1 | Final TFL1 | Meristem Fate |
|:---|---:|---:|---:|---:|---:|---:|
| Vernalised + long-day (`CO` high, `FLC` low) | 1.0 | 1.0 | 1.0 | 1.0 | 0.0 | Floral commitment |
| Unvernalised (`FRI`/`FLC`/`SVP` high, `CO` high) | 0.0 | 0.0 | 0.0 | 0.0 | 1.0 | Vegetative arrest |
| Transient `FT` pulse + `TFL1` suppression (high `FLC`) | 0.0 | 0.0 | 1.0 | 1.0 | 0.0 | Floral lock-in |

Comparing the three formalisms on the *same* 9-gene topology exposes
structural properties no single formalism reveals alone:

- **Static KG / Datalog paths** confirm that `CO` activates `AP1` and
  `FLC` represses `FT` and `SOC1`, but cannot resolve signal conflicts
  when both `CO` and `FLC` are active.
- **Discrete Boolean attractors** reveal **exact bistability**: for
  every single one of the 8 external `(CO, FRI, SVP)` configurations,
  *both* a vegetative (`TFL1=1, LFY=0, AP1=0`) and a floral
  (`TFL1=0, LFY=1, AP1=1`) fixed point coexist because the positive
  `LFY <-> AP1` feedback loop and mutual `AP1 -| TFL1` antagonism create
  irreversible meristem lock-in once crossed.
- **Continuous `HillCube` ODEs** resolve the basin boundaries and
  transition timescales: under unvernalised `FRI`/`FLC`/`SVP`
  repression, high `CO` alone cannot flip the switch (`AP1 -> 0.0`,
  `TFL1 -> 1.0`), whereas transient `FT` activation combined with `TFL1`
  suppression pushes the trajectory into the floral basin (`AP1 -> 1.0`,
  `LFY -> 1.0`) even when upstream `FLC` remains elevated — directly
  illustrating both the mechanistic rationale for reversible `FT`/`TFL1`
  protocols and why irreversible floral commitment must be tightly
  controlled in perennial trees.

``` julia
fl_focal = [
    (:ft, "FT", "#0072B2", :solid, 2),
    (:soc1, "SOC1", "#009E73", :dash, 2),
    (:lfy, "LFY", "#CC79A7", :dashdot, 2),
    (:ap1, "AP1", "#E69F00", :solid, 2),
    (:tfl1, "TFL1", "#D55E00", :dot, 3),
]

p1 = Plots.plot(;
    xlabel = "Regulatory time (t)",
    ylabel = "Normalised expression x(t)",
    title = "Vernalised Long-Day Floral Induction",
    ylims = (-0.04, 1.24),
    yticks = 0.0:0.25:1.0,
    legend = :top,
    legend_columns = 3,
)
for (sym, lbl, col, ls, lw) in fl_focal
    Plots.plot!(
        p1,
        traj_induce.t,
        species_trajectory(traj_induce, sym);
        label = lbl,
        color = col,
        linestyle = ls,
        linewidth = lw,
    )
end

p2 = Plots.plot(;
    xlabel = "Regulatory time (t)",
    ylabel = "Normalised expression x(t)",
    title = "Unvernalised Repression (High FLC/SVP)",
    ylims = (-0.04, 1.24),
    yticks = 0.0:0.25:1.0,
    legend = :top,
    legend_columns = 3,
)
for (sym, lbl, col, ls, lw) in fl_focal
    Plots.plot!(
        p2,
        traj_unvern.t,
        species_trajectory(traj_unvern, sym);
        label = lbl,
        color = col,
        linestyle = ls,
        linewidth = lw,
    )
end

fig_fl = Plots.plot(
    p1,
    p2;
    layout = (1, 2),
    size = (980, 440),
    left_margin = 8Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig_fl)
```

<div id="fig-flowering-multimodel-dynamics">

<img
src="06_flowering_time_and_seed_priming_kg_files/figure-commonmark/fig-flowering-multimodel-dynamics-output-1.png"
width="2156" height="968" />

Figure 2: Continuous `LogicalEcologicalNetworks` `HillCube` ODE
trajectories compiled from the 9-gene FLOR-ID
`flowering_regulatory_bbnet()` (`:proxy_taxon`). Left: vernalised
long-day induction (`CO` high, `FRI`/`FLC`/`SVP` low) drives rapid
`FT`/`SOC1` induction and commits the meristem to floral identity
(`AP1`, `LFY -> 1`; `TFL1 -> 0`). Right: unvernalised warm-winter
repression (`FRI`/`FLC`/`SVP` high despite high `CO`) holds `FT` low and
locks the meristem in the vegetative attractor (`TFL1 -> 1`; `AP1`,
`LFY -> 0`).

</div>

## 4. Exact ProbLog Seed-Priming Scenarios, Hydration-Window Sensitivity & Conditional VOI

We next evaluate `seed_priming_problog()` using exact `Rational{BigInt}`
ROBDD inference across four `recalcitrant_seed` × `spring_drought` ×
`speed_priming` regimes. Because the KG’s `EvidenceLedger` explicitly
flags the hydration–dehydration priming window for recalcitrant
*Quercus* acorns as a high-priority `:parametric` knowledge gap
(`gap_recalcitrant_priming_window`), we also sweep the uncalibrated
primed storage-loss probability `p_loss_primed ∈ [0.02, 0.40]` — testing
how badly over-drying or fungal spoilage during priming can erode net
seedling establishment gains.

All probabilities, illustrative nursery priming costs (`0` unprimed
vs. `16` primed units), utility weights (`100` for
`seedling_established`, `-35` for `storage_viability_loss`), EVPI, EVSI,
and guardrail thresholds below are strictly **conditional on this
propositional model and illustrative parameterisation**.

``` julia
sp_prog = seed_priming_problog()
sp_scenarios = [
    :recalc_unprimed_drought => (
        interventions = ["speed_priming" => false],
        evidence = ["recalcitrant_seed" => true, "spring_drought" => true],
    ),
    :recalc_primed_drought => (
        interventions = ["speed_priming" => true],
        evidence = ["recalcitrant_seed" => true, "spring_drought" => true],
    ),
    :ortho_unprimed_drought => (
        interventions = ["speed_priming" => false],
        evidence = ["recalcitrant_seed" => false, "spring_drought" => true],
    ),
    :ortho_primed_drought => (
        interventions = ["speed_priming" => true],
        evidence = ["recalcitrant_seed" => false, "spring_drought" => true],
    ),
]
sp_cmp = compare_policy_scenarios(sp_prog, sp_scenarios; exact = true)

md_table(
    ["Seed Regime (Under Spring Drought)", "P(Storage Loss)", "P(Drought Mortality)", "P(Seedling Established)"],
    [
        [
            lbl,
            sp_cmp[sym, "storage_viability_loss"],
            sp_cmp[sym, "drought_mortality"],
            sp_cmp[sym, "seedling_established"],
        ] for (sym, lbl) in [
            (:recalc_unprimed_drought, "Recalcitrant acorn — Unprimed"),
            (:recalc_primed_drought, "Recalcitrant acorn — SPEED Primed"),
            (:ortho_unprimed_drought, "Orthodox seed — Unprimed"),
            (:ortho_primed_drought, "Orthodox seed — SPEED Primed"),
        ]
    ];
    digits = 4,
)
```

| Seed Regime (Under Spring Drought) | P(Storage Loss) | P(Drought Mortality) | P(Seedling Established) |
|:---|---:|---:|---:|
| Recalcitrant acorn — Unprimed | 1/4 (0.25) | 9/16 (0.5625) | 3/16 (0.1875) |
| Recalcitrant acorn — SPEED Primed | 1/10 (0.1) | 27/100 (0.27) | 63/100 (0.63) |
| Orthodox seed — Unprimed | 1/20 (0.05) | 57/80 (0.7125) | 19/80 (0.2375) |
| Orthodox seed — SPEED Primed | 1/20 (0.05) | 57/200 (0.285) | 133/200 (0.665) |

Now wire the two unconditional nursery decisions (`:unprimed`
vs. `:speed_priming`) across `spring_drought` states into
`DecisionAnalysis.jl` with a `ChanceGuardrail` requiring
`P(seedling_established) >= 3/5` (`60%`) in every spring moisture state,
and run the exact rational sensitivity sweep over recalcitrant priming
storage loss:

``` julia
sp_actions = [
    :unprimed => ["speed_priming" => false],
    :speed_priming => ["speed_priming" => true],
]
dp_sp = kg_decision_problem(
    sp_prog,
    sp_actions,
    ["seedling_established" => 100, "storage_viability_loss" => -35];
    exact = true,
    states = ["spring_drought"],
    action_costs = [:unprimed => 0, :speed_priming => 16],
    baseline = :unprimed,
)
meu_sp = decide(dp_sp, MaxExpectedUtility())
v_sp_evpi = evpi(dp_sp)
exp_sp = Experiment(
    Rational{BigInt}[4 // 5 1 // 5; 1 // 5 4 // 5];
    signals = [:forecast_dry_spring, :forecast_wet_spring],
    states = dp_sp.payoff.states,
)
v_sp_evsi = evsi(dp_sp, exp_sp)

dp_sp_est = kg_decision_problem(
    sp_prog,
    sp_actions,
    ["seedling_established" => 1];
    exact = true,
    states = ["spring_drought"],
)
gr_est = ChanceGuardrail(:establishment_floor, dp_sp_est.payoff, 3 // 5, 1 // 1)
aud_sp = guardrail_audit(dp_sp, [gr_est])

md_table(
    ["Conditional Decision Quantity (Illustrative Priors)", "Exact Value"],
    [
        ["Unconstrained MEU action (model-conditional)", first_choice(meu_sp)],
        ["Exact EVPI (resolve spring drought state)", v_sp_evpi],
        ["Exact EVSI (80%-accurate spring drought forecast)", v_sp_evsi],
        ["Guardrail-compliant action (`P(established) >= 0.60`)", aud_sp.pure_action],
        ["Guardrail shadow cost (illustrative units)", aud_sp.shadow_cost_pure],
    ],
)
```

| Conditional Decision Quantity (Illustrative Priors)   |      Exact Value |
|:------------------------------------------------------|-----------------:|
| Unconstrained MEU action (model-conditional)          | `:speed_priming` |
| Exact EVPI (resolve spring drought state)             |        0/1 (0.0) |
| Exact EVSI (80%-accurate spring drought forecast)     |        0/1 (0.0) |
| Guardrail-compliant action (`P(established) >= 0.60`) | `:speed_priming` |
| Guardrail shadow cost (illustrative units)            |        0/1 (0.0) |

``` julia
function seed_priming_sweep_problog(r_loss::Rational{BigInt})
    return ProbLog.parse_problog(
        """
        1/2::recalcitrant_seed.
        2/5::spring_drought.
        1/2::speed_priming.

        1/4::storage_viability_loss :- recalcitrant_seed, \\+speed_priming.
        $(numerator(r_loss))/$(denominator(r_loss))::storage_viability_loss :- recalcitrant_seed, speed_priming.
        1/20::storage_viability_loss :- \\+recalcitrant_seed.

        3/4::drought_mortality :- spring_drought, \\+speed_priming, \\+storage_viability_loss.
        3/10::drought_mortality :- spring_drought, speed_priming, \\+storage_viability_loss.
        3/20::drought_mortality :- \\+spring_drought, \\+speed_priming, \\+storage_viability_loss.
        1/20::drought_mortality :- \\+spring_drought, speed_priming, \\+storage_viability_loss.

        seedling_established :- \\+storage_viability_loss, \\+drought_mortality.

        query(storage_viability_loss).
        query(seedling_established).
        """,
    )
end

loss_grid = Rational{BigInt}[1 // 50, 1 // 20, 1 // 10, 3 // 20, 1 // 5, 1 // 4, 3 // 10, 2 // 5]
est_primed_drought = Float64[]
est_unprimed_drought = Float64[]
est_primed_wet = Float64[]
est_unprimed_wet = Float64[]

for r in loss_grid
    sw = compare_policy_scenarios(
        seed_priming_sweep_problog(r),
        [
            :pd => (interventions = ["speed_priming" => true], evidence = ["recalcitrant_seed" => true, "spring_drought" => true]),
            :ud => (interventions = ["speed_priming" => false], evidence = ["recalcitrant_seed" => true, "spring_drought" => true]),
            :pw => (interventions = ["speed_priming" => true], evidence = ["recalcitrant_seed" => true, "spring_drought" => false]),
            :uw => (interventions = ["speed_priming" => false], evidence = ["recalcitrant_seed" => true, "spring_drought" => false]),
        ];
        exact = true,
    )
    push!(est_primed_drought, Float64(sw[:pd, "seedling_established"]))
    push!(est_unprimed_drought, Float64(sw[:ud, "seedling_established"]))
    push!(est_primed_wet, Float64(sw[:pw, "seedling_established"]))
    push!(est_unprimed_wet, Float64(sw[:uw, "seedling_established"]))
end
```

``` julia
tr_rev = reverse(trees_sorted)
tr_lbls = [e.label for e in tr_rev]
tr_gen = [Float64(e.properties[:generation_time_yr]) for e in tr_rev]
st_col = Dict(:recalcitrant => "#D55E00", :intermediate => "#E69F00", :orthodox => "#0072B2")
yt = collect(1:length(tr_lbls))

s1 = Plots.plot(;
    yticks = (yt, tr_lbls),
    ylims = (0.3, length(yt) + 2.05),
    xlims = (0.0, 50.0),
    xlabel = "Juvenile generation time (years)",
    title = "UK Tree Juvenile Phase & Seed Storage",
    legend = :top,
    legend_columns = 2,
)
for (st, lbl) in [(:recalcitrant, "Recalcitrant"), (:intermediate, "Intermediate"), (:orthodox, "Orthodox")]
    idxs = [i for (i, e) in enumerate(tr_rev) if e.properties[:seed_storage] === st]
    isempty(idxs) && continue
    Plots.bar!(
        s1,
        yt[idxs],
        tr_gen[idxs];
        orientation = :h,
        bar_width = 0.62,
        color = st_col[st],
        alpha = 0.90,
        label = lbl,
    )
end
for (idx, val) in enumerate(tr_gen)
    Plots.annotate!(s1, val + 1.2, idx, Plots.text("$(Int(round(val))) yr", 8, :left, "#1A202C"))
end

x_loss = Float64.(loss_grid)
s2 = Plots.plot(
    x_loss,
    est_primed_wet;
    color = "#0072B2",
    marker = :circle,
    markersize = 4,
    linewidth = 2,
    label = "Primed (wet)",
    xlabel = "Recalcitrant primed storage-loss probability",
    ylabel = "P(seedling established)",
    title = "Sensitivity to Recalcitrant Priming Window",
    xlims = (0.0, 0.42),
    yticks = 0.0:0.25:1.0,
    ylims = (0.0, 1.24),
    legend = :top,
    legend_columns = 2,
)
Plots.plot!(s2, x_loss, est_unprimed_wet; color = "#0072B2", linestyle = :dash, linewidth = 2, label = "Unprimed (wet)")
Plots.plot!(s2, x_loss, est_primed_drought; color = "#D55E00", marker = :diamond, markersize = 4, linewidth = 2, label = "Primed (drought)")
Plots.plot!(s2, x_loss, est_unprimed_drought; color = "#D55E00", linestyle = :dash, linewidth = 2, label = "Unprimed (drought)")
Plots.vline!(s2, [0.10]; linestyle = :dashdot, color = "#64748B", linewidth = 1, label = false)
Plots.annotate!(s2, 0.11, 0.30, Plots.text("Baseline (0.10)", 8, :left, "#475569"))

fig_sp = Plots.plot(
    s1,
    s2;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 10Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig_sp)
```

<div id="fig-seed-priming-sensitivity">

<img
src="06_flowering_time_and_seed_priming_kg_files/figure-commonmark/fig-seed-priming-sensitivity-output-1.png"
width="2156" height="990" />

Figure 3: Left: UK tree juvenile generation times from Kew/SER SID
coloured by seed storage behaviour, highlighting why slow-maturing
recalcitrant oaks and intermediate beech pose simultaneous breeding and
storage bottlenecks. Right: exact ProbLog sensitivity of recalcitrant
acorn seedling establishment across the uncalibrated primed storage-loss
probability (`p_loss_primed ∈ [0.02, 0.40]`), showing that poorly
calibrated priming hydration can worsen wet-spring establishment even
whilst preserving strong drought gains.

</div>

## 5. Per-Entry W3C PROV-O Export

Every entity, cross-taxon proxy edge, `EvidenceLedger` citation, and
`CommitmentLedger` abstraction choice exports directly to W3C PROV-O
Turtle:

``` julia
prov_fl = export_prov_o(g_fl)
println("Flowering & Seed KG PROV-O: ", length(split(prov_fl, '\n')), " lines (", length(prov_fl), " bytes)\n")

prov_lines = split(prov_fl, '\n')
for anchor in ["ekg:quercus_robur a prov:Entity", "ekg:reversible_ft_acceleration a prov:Entity"]
    idx = findfirst(l -> startswith(l, anchor), prov_lines)
    if idx !== nothing
        println("Per-entry PROV-O excerpt (", anchor, "):")
        for line in prov_lines[idx:min(idx + 12, length(prov_lines))]
            println("  ", line)
        end
    end
end
```

    Flowering & Seed KG PROV-O: 1569 lines (75167 bytes)

    Per-entry PROV-O excerpt (ekg:quercus_robur a prov:Entity):
      ekg:quercus_robur a prov:Entity ;
          rdfs:label "English Oak" ;
          prov:wasDerivedFrom ekg:prov_entity_quercus_robur ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:citationKey "KewSID" ;
          eco:doi "10.3897/biss.3.37030" ;
          eco:source "Kew / SER Seed Information Database (SID) & TreeGenes" ;
          eco:note "Curated UK tree seed storage behaviour, desiccation tolerance, germination optima, and generation time" .
      
      ekg:prov_entity_quercus_robur a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
    Per-entry PROV-O excerpt (ekg:reversible_ft_acceleration a prov:Entity):
      ekg:reversible_ft_acceleration a prov:Entity ;
          rdfs:label "Reversible FT/TFL1 Flowering Acceleration" ;
          prov:wasDerivedFrom ekg:prov_entity_reversible_ft_acceleration ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:gapClass "structural" ;
          eco:citationKey "ARIATA1RothamstedFlowering" ;
          eco:source "Candidate reversible FT/TFL1 flowering acceleration protocol" ;
          eco:note "Illustrative candidate intervention pending multi-year field validation of reversible juvenile-phase shortening in UK forest trees" .
      
      ekg:prov_entity_reversible_ft_acceleration a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "epistemic" ;

## 6. Limitations of This Model Class & Open-Set Multi-Model Triangulation

Even when pairing a typed KG with Boolean attractors, continuous
`HillCube` ODEs, and exact `ProbLog`, this representation omits critical
physiological, demographic, and quantitative-genetic processes required
before designing real tree-breeding or assisted-regeneration programmes:

- **Juvenile-to-mature phase transition delays in perennial trees:**
  woody perennials maintain multi-year juvenile competence barriers via
  the `miR156`/`miR172`/`SPL` age pathway and canopy-size feedbacks that
  do not exist in annual *Arabidopsis thaliana* — the core reason 60.5%
  of graph entries carry `:proxy_taxon`.
- **Epigenetic chromatin memory at `FLC` and tree bud-dormancy MADS-box
  complexes:** quantitative Polycomb (PRC2) H3K27me3 vernalisation
  silencing in *Arabidopsis* and dormancy-associated MADS-box
  (`DAM`/`SVP`-like) bud-break regulation in temperate trees involve
  continuous chromatin-state memory rather than instantaneous Boolean
  switches.
- **Chilling-unit and thermal-time accumulation kernels:** real UK
  budburst and flowering depend on winter chill-day accumulation, spring
  growing-degree-day forcing, and late spring frost risk rather than
  static binary photoperiod/vernalisation flags.
- **Seed-bank longevity and germination thermodynamics:** recalcitrant
  acorn viability decays nonlinearly with seed water potential, storage
  temperature, chilling injury, and pathogenic mould loads
  (`Ciboria batschiana`), far richer than a single binary
  `storage_viability_loss` node.
- **Quantitative genetics, genomic selection, and maladaptation
  trade-offs:** accelerating generation turnover without managing
  effective population size ($N_e$), linkage disequilibrium, or G×E
  provenance mismatch risks inbreeding depression or frost-hardiness
  loss.
- **Contested forestry governance and public acceptability:** deploying
  accelerated breeding or novel seed-priming technologies in native UK
  woodlands engages statutory forest reproductive material (FRM) rules
  and contested conservation norms (Newman and Peres-Neto 2026).

Consequently, `flowering_and_seed_kg()` and
`flowering_regulatory_bbnet()` should serve as an **auditable
cross-species hypothesis-screening layer**, triangulated within an
open-set multi-model workflow across complementary `ecorecipes`
packages:

- `LogicalEcologicalNetworks.jl` for expanded asynchronous Boolean,
  stochastic, and ensemble gene-regulatory dynamics beyond the 9-gene
  FLOR-ID backbone;
- `MatrixProjectionModels.jl` and `IntegralProjectionModels.jl` for age-
  and size-structured tree demography, masting cycles, and
  seedling-to-canopy recruitment;
- `QTLSim.jl` and `AssistedAdaptationDesign.jl` for polygenic trait
  architectures, accelerated-breeding selection response, and optimal
  provenance-trial design;
- `PopulationViability.jl` for stochastic extinction and recruitment
  risk under recurring spring droughts; and
- `EcologicalSensitivity.jl` for global sensitivity analysis across
  uncalibrated priming windows, vernalisation thresholds, and
  tree-ortholog regulatory parameters.

<div id="refs" class="references csl-bib-body hanging-indent">

<div id="ref-AbiteboulEtAl1995" class="csl-entry">

Abiteboul, Serge, Richard Hull, and Victor Vianu. 1995. *Foundations of
Databases*. Addison-Wesley.

</div>

<div id="ref-BoucheEtAl2016" class="csl-entry">

Bouché, Frédéric, Guillaume Lobet, Pierre Tocquin, and Claire Périlleux.
2016. “FLOR-ID: An Interactive Database of Flowering-Time Gene Networks
in *Arabidopsis Thaliana*.” *Nucleic Acids Research* 44 (D1): D1167–71.
<https://doi.org/10.1093/nar/gkv1054>.

</div>

<div id="ref-DeRaedtEtAl2007" class="csl-entry">

De Raedt, Luc, Angelika Kimmig, and Hannu Toivonen. 2007. “ProbLog: A
Probabilistic Prolog and Its Application in Link Discovery.”
*Proceedings of the 20th International Joint Conference on Artificial
Intelligence (IJCAI)*, 2468–73.

</div>

<div id="ref-HassaniPakEtAl2021" class="csl-entry">

Hassani-Pak, Keywan, Ajit Singh, Marco Brandizi, et al. 2021.
“KnetMiner: A Comprehensive Approach for Supporting Evidence-Based Gene
Discovery and Complex Trait Analysis Across Species.” *Plant
Biotechnology Journal* 19 (8): 1670–78.
<https://doi.org/10.1111/pbi.13583>.

</div>

<div id="ref-NewmanPeresNeto2026" class="csl-entry">

Newman, Erica A., and Pedro R. Peres-Neto. 2026. “Essentially Contested
Concepts in Ecology.” *Ecological Monographs*, ahead of print.
<https://doi.org/10.1002/ecm.70098>.

</div>

</div>
