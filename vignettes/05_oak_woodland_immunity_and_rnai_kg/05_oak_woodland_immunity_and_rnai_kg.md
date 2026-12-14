# UK Oak Woodland Immunity & RNAi Off-Target Screening Knowledge Graph
Simon Frost

- [Ecological question](#ecological-question)
  - [Key terms used in this vignette](#key-terms-used-in-this-vignette)
- [1. Loading the Oak Woodland KG & Per-Entry Provenance
  Audit](#1-loading-the-oak-woodland-kg--per-entry-provenance-audit)
- [2. SHACL Contract Validation & Multi-Hop Ecological
  Queries](#2-shacl-contract-validation--multi-hop-ecological-queries)
- [3. Stratified Datalog Off-Target Screening & Weakest-Premise
  Materialisation](#3-stratified-datalog-off-target-screening--weakest-premise-materialisation)
- [4. Exact ProbLog Policy Regimes, Sensitivity Sweep & Conditional
  VOI](#4-exact-problog-policy-regimes-sensitivity-sweep--conditional-voi)
- [5. Per-Entry W3C PROV-O Export](#5-per-entry-w3c-prov-o-export)
- [6. Limitations of This Model Class & Open-Set Multi-Model
  Triangulation](#6-limitations-of-this-model-class--open-set-multi-model-triangulation)

## Ecological question

> **Native British oaks support over 2,300 wildlife species—including
> 326 oak specialists—yet face severe fungal and bacterial diseases.
> Before testing new interventions such as foliar RNA-interference
> sprays or immune priming in real woodlands, how can we screen
> treatments for off-target risks to beneficial root fungi while keeping
> published ecological facts strictly separated from exploratory
> assumptions?**

British *Quercus robur* and *Q. petraea* woodlands experience
compounding pressures from powdery mildew (*Erysiphe alphitoides*),
Acute Oak Decline (*Brenneria goodwinii* complexes), *Phytophthora
ramorum*, honey fungus (*Armillaria mellea*), and summer drought
(Mitchell et al. 2019). Public ARIA TA1 plant-health concepts—systemic
immune priming (*IMPULSA*), foliar double-stranded RNA silencing
(*Cardiff RNAi*), and resilience screening (*Syntato*)—motivate
transparent, biosafety-first screening before field trials.

> **Scope and Epistemic Status.** This vignette demonstrates one static
> knowledge-graph, Datalog, and ProbLog screening workflow built around
> `oak_woodland_kg()`. It is **not** a field-trial endorsement, an
> ecological forecast, or a regulatory biosafety clearance. The graph
> combines published biodiversity, fungal-trait, and pathogen-gene
> databases (`:empirical` and `:meta_analysis`, from **OakEcol**
> (Mitchell et al. 2019), **FungalTraits** (Põlme et al. 2020), and
> **PHI-base** (Urban et al. 2025)) with cross-taxon gene-conservation
> proxies (`:proxy_taxon`), conceptual programme links
> (`:expert_elicitation`), and illustrative site placeholders plus
> uncalibrated efficacy and off-target priors (`:knowledge_gap`). Every
> entity and link carries an explicit `EntryProvenance` tag so empirical
> facts stay separate from exploratory assumptions.

### Key terms used in this vignette

| Term | Plain-language meaning |
|:---|:---|
| **dsRNA / RNAi (RNA interference)** | Short double-stranded RNA molecules sprayed onto leaves to silence a specific pathogen gene—requiring checks that the same gene family is not conserved in beneficial fungi. |
| **Ectomycorrhizal (ECM) fungi** | Beneficial root-symbiotic fungi that supply oak trees with water and nutrients; unintended silencing of ECM genes is a primary biosafety hazard. |
| **Ortholog** | A gene in another species (here a beneficial ECM fungus) sharing common evolutionary ancestry and sequence similarity with the targeted pathogen gene. |
| **Five provenance grades** | Evidence tiers ordered from strongest to weakest: `:empirical` (direct data), `:meta_analysis`, `:proxy_taxon` (related species), `:expert_elicitation`, and `:knowledge_gap` (placeholder/uncalibrated prior). |
| **Weakest-premise propagation** | When `materialize_datalog!` derives a new warning from several graph facts, the derived conclusion automatically inherits the *weakest* provenance grade among its premises. |
| **Property-path query** | A multi-hop graph traversal (`path_query`) linking candidate treatments through targeted gene families to potentially affected ECM symbionts. |
| **EVPI, EVSI & `ChanceGuardrail`** | Value-of-Information metrics from `DecisionAnalysis.jl` quantifying how much resolving uncertainty is worth (`evpi`, `evsi`), paired with a probabilistic safety cap (`ChanceGuardrail`) on off-target ECM harm. |

This vignette walks through `oak_woodland_kg()` in six steps:

1.  **Per-entry provenance audit** across all five `ModelProvenance`
    evidence grades;
2.  **SHACL-style schema and provenance checks** (`validate_graph` with
    `require_provenance = true`);
3.  **Multi-hop property-path queries** tracing candidate dsRNA targets
    to ECM orthologs and comparing OakEcol replacement-tree biodiversity
    overlap;
4.  **Stratified Datalog safety screening and proof trees**
    (`oak_rnai_safety_rules`, `explain_derivation`,
    `materialize_datalog!`; (Abiteboul et al. 1995));
5.  **Exact rational ProbLog policy sensitivity sweeps**
    (`oak_impulsa_problog`; (De Raedt et al. 2007)) comparing no action,
    foliar RNAi, immune priming, and combined regimes; and
6.  **Decision-theoretic VOI and biosafety guardrails** (`evpi`, `evsi`,
    `ChanceGuardrail`), W3C PROV-O export, and a review of mechanisms
    omitted by static graphs.

## 1. Loading the Oak Woodland KG & Per-Entry Provenance Audit

``` julia
using Datalog: Datalog
using DecisionAnalysis: ChanceGuardrail, Experiment, MaxExpectedUtility, decide, evpi,
    evsi, first_choice, guardrail_audit
using EcologicalKnowledgeGraphs
using ProbLog: ProbLog

g_oak, vs_oak = oak_woodland_kg()
sm = graph_summary(g_oak)
prov_audit = assert_complete_provenance(g_oak)

md_table(
    ["Entity Class", "Count"],
    [
        ["Focal oaks (*Q. robur*, *Q. petraea*) & 6 OakEcol replacements", sm.entity_counts[:TreeSpecies]],
        ["Oak pathogens (*E. alphitoides*, *P. ramorum*, *B. goodwinii*, *A. mellea*)", sm.entity_counts[:Pathogen]],
        ["Beneficial ectomycorrhizal root symbionts (FungalTraits)", sm.entity_counts[:FungalSymbiont]],
        ["PHI-base virulence effector / conserved fungal gene families", sm.entity_counts[:GeneFamily]],
        ["Representative OakEcol UK oak-associated species", sm.entity_counts[:AssociatedSpecies]],
        ["Candidate management interventions", sm.entity_counts[:Intervention]],
        ["UK woodland research / monitoring sites", sm.entity_counts[:WoodlandSite]],
    ],
)
```

| Entity Class | Count |
|:---|---:|
| Focal oaks (*Q. robur*, *Q. petraea*) & 6 OakEcol replacements | 8 |
| Oak pathogens (*E. alphitoides*, *P. ramorum*, *B. goodwinii*, *A. mellea*) | 4 |
| Beneficial ectomycorrhizal root symbionts (FungalTraits) | 4 |
| PHI-base virulence effector / conserved fungal gene families | 5 |
| Representative OakEcol UK oak-associated species | 12 |
| Candidate management interventions | 3 |
| UK woodland research / monitoring sites | 6 |

Auditing every entity and directed edge confirms 100% attribution
(`complete = true`) and exposes all five `ModelProvenance` evidence
grades simultaneously within a single graph:

``` julia
println(prov_audit)
provenance_audit_table(g_oak)
```

    ProvenanceAudit(:oak_woodland_ta1, entities=42/42, edges=103/103, complete=true)

| Evidence Grade | Entities | Edges | Total Entries | Share (%) |
|:---|---:|---:|---:|---:|
| `:empirical` | 39 | 69 | 108 | 74.5% |
| `:meta_analysis` | 1 | 13 | 14 | 9.7% |
| `:proxy_taxon` | 0 | 4 | 4 | 2.8% |
| `:expert_elicitation` | 1 | 1 | 2 | 1.4% |
| `:knowledge_gap` | 1 | 16 | 17 | 11.7% |
| **Total (attributed)** | 42/42 | 103/103 | 145/145 | 100.0% (`complete = true`) |

``` julia
png_figure(provenance_breakdown_plot(g_oak; title = "Oak Woodland & RNAi KG: Per-Entry Provenance"))
```

<div id="fig-oak-provenance">

![](05_oak_woodland_immunity_and_rnai_kg_files/figure-commonmark/fig-oak-provenance-output-1.png)

Figure 1: Per-entry `ModelProvenance` evidence-grade breakdown for
`oak_woodland_kg()` across all 42 entities and 103 directed edges.
Database-grounded OakEcol, FungalTraits, and PHI-base records are
`:empirical` or `:meta_analysis`, conserved fungal sequence-homology
edges are `:proxy_taxon`, conceptual immune priming is
`:expert_elicitation`, and candidate foliar RNAi deployment plus
illustrative site pathogen presence links are explicitly flagged
`:knowledge_gap`.

</div>

Inspecting representative entries via `entity_provenance` and
`edge_provenance` illustrates all five evidence tiers side by side:

``` julia
spot_oak = [
    ("Entity `:quercus_robur`", entity_provenance(g_oak, :quercus_robur)),
    ("Entity `:replacement_diversification`", entity_provenance(g_oak, :replacement_diversification)),
    ("Edge `cenococcum_geophilum --has_ortholog--> phi_chitin_synthase_chs1`", edge_provenance(g_oak, :cenococcum_geophilum, :has_ortholog, :phi_chitin_synthase_chs1)),
    ("Entity `:impulsa_primedmax`", entity_provenance(g_oak, :impulsa_primedmax)),
    ("Entity `:rnai_effector_spray`", entity_provenance(g_oak, :rnai_effector_spray)),
    ("Edge `alice_holt --site_has_pathogen--> brenneria_goodwinii`", edge_provenance(g_oak, :alice_holt, :site_has_pathogen, :brenneria_goodwinii)),
]

md_table(
    ["Graph Entry", "Grade", "Gap Class", "Citation Key", "Source Summary"],
    [[lbl, p.grade, p.gap_class, p.citation_key, p.source] for (lbl, p) in spot_oak],
)
```

| Graph Entry | Grade | Gap Class | Citation Key | Source Summary |
|:---|---:|---:|---:|---:|
| Entity `:quercus_robur` | `:empirical` | — | MitchellEtAl2019OakEcol | OakEcol (Mitchell et al. 2019, Data in Brief / NERC EIDC) |
| Entity `:replacement_diversification` | `:meta_analysis` | — | MitchellEtAl2019OakEcol | Mitchell et al. (2019) Biological Conservation (OakEcol replacement synthesis) |
| Edge `cenococcum_geophilum --has_ortholog--> phi_chitin_synthase_chs1` | `:proxy_taxon` | — | UrbanEtAl2025 | PHI-base conserved fungal homology cross-checked against FungalTraits ectomycorrhizae |
| Entity `:impulsa_primedmax` | `:expert_elicitation` | — | ARIATA1IMPULSA | ARIA TA1 IMPULSA systemic immune-priming concept (PRGdb context) |
| Entity `:rnai_effector_spray` | `:knowledge_gap` | `:structural` | ARIATA1CardiffRNAi | Candidate cross-kingdom foliar dsRNA spray (not yet field-trialled in mature UK oaks) |
| Edge `alice_holt --site_has_pathogen--> brenneria_goodwinii` | `:knowledge_gap` | `:observational_proxy` | IllustrativeOakPathogenSurveillance | Illustrative site-level oak pathogen presence matrix |

## 2. SHACL Contract Validation & Multi-Hop Ecological Queries

The strict `ValidationSchema` returned alongside `oak_woodland_kg()`
enforces both domain-specific ecological links (every
`:AssociatedSpecies` must link to an oak host; every `:FungalSymbiont`
must link to an oak host; every `:WoodlandSite` must record at least one
tree species) and mandatory per-entry attribution
(`require_provenance = true`):

``` julia
println("Baseline Oak Woodland KG conforms (schema + provenance): ", validate_graph(g_oak, vs_oak).conforms)

g_bad = copy(g_oak)
add_entity!(
    g_bad,
    :unscreened_spray,
    :Intervention;
    label = "Unattributed Candidate Spray",
    properties = (mechanism = "Uncharacterised foliar spray", ta1_team = "Unknown"),
)
add_entity!(
    g_bad,
    :orphan_lichen,
    :AssociatedSpecies;
    label = "Orphan Lichen Record",
    properties = (
        common_name = "Orphan Lichen",
        latin_name = "Lichen sp.",
        taxon_group = :lichen,
        oak_dependency = :obligate,
        conservation_status = :vulnerable,
    ),
)
rep_bad = validate_graph(g_bad, vs_oak)
println("With unattributed intervention & orphan associate — conforms: ", rep_bad.conforms, " (", length(rep_bad.violations), " violations):")
for v in rep_bad.violations
    println("  - [", v.constraint_name, "] ", v.message)
end
```

    Baseline Oak Woodland KG conforms (schema + provenance): true
    With unattributed intervention & orphan associate — conforms: false (3 violations):
      - [depends_on_oak] Entity :orphan_lichen has 0 :depends_on_oak link(s), fewer than min_count = 1
      - [provenance] Entity :unscreened_spray is missing required EntryProvenance
      - [provenance] Entity :orphan_lichen is missing required EntryProvenance

Multi-hop property paths immediately trace candidate dsRNA targets to
beneficial ectomycorrhizal symbionts
(`targets_gene_family / ^has_ortholog`) and quantify how much of UK
oak-associated biodiversity is covered by candidate replacement trees
from **OakEcol** (Mitchell et al. 2019):

``` julia
ecm_exposed = path_query(
    g_oak,
    :rnai_effector_spray,
    path_seq(EdgeStep(:targets_gene_family), inv_step(:has_ortholog)),
)
alice_holt_affected = path_query(
    g_oak,
    :alice_holt,
    path_seq(EdgeStep(:site_has_pathogen), EdgeStep(:affects_tree), inv_step(:depends_on_oak)),
)
println("Ectomycorrhizal symbionts sharing conserved gene targets with rnai_effector_spray (", length(ecm_exposed), "): ", join([entity(g_oak, s).label for s in ecm_exposed], ", "))
println("Oak-associated species exposed via Alice Holt pathogen pathways: ", length(alice_holt_affected))

trees_sorted = sort(
    entities(g_oak; kind = :TreeSpecies);
    by = e -> e.properties[:oak_biodiversity_overlap_pct],
    rev = true,
)
md_table(
    ["Tree Species", "Latin Name", "Role", "OakEcol Overlap (%)"],
    [
        [
            e.label,
            "*" * e.properties[:latin_name] * "*",
            e.properties[:tree_role],
            e.properties[:oak_biodiversity_overlap_pct],
        ] for e in trees_sorted
    ];
    digits = 1,
)
```

    Ectomycorrhizal symbionts sharing conserved gene targets with rnai_effector_spray (4): The Blusher, Black Ectomycorrhiza, Amethyst Deceiver, Ochre Brittlegill
    Oak-associated species exposed via Alice Holt pathogen pathways: 12

| Tree Species   |         Latin Name |           Role | OakEcol Overlap (%) |
|:---------------|-------------------:|---------------:|--------------------:|
| English Oak    |    *Quercus robur* |   `:focal_oak` |                 100 |
| Sessile Oak    |  *Quercus petraea* |   `:focal_oak` |                  94 |
| European Beech |  *Fagus sylvatica* | `:replacement` |                  41 |
| Silver Birch   |   *Betula pendula* | `:replacement` |                  38 |
| Common Hazel   | *Corylus avellana* | `:replacement` |                  33 |
| Sweet Chestnut |  *Castanea sativa* | `:replacement` |                  28 |
| Hornbeam       | *Carpinus betulus* | `:replacement` |                  26 |
| Rowan          | *Sorbus aucuparia* | `:replacement` |                  24 |

``` julia
tr_rev = reverse(trees_sorted)
tr_lbls = [e.label for e in tr_rev]
tr_vals = [Float64(e.properties[:oak_biodiversity_overlap_pct]) for e in tr_rev]
tr_cols = [e.properties[:tree_role] === :focal_oak ? "#0072B2" : "#009E73" for e in tr_rev]
yt = collect(1:length(tr_lbls))

p1 = Plots.bar(
    yt,
    tr_vals;
    orientation = :h,
    bar_width = 0.64,
    color = tr_cols,
    alpha = 0.90,
    legend = false,
    yticks = (yt, tr_lbls),
    ylims = (0.3, length(yt) + 0.7),
    xlims = (0.0, 128.0),
    xticks = 0:25:100,
    xlabel = "OakEcol biodiversity overlap (%)",
    title = "OakEcol Replacement-Tree Coverage",
)
for (idx, val) in enumerate(tr_vals)
    Plots.annotate!(p1, val + 2.5, idx, Plots.text("$(Int(round(val)))%", 8, :left, "#1A202C"))
end

site_ents = sort(
    entities(g_oak; kind = :WoodlandSite);
    by = e -> (length(neighbors(g_oak, e.id, :site_has_pathogen)), e.properties[:aod_confirmed]),
)
s_lbls = [e.label for e in site_ents]
s_npath = [Float64(length(neighbors(g_oak, e.id, :site_has_pathogen))) for e in site_ents]
dr_col = Dict(:high => "#D55E00", :moderate => "#E69F00", :low => "#0072B2")
s_cols = [dr_col[e.properties[:drought_exposure]] for e in site_ents]
ys = collect(1:length(s_lbls))

p2 = Plots.bar(
    ys,
    s_npath;
    orientation = :h,
    bar_width = 0.62,
    color = s_cols,
    alpha = 0.90,
    legend = false,
    yticks = (ys, s_lbls),
    ylims = (0.3, length(ys) + 0.7),
    xlims = (0.0, 6.4),
    xticks = 0:1:4,
    xlabel = "Illustrative recorded pathogen links",
    title = "UK Oak Sites: Drought × AOD Risk",
)
for (idx, e) in enumerate(site_ents)
    tag = "$(e.properties[:drought_exposure]) drought" * (e.properties[:aod_confirmed] ? ", AOD+" : "")
    Plots.annotate!(p2, s_npath[idx] + 0.12, idx, Plots.text(tag, 8, :left, "#1A202C"))
end

fig1 = Plots.plot(
    p1,
    p2;
    layout = (1, 2),
    size = (980, 430),
    left_margin = 10Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig1)
```

<div id="fig-oak-biodiversity-and-sites">

![](05_oak_woodland_immunity_and_rnai_kg_files/figure-commonmark/fig-oak-biodiversity-and-sites-output-1.png)

Figure 2: Left: OakEcol UK oak-associated biodiversity overlap (%)
across focal oaks (*Q. robur*, *Q. petraea*) and six candidate
replacement trees (Mitchell et al. 2019), showing why replacement
diversification alone leaves \>50% of oak-associated biodiversity
uncovered. Right: UK oak woodland research sites summarised by
illustrative pathogen load (`:knowledge_gap` placeholder links) and
drought exposure / Acute Oak Decline (AOD) status.

</div>

## 3. Stratified Datalog Off-Target Screening & Weakest-Premise Materialisation

We execute `oak_rnai_safety_rules()` alongside three binary derived
predicates to screen candidate RNAi targets against ectomycorrhizal
orthologs, flag uncovered threatened obligate oak specialists, identify
drought × AOD hotspots, and demonstrate conservative weakest-premise
provenance propagation across `:empirical`, `:proxy_taxon`, and
`:knowledge_gap` chains under `materialize_datalog!`:

``` julia
extra_mat_rules = """
pathogen_threatens_associate(Pathogen, Sp) :-
    affects_tree(Pathogen, Tree),
    depends_on_oak(Sp, Tree).

symbiont_shared_pathogen(Symb, Pathogen) :-
    has_ortholog(Symb, Gene),
    carries_gene_family(Pathogen, Gene).

rnai_symbiont_conflict(Intv, Symb) :-
    targets_gene_family(Intv, Gene),
    has_ortholog(Symb, Gene),
    fungal_guild(Symb, ectomycorrhizal).
"""

dl_oak = reason_datalog(g_oak, oak_rnai_safety_rules() * "\n" * extra_mat_rules; track_provenance = true)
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
println("Drought × AOD high-risk woodlands (illustrative): ", [entity(g_oak, s).label for s in hot_sites])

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

# Materialise binary derivations onto a copy and inspect conservative weakest-premise grades
g_mat = copy(g_oak)
n_pt = materialize_datalog!(g_mat, dl_oak, :pathogen_threatens_associate)
n_ss = materialize_datalog!(g_mat, dl_oak, :symbiont_shared_pathogen)
n_rc = materialize_datalog!(g_mat, dl_oak, :rnai_symbiont_conflict)

p_pt = edge_provenance(g_mat, :erysiphe_alphitoides, :pathogen_threatens_associate, :gnorimus_variabilis)
p_ss = edge_provenance(g_mat, :cenococcum_geophilum, :symbiont_shared_pathogen, :erysiphe_alphitoides)
p_rc = edge_provenance(g_mat, :rnai_effector_spray, :rnai_symbiont_conflict, :cenococcum_geophilum)

println("\nMaterialised edges: ", n_pt, " pathogen_threatens_associate, ", n_ss, " symbiont_shared_pathogen, ", n_rc, " rnai_symbiont_conflict (complete = ", provenance_audit(g_mat).complete, ").")
println("  erysiphe_alphitoides --pathogen_threatens_associate--> gnorimus_variabilis: ", p_pt.grade)
println("  cenococcum_geophilum --symbiont_shared_pathogen--> erysiphe_alphitoides:    ", p_ss.grade)
println("  rnai_effector_spray --rnai_symbiont_conflict--> cenococcum_geophilum:       ", p_rc.grade, " (gap_class = ", p_rc.gap_class, ")")
```

    Flagged RNAi off-target ectomycorrhizal links: 4
      - rnai_effector_spray -> phi_chitin_synthase_chs1 (ortholog in Black Ectomycorrhiza)
      - rnai_effector_spray -> phi_chitin_synthase_chs1 (ortholog in Ochre Brittlegill)
      - rnai_effector_spray -> phi_mapk_pmk1 (ortholog in The Blusher)
      - rnai_effector_spray -> phi_mapk_pmk1 (ortholog in Amethyst Deceiver)
    Clean pathogen-specific RNAi targets: [:phi_csep_effector]
    Uncovered threatened obligate oak specialists: ["Invasive Oak Lichen", "Dark Crimson Underwing", "Variable Chafer"]
    Drought × AOD high-risk woodlands (illustrative): ["Alice Holt Forest", "New Forest Ancient Oakwoods", "Sherwood Forest NNR"]

    Proof tree for CHS1 off-target risk in Cenococcum geophilum:
    rnai_offtarget_risk(rnai_effector_spray, phi_chitin_synthase_chs1, cenococcum_geophilum) [rule 1]
      targets_gene_family(rnai_effector_spray, phi_chitin_synthase_chs1) [EDB]
      has_ortholog(cenococcum_geophilum, phi_chitin_synthase_chs1) [EDB]
      fungal_guild(cenococcum_geophilum, ectomycorrhizal) [EDB]

    Materialised edges: 48 pathogen_threatens_associate, 8 symbiont_shared_pathogen, 4 rnai_symbiont_conflict (complete = true).
      erysiphe_alphitoides --pathogen_threatens_associate--> gnorimus_variabilis: empirical
      cenococcum_geophilum --symbiont_shared_pathogen--> erysiphe_alphitoides:    proxy_taxon
      rnai_effector_spray --rnai_symbiont_conflict--> cenococcum_geophilum:       knowledge_gap (gap_class = structural)

Notice the three-tier weakest-premise propagation: database-backed
pathogen-to-associate exposure remains `:empirical`, cross-species
fungal ortholog sharing conservatively drops to `:proxy_taxon`, and any
RNAi conflict touching `:rnai_effector_spray` inherits `:knowledge_gap`
(`gap_class = :structural`) until in-situ dsRNA persistence trials
exist.

## 4. Exact ProbLog Policy Regimes, Sensitivity Sweep & Conditional VOI

We evaluate `oak_impulsa_problog()` across four causal `do`-intervention
regimes — `:no_intervention`, `:rnai_spray`, `:impulsa_primedmax`, and
`:combined_regime` — and pair the baseline evaluation with a
**parametric sensitivity sweep** over the uncalibrated drought × RNAi
off-target symbiont loss probability `p_offtarget_drought ∈ [0, 0.5]`
(spanning effector-specific dsRNA designs with near-zero non-target risk
through broad conserved fungal targets such as `CHS1`/`PMK1`).

All probabilities, action costs (`0`, `22`, `60`, `82` illustrative
budget units), utility weights (`100` for `oak_canopy_healthy`, `-40`
for `aod_decline`, `-30` for `offtarget_symbiont_loss`), EVPI, EVSI, and
guardrail shadow costs below are strictly **conditional on this
propositional model and illustrative parameterisation** — not
operational woodland intervention advice or regulatory clearance.

``` julia
oak_prog = oak_impulsa_problog()
oak_actions = [
    :no_intervention => ["impulsa_primedmax" => false, "rnai_spray" => false],
    :rnai_spray => ["impulsa_primedmax" => false, "rnai_spray" => true],
    :impulsa_primedmax => ["impulsa_primedmax" => true, "rnai_spray" => false],
    :combined_regime => ["impulsa_primedmax" => true, "rnai_spray" => true],
]
oak_cmp = compare_policy_scenarios(oak_prog, oak_actions; exact = true)

md_table(
    ["Oak Policy Regime", "P(Mildew)", "P(AOD Decline)", "P(ECM Off-Target)", "P(Canopy Healthy)"],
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

| Oak Policy Regime | P(Mildew) | P(AOD Decline) | P(ECM Off-Target) | P(Canopy Healthy) |
|:---|---:|---:|---:|---:|
| `:no_intervention` | 14/25 (0.56) | 63/500 (0.126) | 0/1 (0.0) | 4807/12500 (0.3846) |
| `:rnai_spray` | 7/40 (0.175) | 102/625 (0.1632) | 3/20 (0.15) | 31053/50000 (0.6211) |
| `:impulsa_primedmax` | 7/50 (0.14) | 39/1000 (0.039) | 0/1 (0.0) | 961/1000 (0.961) |
| `:combined_regime` | 7/100 (0.07) | 417/5000 (0.0834) | 3/20 (0.15) | 16409/20000 (0.8204) |

Notice a striking structural trade-off under the baseline unscreened
RNAi priors: combining `:impulsa_primedmax` with `:rnai_spray` halves
`P(mildew_outbreak)` relative to priming alone (`0.0700` vs. `0.1400`),
**yet** lowers `P(oak_canopy_healthy)` from `0.9610` to `0.8204` and
more than doubles `P(aod_decline)` (`0.0834` vs. `0.0390`) because
`rnai_spray` introduces a `15%` off-target ectomycorrhizal loss
probability that aggravates drought-linked Acute Oak Decline.

Now wire all four regimes into `DecisionAnalysis.jl` with a
`ChanceGuardrail` capping `P(offtarget_symbiont_loss) <= 1/20` (`5%`) in
every seasonal drought state, and run the exact rational sensitivity
sweep over `p_offtarget_drought`:

``` julia
dp_oak = kg_decision_problem(
    oak_prog,
    oak_actions,
    ["oak_canopy_healthy" => 100, "aod_decline" => -40, "offtarget_symbiont_loss" => -30];
    exact = true,
    states = ["summer_drought"],
    action_costs = [
        :no_intervention => 0,
        :rnai_spray => 22,
        :impulsa_primedmax => 60,
        :combined_regime => 82,
    ],
    baseline = :no_intervention,
)
meu_oak = decide(dp_oak, MaxExpectedUtility())
v_oak_evpi = evpi(dp_oak)

# Illustrative seasonal drought forecast: 80% accuracy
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

md_table(
    ["Conditional Decision Quantity (Illustrative Priors)", "Exact Value"],
    [
        ["Unconstrained MEU regime (model-conditional)", first_choice(meu_oak)],
        ["Exact EVPI (resolve summer drought state)", v_oak_evpi],
        ["Exact EVSI (80%-accurate seasonal drought forecast)", v_oak_evsi],
        ["ECM-safe guardrail action (`P(ECM loss) <= 0.05`)", aud_oak.pure_action],
        ["ECM guardrail shadow cost (illustrative units)", aud_oak.shadow_cost_pure],
    ],
)
```

| Conditional Decision Quantity (Illustrative Priors) |          Exact Value |
|:----------------------------------------------------|---------------------:|
| Unconstrained MEU regime (model-conditional)        | `:impulsa_primedmax` |
| Exact EVPI (resolve summer drought state)           |   11847/2000 (5.924) |
| Exact EVSI (80%-accurate seasonal drought forecast) |  24617/10000 (2.462) |
| ECM-safe guardrail action (`P(ECM loss) <= 0.05`)   | `:impulsa_primedmax` |
| ECM guardrail shadow cost (illustrative units)      |            0/1 (0.0) |

``` julia
function oak_offtarget_sweep_problog(r_drought::Rational{BigInt})
    r_norm = r_drought // 6
    off_rules = if r_drought == 0
        ""
    else
        """
        $(numerator(r_norm))/$(denominator(r_norm))::offtarget_symbiont_loss :- rnai_spray, \\+summer_drought.
        $(numerator(r_drought))/$(denominator(r_drought))::offtarget_symbiont_loss :- rnai_spray, summer_drought.
        """
    end
    return ProbLog.parse_problog(
        """
        2/5::summer_drought.
        3/10::aod_pathogen_load.
        7/10::mildew_inoculum.
        1/5::impulsa_primedmax.
        1/5::rnai_spray.
        $off_rules
        4/5::mildew_outbreak :- mildew_inoculum, \\+impulsa_primedmax, \\+rnai_spray.
        1/5::mildew_outbreak :- mildew_inoculum, impulsa_primedmax, \\+rnai_spray.
        1/4::mildew_outbreak :- mildew_inoculum, rnai_spray, \\+impulsa_primedmax.
        1/10::mildew_outbreak :- mildew_inoculum, impulsa_primedmax, rnai_spray.

        3/4::aod_decline :- aod_pathogen_load, summer_drought, \\+impulsa_primedmax.
        1/4::aod_decline :- aod_pathogen_load, summer_drought, impulsa_primedmax.
        1/5::aod_decline :- aod_pathogen_load, \\+summer_drought, \\+impulsa_primedmax.
        1/20::aod_decline :- aod_pathogen_load, \\+summer_drought, impulsa_primedmax.
        2/5::aod_decline :- offtarget_symbiont_loss, summer_drought.

        oak_canopy_healthy :- \\+aod_decline, \\+mildew_outbreak, \\+offtarget_symbiont_loss.
        oak_canopy_healthy :- impulsa_primedmax, \\+aod_decline, \\+offtarget_symbiont_loss.

        query(offtarget_symbiont_loss).
        query(oak_canopy_healthy).
        """,
    )
end

sweep_grid = Rational{BigInt}[0 // 1, 1 // 20, 1 // 10, 3 // 20, 1 // 5, 3 // 10, 2 // 5, 1 // 2]
h_rnai = Float64[]
h_comb = Float64[]
h_prim = Float64[]
ecm_rnai = Float64[]

for r in sweep_grid
    sw = compare_policy_scenarios(oak_offtarget_sweep_problog(r), oak_actions; exact = true)
    push!(h_rnai, Float64(sw[:rnai_spray, "oak_canopy_healthy"]))
    push!(h_comb, Float64(sw[:combined_regime, "oak_canopy_healthy"]))
    push!(h_prim, Float64(sw[:impulsa_primedmax, "oak_canopy_healthy"]))
    push!(ecm_rnai, Float64(sw[:rnai_spray, "offtarget_symbiont_loss"]))
end
```

``` julia
oak_lbls = ["No\nInterv.", "RNAi\nSpray", "IMPULSA\nPriming", "Combined\nRegime"]
oak_syms = [:no_intervention, :rnai_spray, :impulsa_primedmax, :combined_regime]
xo = collect(1:4)
v_hlth = [Float64(oak_cmp[a, "oak_canopy_healthy"]) for a in oak_syms]
v_aod = [Float64(oak_cmp[a, "aod_decline"]) for a in oak_syms]
v_ecm = [Float64(oak_cmp[a, "offtarget_symbiont_loss"]) for a in oak_syms]

q1 = Plots.bar(
    xo .- 0.25,
    v_hlth;
    bar_width = 0.23,
    color = "#009E73",
    label = "Healthy",
    xticks = (xo, oak_lbls),
    xlims = (0.4, 4.6),
    yticks = 0.0:0.25:1.0,
    ylims = (0.0, 1.22),
    ylabel = "Exact ProbLog probability",
    title = "Baseline Oak Regimes (Illustrative Priors)",
    legend = :top,
    legend_columns = 3,
)
Plots.bar!(q1, xo, v_aod; bar_width = 0.23, color = "#E69F00", label = "AOD")
Plots.bar!(q1, xo .+ 0.25, v_ecm; bar_width = 0.23, color = "#D55E00", label = "ECM Risk")
Plots.hline!(q1, [0.05]; linestyle = :dash, color = "#D55E00", linewidth = 1, label = false)

x_sw = Float64.(sweep_grid)
q2 = Plots.plot(
    x_sw,
    h_prim;
    color = "#009E73",
    linestyle = :dash,
    linewidth = 2,
    label = "IMPULSA",
    xlabel = "Drought × RNAi off-target risk p(ECM loss | drought)",
    ylabel = "Exact ProbLog probability",
    title = "Sensitivity to Uncalibrated RNAi Off-Target Risk",
    xlims = (0.0, 0.52),
    yticks = 0.0:0.25:1.0,
    ylims = (0.0, 1.26),
    legend = :top,
    legend_columns = 2,
)
Plots.plot!(q2, x_sw, h_comb; color = "#0072B2", marker = :circle, markersize = 4, linewidth = 2, label = "Combined")
Plots.plot!(q2, x_sw, h_rnai; color = "#E69F00", marker = :diamond, markersize = 4, linewidth = 2, label = "RNAi spray")
Plots.plot!(q2, x_sw, ecm_rnai; color = "#D55E00", linestyle = :dot, marker = :utriangle, markersize = 4, linewidth = 2, label = "P(ECM loss)")
Plots.vline!(q2, [0.30]; linestyle = :dashdot, color = "#64748B", linewidth = 1, label = false)
Plots.annotate!(q2, 0.31, 0.35, Plots.text("Baseline (0.30)", 8, :left, "#475569"))

fig2 = Plots.plot(
    q1,
    q2;
    layout = (1, 2),
    size = (980, 460),
    left_margin = 8Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig2)
```

<div id="fig-oak-problog-sensitivity">

![](05_oak_woodland_immunity_and_rnai_kg_files/figure-commonmark/fig-oak-problog-sensitivity-output-1.png)

Figure 3: Left: exact ProbLog UK oak woodland outcomes across four
regimes under baseline illustrative priors
(`p_offtarget_drought = 0.30`), showing why both RNAi-containing regimes
breach the 5% ectomycorrhizal safety cap when conserved fungal genes are
targeted. Right: sensitivity of `P(oak_canopy_healthy)` and
`P(offtarget_symbiont_loss)` across `p_offtarget_drought ∈ [0.0, 0.5]`,
demonstrating that effector-specific dsRNA (near `0.0`) restores parity
for combined priming + RNAi.

</div>

## 5. Per-Entry W3C PROV-O Export

Every entity, relation, `EvidenceLedger` parameter (with primary DOIs),
and `CommitmentLedger` entry exports directly to W3C PROV-O Turtle:

``` julia
prov_oak = export_prov_o(g_oak)
println("Oak Woodland PROV-O: ", length(split(prov_oak, '\n')), " lines (", length(prov_oak), " bytes)\n")

prov_lines = split(prov_oak, '\n')
for anchor in ["ekg:quercus_robur a prov:Entity", "ekg:rnai_effector_spray a prov:Entity"]
    idx = findfirst(l -> startswith(l, anchor), prov_lines)
    if idx !== nothing
        println("Per-entry PROV-O excerpt (", anchor, "):")
        for line in prov_lines[idx:min(idx + 12, length(prov_lines))]
            println("  ", line)
        end
    end
end
```

    Oak Woodland PROV-O: 2868 lines (138739 bytes)

    Per-entry PROV-O excerpt (ekg:quercus_robur a prov:Entity):
      ekg:quercus_robur a prov:Entity ;
          rdfs:label "English Oak" ;
          prov:wasDerivedFrom ekg:prov_entity_quercus_robur ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:citationKey "MitchellEtAl2019OakEcol" ;
          eco:doi "10.1016/j.dib.2019.104120" ;
          eco:source "OakEcol (Mitchell et al. 2019, Data in Brief / NERC EIDC)" ;
          eco:note "Curated UK oak species, oak-associated biodiversity, and replacement-tree overlap dataset" .
      
      ekg:prov_entity_quercus_robur a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "empirical" ;
          eco:uncertaintyAxis "epistemic" ;
    Per-entry PROV-O excerpt (ekg:rnai_effector_spray a prov:Entity):
      ekg:rnai_effector_spray a prov:Entity ;
          rdfs:label "Cross-Kingdom dsRNA Effector Spray" ;
          prov:wasDerivedFrom ekg:prov_entity_rnai_effector_spray ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "epistemic" ;
          eco:gapClass "structural" ;
          eco:citationKey "ARIATA1CardiffRNAi" ;
          eco:source "Candidate cross-kingdom foliar dsRNA spray (not yet field-trialled in mature UK oaks)" ;
          eco:note "Illustrative synthetic candidate RNAi intervention pending in-situ foliar-to-rhizosphere persistence and non-target symbiont field trials" .
      
      ekg:prov_entity_rnai_effector_spray a prov:Entity, eco:EntryProvenance ;
          eco:evidenceGrade "knowledge_gap" ;
          eco:uncertaintyAxis "epistemic" ;

## 6. Limitations of This Model Class & Open-Set Multi-Model Triangulation

While `oak_woodland_kg()` unites OakEcol, FungalTraits, and PHI-base
with transparent per-entry provenance and biosafety screening rules, a
static typed graph and propositional ProbLog program necessarily omit
biophysical, demographic, and governance mechanisms essential for
evaluating real woodland immunity or dsRNA interventions:

- **Multi-decadal stand demography:** *Quercus robur* and *Q. petraea*
  live for centuries; sapling recruitment, mast-year dynamics, thinning,
  and veteran-tree habitat maturation span timescales far beyond a
  single-season binary `oak_canopy_healthy` indicator.
- **dsRNA environmental degradation and uptake kinetics:** UV
  photolysis, rain wash-off, cuticular barrier penetration, phloem
  translocation, and rhizosphere persistence govern both field efficacy
  and realised non-target ectomycorrhizal exposure — currently flagged
  as a `:structural` knowledge gap.
- **Canopy phenology and spring frost synchrony:** oak budburst timing
  relative to powdery mildew sporulation and defoliating Lepidoptera
  (*Tortrix viridana*) modulates seasonal vulnerability dynamically.
- **Polygenic host resistance:** natural standing genetic variation in
  oak immune pathways and drought tolerance interacts with priming
  treatments across provenances.
- **Non-target arthropod food-web exposure:** topical dsRNA sprays could
  expose herbivorous and saproxylic insects (including obligate oak
  cynipid gall wasps and moths) beyond the fungal ectomycorrhizal guild
  screened here.
- **Regulatory risk governance and public legitimacy:** environmental
  release of novel biopesticides or priming formulations involves
  statutory biosafety review, stakeholder deliberation, and contested
  definitions of acceptable woodland intervention (Newman and Peres-Neto
  2026).

Accordingly, `oak_woodland_kg()` should serve strictly as an
**early-stage biosafety screening and knowledge-organisation layer**,
triangulated within an open-set multi-model workflow across
complementary `ecorecipes` packages:

- `MatrixProjectionModels.jl` for multi-decadal age- and size-structured
  oak woodland demography;
- `LandscapeDisturbance.jl` for spatial drought, windthrow, and
  landscape-scale canopy connectivity;
- `WildlifeEpidemiology.jl` for multi-pathogen epidemiological dynamics
  across powdery mildew, *Phytophthora*, and Acute Oak Decline
  complexes;
- `QTLSim.jl` and `AssistedAdaptationDesign.jl` for quantitative
  genetics of host immunity and experimental trial/deployment design;
- `EcologicalSensitivity.jl` for global sensitivity analysis across
  uncalibrated efficacy, degradation, and off-target exposure
  parameters; and
- `AdaptiveManagement.jl` for staged field-trial learning with
  pre-registered stopping rules before any landscape-scale deployment.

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

<div id="ref-MitchellEtAl2019OakEcol" class="csl-entry">

Mitchell, R. J., P. E. Bellamy, C. J. Ellis, et al. 2019. “OakEcol: A
Database of Oak-Associated Biodiversity Within the UK.” *Data in Brief*
25: 104120. <https://doi.org/10.1016/j.dib.2019.104120>.

</div>

<div id="ref-NewmanPeresNeto2026" class="csl-entry">

Newman, Erica A., and Pedro R. Peres-Neto. 2026. “Essentially Contested
Concepts in Ecology.” *Ecological Monographs*, ahead of print.
<https://doi.org/10.1002/ecm.70098>.

</div>

<div id="ref-PolmeEtAl2020" class="csl-entry">

Põlme, Sergei, Kessy Abarenkov, R. Henrik Nilsson, et al. 2020.
“FungalTraits: A User-Friendly Traits Database of Fungi and Fungus-Like
Stramenopiles.” *Fungal Diversity* 105: 1–16.
<https://doi.org/10.1007/s13225-020-00466-2>.

</div>

<div id="ref-UrbanEtAl2025" class="csl-entry">

Urban, Martin, Alayne Cuzick, James Seager, et al. 2025.
“<span class="nocase">PHI-base</span> in 2025: A Multi-Species
Pathogen-Host Interaction Database.” *Nucleic Acids Research* 53 (D1).
<https://doi.org/10.1093/nar/gkae1084>.

</div>

</div>
