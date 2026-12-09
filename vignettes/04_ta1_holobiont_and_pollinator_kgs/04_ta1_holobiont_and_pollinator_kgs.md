# ARIA TA1 Holobiont & Pollinator Knowledge Graphs: Open KGX/GloBI Interchange, Datalog Triage, and Exact Causal VOI
Simon Frost

- [1. Zero-Dependency KGX & GloBI Open-Interchange
  Round-Trips](#1-zero-dependency-kgx--globi-open-interchange-round-trips)
- [2. SHIELD Amphibian Skin-Holobiont KG & Biosafety-First Probiotic
  Triage](#2-shield-amphibian-skin-holobiont-kg--biosafety-first-probiotic-triage)
- [3. UK Pollinator Multi-Stressor KG: Shared-Flower Spillover Hubs &
  Antiviral
  VOI](#3-uk-pollinator-multi-stressor-kg-shared-flower-spillover-hubs--antiviral-voi)

Accelerated ecological adaptation depends on combining open biodiversity
interchange formats with auditable logical screening and exact causal
decision analysis. This vignette demonstrates
`EcologicalKnowledgeGraphs.jl` `v0.1.1` across two complementary ARIA
TA1 domains:

1.  **Open-Interchange Round-Trips:** native pure-Julia Biolink **KGX**
    (`import_kgx` / `export_kgx`; (Caufield et al. 2023)) on a
    **KG-Microbe** amphibian probiotic subgraph, and **GloBI**
    (`import_globi` / `export_globi`; (Poelen et al. 2014)) on a UK
    **DoPI** + **Virus-Host DB** pollinator interaction TSV;
2.  **SHIELD Amphibian Skin-Holobiont & Chytrid KG:** integrating
    **AmphiBIO** (Oliveira et al. 2017), **Woodhams Antifungal Isolates
    DB** (Woodhams et al. 2015), **MIBiG 4.0** (Zdouc et al. 2025), and
    **AmphibianDisease.org** (Koo et al. 2021) with biosafety-first
    `Datalog` probiotic screening and exact `ProbLog` +
    `DecisionAnalysis` bioaugmentation VOI;
3.  **UK Pollinator Multi-Stressor, Viral Spillover & AMP Immunity KG:**
    combining **DoPI** (Balfour et al. 2022), **Virus-Host DB** (Mihara
    et al. 2016), **PPDB** (Lewis et al. 2016), and **DRAMP 4.0** (Ma et
    al. 2025) to discover shared-flower viral spillover hubs,
    neonicotinoid–virus co-exposure risk, and antiviral intervention
    VOI.

## 1. Zero-Dependency KGX & GloBI Open-Interchange Round-Trips

`import_kgx` and `import_globi` parse standard TSV/CSV streams, files,
or `Tables.jl` tables directly in pure Julia without `CSV.jl` or
`DataFrames.jl`, preserving Biolink categories, OBO Relations Ontology
(`RO_*`) URIs, and `ModelProvenance.EvidenceLedger` citations across
lossless round-trips.

``` julia
using Datalog: Datalog
using DecisionAnalysis: ChanceGuardrail, Experiment, MaxExpectedUtility, decide, evpi,
    evsi, first_choice, guardrail_audit
using EcologicalKnowledgeGraphs
using ProbLog: ProbLog

# 1A. Biolink KGX (KG-Microbe probiotic subgraph) round-trip
kgx_nodes = """
id\tcategory\tname\tdescription\tprovided_by\txref\topt_temp_c
NCBITaxon:29523\tbiolink:OrganismTaxon|biolink:NamedThing\tJanthinobacterium lividum\tAntifungal amphibian skin commensal\tKG-Microbe\tWoodhamsDB:JL01\t15.0
NCBITaxon:109871\tbiolink:OrganismTaxon\tBatrachochytrium dendrobatidis\tGlobal panzootic chytrid fungus\tKG-Microbe\tAmphibianDisease:BdGPL\t19.0
CHEBI:16716\tbiolink:ChemicalEntity|biolink:SmallMolecule\tViolacein\tBisindole antifungal secondary metabolite\tMIBiG:4.0\tMIBiG:BGC0000830\t
"""

kgx_edges = """
subject\tpredicate\tobject\trelation\tprimary_knowledge_source\tpublications\tassay_inhibition
NCBITaxon:29523\tbiolink:inhibits\tNCBITaxon:109871\tRO:0002449\tinfores:woodhams_db\tDOI:10.1890/14-1837.1\t0.92
NCBITaxon:29523\tbiolink:produces\tCHEBI:16716\tRO:0003000\tinfores:mibig\tDOI:10.1093/nar/gkae1115\t1.0
"""

g_kgx = import_kgx(IOBuffer(kgx_nodes), IOBuffer(kgx_edges); name = :kg_microbe_probiotic)
kgx_out = export_kgx(g_kgx; source_name = "SHIELD_KGX")
g_kgx_rt = import_kgx(IOBuffer(kgx_out.nodes), IOBuffer(kgx_out.edges); name = :kg_microbe_rt)

# 1B. GloBI (DoPI + Virus-Host DB pollinator interactions) round-trip
globi_tsv = """
sourceTaxonId\tsourceTaxonName\tsourceTaxonRank\tinteractionTypeName\tinteractionTypeId\ttargetTaxonId\ttargetTaxonName\ttargetTaxonRank\tlocalityName\tdecimalLatitude\tdecimalLongitude\teventDate\treferenceDoi
NCBI:7460\tApis mellifera\tspecies\tvisitsFlowersOf\thttp://purl.obolibrary.org/obo/RO_0002622\tNCBI:57577\tTrifolium pratense\tspecies\tSussex Chalk Down\t50.86\t-0.14\t2024-06-12\t10.1002/ecy.3801
NCBI:30195\tBombus terrestris\tspecies\tpollinates\thttp://purl.obolibrary.org/obo/RO_0002455\tNCBI:57577\tTrifolium pratense\tspecies\tSussex Chalk Down\t50.86\t-0.14\t2024-06-12\t10.1002/ecy.3801
NCBI:198112\tDeformed wing virus\tspecies\tpathogenOf\thttp://purl.obolibrary.org/obo/RO_0002556\tNCBI:7460\tApis mellifera\tspecies\tDevon Arable Margin\t50.72\t-3.53\t2024-07-01\t10.3390/v8030066
"""

g_globi = import_globi(IOBuffer(globi_tsv); name = :uk_pollinator_globi)
globi_out = export_globi(g_globi)
g_globi_rt = import_globi(IOBuffer(globi_out); name = :uk_pollinator_globi_rt)

md_table(
    ["Open Format", "Nodes (orig / RT)", "Edges (orig / RT)", "Provenance Citations", "Schema Valid"],
    [
        [
            "Biolink KGX (`KG-Microbe`)",
            "$(length(entities(g_kgx))) / $(length(entities(g_kgx_rt)))",
            "$(length(relations(g_kgx))) / $(length(relations(g_kgx_rt)))",
            length(g_kgx.evidence_ledger.key_citations),
            validate_graph(g_kgx_rt).conforms,
        ],
        [
            "GloBI (`DoPI` + `Virus-Host DB`)",
            "$(length(entities(g_globi))) / $(length(entities(g_globi_rt)))",
            "$(length(relations(g_globi))) / $(length(relations(g_globi_rt)))",
            length(g_globi.evidence_ledger.key_citations),
            validate_graph(g_globi_rt).conforms,
        ],
    ],
)
```

| Open Format | Nodes (orig / RT) | Edges (orig / RT) | Provenance Citations | Schema Valid |
|:---|---:|---:|---:|---:|
| Biolink KGX (`KG-Microbe`) | 3 / 3 | 2 / 2 | 7 | yes |
| GloBI (`DoPI` + `Virus-Host DB`) | 4 / 4 | 3 / 3 | 3 | yes |

## 2. SHIELD Amphibian Skin-Holobiont KG & Biosafety-First Probiotic Triage

We construct `shield_amphibian_holobiont_kg()`, verify its SHACL-style
validation contract, and run `shield_probiotic_triage_rules()` to match
biosafety-cleared, thermally compatible antifungal isolates to
susceptible hosts at *Bd*/*Bsal*-positive surveillance sites —
automatically excluding the opportunistic hazard *Serratia marcescens*
despite its high raw in-vitro inhibition score.

``` julia
g_sh, vs_sh = shield_amphibian_holobiont_kg()
sm_sh = graph_summary(g_sh)
println("SHIELD KG conforms to ValidationSchema: ", validate_graph(g_sh, vs_sh).conforms)
println("EvidenceLedger verified DOIs: ", join(g_sh.evidence_ledger.key_citations, ", "))

dl_sh = reason_datalog(g_sh, shield_probiotic_triage_rules(); track_provenance = true)
rej = sort(collect(Datalog.facts(dl_sh, :biosafety_rejected)); by = string)
bsal_em = sort(collect(Datalog.facts(dl_sh, :bsal_emergency_site)); by = string)
recs_eifel = sort(
    [t[1] for t in Datalog.facts(dl_sh, :recommended_probiotic) if t[2] === :salamandra_salamandra && t[3] === :bsal && t[4] === :eifel_streams],
)

println("Biosafety-rejected isolates: ", unique([t[1] for t in rej]))
println("Bsal emergency host-site alerts: ", bsal_em)
println("Cleared, thermally compatible Bsal probiotics for Fire Salamander at Eifel: ", recs_eifel)

proof_sh = explain_derivation(
    dl_sh,
    :recommended_probiotic,
    :shield_jliv_amp1,
    :salamandra_salamandra,
    :bsal,
    :eifel_streams,
)
println("\nDatalog proof tree for Shield_Jliv_AMP1 at Eifel Forest Streams:")
println(proof_sh)
```

    SHIELD KG conforms to ValidationSchema: true
    EvidenceLedger verified DOIs: 10.1890/14-1837.1, 10.3389/fvets.2021.728232, 10.3389/fvets.2021.685877, 10.1038/sdata.2017.123, 10.1093/nar/gkae1115, 10.1093/bioinformatics/btad418
    Biosafety-rejected isolates: [:serratia_marcescens]
    Bsal emergency host-site alerts: Tuple{Vararg{Union{Bool, Float64, Int64, String, Symbol}}}[(:eifel_streams, :salamandra_salamandra), (:eifel_streams, :triturus_cristatus), (:limburg_forest, :lissotriton_vulgaris), (:limburg_forest, :salamandra_salamandra)]
    Cleared, thermally compatible Bsal probiotics for Fire Salamander at Eifel: [:janthinobacterium_lividum, :pseudomonas_fluorescens, :shield_jliv_amp1]

    Datalog proof tree for Shield_Jliv_AMP1 at Eifel Forest Streams:
    recommended_probiotic(shield_jliv_amp1, salamandra_salamandra, bsal, eifel_streams) [rule 4]
      host_at_risk(salamandra_salamandra, bsal, eifel_streams) [rule 1]
        susceptible_to(salamandra_salamandra, bsal) [EDB]
        occurs_at_site(salamandra_salamandra, eifel_streams) [EDB]
        pathogen_detected_at(bsal, eifel_streams) [EDB]
      inhibits_pathogen(shield_jliv_amp1, bsal) [EDB]
      produces_metabolite(shield_jliv_amp1, violacein) [EDB]
      metabolite_inhibits(violacein, bsal) [EDB]
      biosafety_status(shield_jliv_amp1, cleared) [EDB]
      thermally_compatible(shield_jliv_amp1, eifel_streams) [rule 3]
        bacterial_isolate(shield_jliv_amp1) [EDB]
        surveillance_site(eifel_streams) [EDB]
        min_temp_c(shield_jliv_amp1, 5.0) [EDB]
        max_temp_c(shield_jliv_amp1, 24.0) [EDB]
        mean_water_temp_c(eifel_streams, 11.4) [EDB]

Now evaluate `shield_holobiont_problog()` using exact `Rational{BigInt}`
ROBDD inference and wire it directly into `DecisionAnalysis.jl` to
compute exact expected utility, EVPI, seasonal-forecast EVSI, and a 70%
persistence `ChanceGuardrail`:

``` julia
sh_prog = shield_holobiont_problog()
sh_actions = [
    :no_action => ["probiotic_bioaugmentation" => false, "thermal_refugia" => false],
    :probiotic => ["probiotic_bioaugmentation" => true, "thermal_refugia" => false],
    :thermal_refugia => ["probiotic_bioaugmentation" => false, "thermal_refugia" => true],
    :combined => ["probiotic_bioaugmentation" => true, "thermal_refugia" => true],
]
sh_cmp = compare_policy_scenarios(sh_prog, sh_actions; exact = true)

dp_sh = kg_decision_problem(
    sh_prog,
    sh_actions,
    ["population_persistence" => 100];
    exact = true,
    states = ["cool_wet_season"],
    action_costs = [:no_action => 0, :probiotic => 24, :thermal_refugia => 26, :combined => 38],
    baseline = :no_action,
)
res_sh_meu = decide(dp_sh, MaxExpectedUtility())
v_sh_evpi = evpi(dp_sh)
exp_sh = Experiment(
    Rational{BigInt}[4 // 5 1 // 5; 1 // 5 4 // 5];
    signals = [:forecast_cool_wet, :forecast_warm_dry],
    states = dp_sh.payoff.states,
)
v_sh_evsi = evsi(dp_sh, exp_sh)

dp_sh_prob = kg_decision_problem(
    sh_prog,
    sh_actions,
    ["population_persistence" => 1];
    exact = true,
    states = ["cool_wet_season"],
)
gr_sh = ChanceGuardrail(:persistence_floor, dp_sh_prob.payoff, 7 // 10, 1 // 1)
aud_sh = guardrail_audit(dp_sh, [gr_sh])

md_table(
    ["SHIELD Policy", "P(Colonisation)", "P(Outbreak)", "P(Persistence)"],
    [
        [
            act,
            sh_cmp[act, "microbiome_colonisation"],
            sh_cmp[act, "bd_bsal_outbreak"],
            sh_cmp[act, "population_persistence"],
        ] for (act, _) in sh_actions
    ];
    digits = 4,
)
```

| SHIELD Policy      | P(Colonisation) |    P(Outbreak) | P(Persistence) |
|:-------------------|----------------:|---------------:|---------------:|
| `:no_action`       |       0/1 (0.0) |      1/2 (0.5) |      1/2 (0.5) |
| `:probiotic`       |      7/10 (0.7) | 37/125 (0.296) | 88/125 (0.704) |
| `:thermal_refugia` |       0/1 (0.0) |   13/50 (0.26) |   37/50 (0.74) |
| `:combined`        |      7/10 (0.7) |    7/50 (0.14) |   43/50 (0.86) |

``` julia
md_table(
    ["SHIELD Decision Metric", "Exact Value"],
    [
        ["MEU optimal policy", first_choice(res_sh_meu)],
        ["Exact EVPI (cool/wet vs warm/dry season)", v_sh_evpi],
        ["Exact EVSI (80%-accurate seasonal forecast)", v_sh_evsi],
        ["Guardrail-compliant policy (`P(persist) >= 0.70`)", aud_sh.pure_action],
        ["Guardrail shadow cost", aud_sh.shadow_cost_pure],
    ],
)
```

| SHIELD Decision Metric                            |  Exact Value |
|:--------------------------------------------------|-------------:|
| MEU optimal policy                                | `:no_action` |
| Exact EVPI (cool/wet vs warm/dry season)          |   11/5 (2.2) |
| Exact EVSI (80%-accurate seasonal forecast)       | 23/25 (0.92) |
| Guardrail-compliant policy (`P(persist) >= 0.70`) |  `:combined` |
| Guardrail shadow cost                             |    2/1 (2.0) |

``` julia
iso_ents = entities(g_sh; kind = :BacterialIsolate)
status_styles = [
    (:cleared, "Cleared for field", "#2E8B57", :circle),
    (:contained_trial, "Contained trial", "#D97706", :diamond),
    (:opportunistic_hazard, "Biosafety rejected", "#C0392B", :xcross),
]
s1 = Plots.plot(;
    xlims = (0.71, 1.05),
    ylims = (0.37, 1.05),
    xlabel = "Bd-GPL inhibition score",
    ylabel = "Bsal inhibition score",
    title = "SHIELD Isolate Efficacy vs Biosafety",
    legend = :bottomright,
)
for (st, lbl, col, mk) in status_styles
    sub = [e for e in iso_ents if e.properties[:biosafety_status] === st]
    xs = [Float64(e.properties[:bd_inhibition_score]) for e in sub]
    ys = [Float64(e.properties[:bsal_inhibition_score]) for e in sub]
    Plots.scatter!(
        s1,
        xs,
        ys;
        color = col,
        marker = mk,
        markersize = 8,
        markerstrokewidth = 2,
        label = lbl,
    )
end
label_offsets = Dict(
    :shield_jliv_amp1 => ("Shield_Jliv_AMP1", 0.068, 0.048, :right),
    :shield_pflu_bsal2 => ("Shield_Pflu_Bsal2", -0.012, 0.025, :right),
    :serratia_marcescens => ("S. marcescens\n(REJECTED)", -0.014, -0.015, :right),
    :janthinobacterium_lividum => ("J. lividum", -0.012, -0.032, :right),
    :pseudomonas_fluorescens => ("P. fluorescens", -0.004, 0.042, :center),
    :pedobacter_cryoconitis => ("P. cryoconitis", 0.000, -0.052, :center),
    :chryseobacterium_indoltheticum => ("C. indoltheticum", 0.012, 0.010, :left),
)
for e in iso_ents
    txt, dx, dy, al = label_offsets[e.id]
    col = e.properties[:biosafety_status] === :opportunistic_hazard ? "#C0392B" : "#1A202C"
    Plots.annotate!(
        s1,
        Float64(e.properties[:bd_inhibition_score]) + dx,
        Float64(e.properties[:bsal_inhibition_score]) + dy,
        Plots.text(txt, 8, al, col),
    )
end

act_names = ["No Action", "Probiotic\nOnly", "Thermal\nRefugia", "Combined\nSHIELD"]
act_syms = [:no_action, :probiotic, :thermal_refugia, :combined]
p_pers = [Float64(sh_cmp[a, "population_persistence"]) for a in act_syms]
p_out = [Float64(sh_cmp[a, "bd_bsal_outbreak"]) for a in act_syms]
xa = collect(1:4)

s2 = Plots.bar(
    xa .- 0.18,
    p_pers;
    bar_width = 0.34,
    color = "#2E8B57",
    label = "Persistence",
    xticks = (xa, act_names),
    xlims = (0.4, 4.6),
    ylims = (0.0, 1.16),
    ylabel = "Exact ProbLog probability",
    title = "SHIELD Policies (EVPI = $(round(Float64(v_sh_evpi); digits = 2)), EVSI = $(round(Float64(v_sh_evsi); digits = 2)))",
    legend = :top,
    legend_columns = 2,
)
Plots.bar!(
    s2,
    xa .+ 0.18,
    p_out;
    bar_width = 0.34,
    color = "#C0392B",
    alpha = 0.85,
    label = "Bd/Bsal Outbreak",
)
Plots.hline!(s2, [0.70]; linestyle = :dash, color = "#1A202C", linewidth = 1.6, label = false)
Plots.annotate!(s2, 0.50, 0.74, Plots.text("70% guardrail floor", 8, :left, "#1A202C"))

fig1 = Plots.plot(
    s1,
    s2;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 8Plots.mm,
    right_margin = 6Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig1)
```

<div id="fig-shield-holobiont-probiotic">

![](04_ta1_holobiont_and_pollinator_kgs_files/figure-commonmark/fig-shield-holobiont-probiotic-output-1.png)

Figure 1: Left: Woodhams DB and engineered SHIELD skin bacterial
isolates plotted by *in vitro* Bd vs Bsal inhibition score and biosafety
clearance; *Serratia marcescens* is flagged and excluded by Datalog
despite strong raw inhibition. Right: exact ProbLog amphibian population
persistence and outbreak probability across four SHIELD intervention
policies.

</div>

## 3. UK Pollinator Multi-Stressor KG: Shared-Flower Spillover Hubs & Antiviral VOI

Next we build `pollinator_multistressor_kg()` and run
`pollinator_spillover_rules()` to automatically discover shared-flower
viral spillover bridges connecting managed *Apis mellifera* to wild
*Bombus* and *Osmia* across **DoPI** forage plants, identify
high-toxicity agrochemical co-exposures (`LD50 < 1.0 ug/bee` + immune
suppression), and match **DRAMP 4.0** / Penn State antiviral defences.

``` julia
g_pol, vs_pol = pollinator_multistressor_kg()
println("Pollinator KG conforms to ValidationSchema: ", validate_graph(g_pol, vs_pol).conforms)

dl_pol = reason_datalog(g_pol, pollinator_spillover_rules(); track_provenance = true)
hubs = Datalog.facts(dl_pol, :floral_spillover_hub)
coexp = Datalog.facts(dl_pol, :pesticide_virus_coexposure)
antiv = Datalog.facts(dl_pol, :antiviral_candidate_match)

hub_counts = Dict{Symbol, Int}()
for t in hubs
    hub_counts[t[1]] = get(hub_counts, t[1], 0) + 1
end
println("Derived floral spillover hub triples: ", length(hubs))
println("Derived pesticide-virus co-exposure triples: ", length(coexp))
println("Antiviral candidate matches (wild bee x virus x defence): ", length(antiv))

proof_pol = explain_derivation(
    dl_pol,
    :pesticide_virus_coexposure,
    :bombus_terrestris,
    :imidacloprid,
    :dwv_b,
)
println("\nProof tree for Bombus terrestris x Imidacloprid x DWV-B co-exposure:")
println(proof_pol)
```

    Pollinator KG conforms to ValidationSchema: true
    Derived floral spillover hub triples: 36
    Derived pesticide-virus co-exposure triples: 26
    Antiviral candidate matches (wild bee x virus x defence): 11

    Proof tree for Bombus terrestris x Imidacloprid x DWV-B co-exposure:
    pesticide_virus_coexposure(bombus_terrestris, imidacloprid, dwv_b) [rule 3]
      floral_spillover_hub(brassica_napus, apis_mellifera, bombus_terrestris, dwv_b) [rule 1]
        guild(apis_mellifera, managed_bee) [EDB]
        carries_virus(apis_mellifera, dwv_b) [EDB]
        visits_flower(apis_mellifera, brassica_napus) [EDB]
        visits_flower(bombus_terrestris, brassica_napus) [EDB]
        susceptible_to_virus(bombus_terrestris, dwv_b) [EDB]
      applied_to_crop(imidacloprid, brassica_napus) [EDB]
      high_toxicity_immunosuppressor(imidacloprid) [rule 2]
        agrochemical(imidacloprid) [EDB]
        sublethal_immune_suppression(imidacloprid, true) [EDB]
        acute_oral_ld50_ug_bee(imidacloprid, 0.0037) [EDB]

Now compare antiviral resilience and floral strip buffering in exact
`Rational{BigInt}` `ProbLog` (`pollinator_resilience_problog()`) and
compute exact `DecisionAnalysis` VOI for landscape pesticide-residue
monitoring (`neonic_exposure`):

``` julia
pol_prog = pollinator_resilience_problog()
pol_actions = [
    :status_quo => ["antiviral_resilience" => false, "floral_strip_buffer" => false],
    :floral_strips => ["antiviral_resilience" => false, "floral_strip_buffer" => true],
    :antiviral_dip => ["antiviral_resilience" => true, "floral_strip_buffer" => false],
    :combined => ["antiviral_resilience" => true, "floral_strip_buffer" => true],
]
pol_cmp = compare_policy_scenarios(pol_prog, pol_actions; exact = true)

dp_pol = kg_decision_problem(
    pol_prog,
    pol_actions,
    ["pollination_service_maintained" => 100, "dwv_epizootic" => -30];
    exact = true,
    states = ["neonic_exposure"],
    action_costs = [:status_quo => 0, :floral_strips => 18, :antiviral_dip => 24, :combined => 38],
    baseline = :status_quo,
)
res_pol_meu = decide(dp_pol, MaxExpectedUtility())
v_pol_evpi = evpi(dp_pol)
exp_pol = Experiment(
    Rational{BigInt}[17 // 20 3 // 20; 3 // 20 17 // 20];
    signals = [:residues_detected, :residues_clean],
    states = dp_pol.payoff.states,
)
v_pol_evsi = evsi(dp_pol, exp_pol)

dp_pol_surv = kg_decision_problem(
    pol_prog,
    pol_actions,
    ["pollination_service_maintained" => 1];
    exact = true,
    states = ["neonic_exposure"],
)
gr_pol = ChanceGuardrail(:pollination_floor, dp_pol_surv.payoff, 3 // 4, 1 // 1)
aud_pol = guardrail_audit(dp_pol, [gr_pol])

md_table(
    ["Pollinator Policy", "P(DWV Epizootic)", "P(Colony Survival)", "P(Pollination Service)"],
    [
        [
            act,
            pol_cmp[act, "dwv_epizootic"],
            pol_cmp[act, "wild_bee_colony_survival"],
            pol_cmp[act, "pollination_service_maintained"],
        ] for (act, _) in pol_actions
    ];
    digits = 4,
)
```

| Pollinator Policy | P(DWV Epizootic) | P(Colony Survival) | P(Pollination Service) |
|:---|---:|---:|---:|
| `:status_quo` | 53/125 (0.424) | 733/1250 (0.5864) | 733/1250 (0.5864) |
| `:floral_strips` | 32/125 (0.256) | 889/1250 (0.7112) | 3917/5000 (0.7834) |
| `:antiviral_dip` | 18/125 (0.144) | 993/1250 (0.7944) | 993/1250 (0.7944) |
| `:combined` | 9/125 (0.072) | 1059/1250 (0.8472) | 4427/5000 (0.8854) |

``` julia
md_table(
    ["Pollinator Decision Metric", "Exact Value"],
    [
        ["MEU optimal policy", first_choice(res_pol_meu)],
        ["Exact EVPI (knowing landscape neonicotinoid exposure)", v_pol_evpi],
        ["Exact EVSI (85%-accurate pollen-residue assay)", v_pol_evsi],
        ["Guardrail-compliant policy (`P(pollination) >= 0.75`)", aud_pol.pure_action],
        ["Guardrail shadow cost", aud_pol.shadow_cost_pure],
    ],
)
```

| Pollinator Decision Metric                            |      Exact Value |
|:------------------------------------------------------|-----------------:|
| MEU optimal policy                                    | `:floral_strips` |
| Exact EVPI (knowing landscape neonicotinoid exposure) |       11/5 (2.2) |
| Exact EVSI (85%-accurate pollen-residue assay)        |  113/500 (0.226) |
| Guardrail-compliant policy (`P(pollination) >= 0.75`) |                — |
| Guardrail shadow cost                                 |                — |

``` julia
chem_ents = sort(
    entities(g_pol; kind = :Agrochemical);
    by = e -> Float64(e.properties[:acute_oral_ld50_ug_bee]),
    rev = true,
)
chem_lbls = [e.label for e in chem_ents]
chem_tox = [-log10(Float64(e.properties[:acute_oral_ld50_ug_bee])) for e in chem_ents]
yc = collect(1:length(chem_lbls))
imm_idx = [i for (i, e) in enumerate(chem_ents) if e.properties[:sublethal_immune_suppression]]
non_idx = [i for (i, e) in enumerate(chem_ents) if !e.properties[:sublethal_immune_suppression]]

p_left = Plots.bar(
    yc[imm_idx],
    chem_tox[imm_idx];
    orientation = :h,
    bar_width = 0.56,
    color = "#C0392B",
    label = "Immune suppressing",
    yticks = (yc, chem_lbls),
    ylims = (0.3, 5.7),
    xlims = (-1.8, 3.2),
    xlabel = "Acute oral toxicity  -log10(LD50, ug/bee)",
    title = "PPDB Toxicity & Immune Suppression",
    legend = :bottomright,
)
Plots.bar!(
    p_left,
    yc[non_idx],
    chem_tox[non_idx];
    orientation = :h,
    bar_width = 0.56,
    color = "#4A6FA5",
    label = "No immune suppression",
)
Plots.plot!(p_left, [0.0, 0.0], [0.3, 5.7]; linestyle = :dash, color = "#1A202C", linewidth = 1.4, label = false)
Plots.annotate!(p_left, 0.16, 2.05, Plots.text("LD50 < 1 ug/bee\n(Datalog flag)", 8, :left, "#C0392B"))

pol_lbls = ["Status\nQuo", "Floral\nStrips", "Antiviral\nDIP/HLA", "Combined"]
pol_syms = [:status_quo, :floral_strips, :antiviral_dip, :combined]
v_poll = [Float64(pol_cmp[a, "pollination_service_maintained"]) for a in pol_syms]
v_dwv = [Float64(pol_cmp[a, "dwv_epizootic"]) for a in pol_syms]
xp = collect(1:4)

p_right = Plots.bar(
    xp .- 0.18,
    v_poll;
    bar_width = 0.34,
    color = "#2E8B57",
    label = "Pollination OK",
    xticks = (xp, pol_lbls),
    xlims = (0.4, 4.6),
    ylims = (0.0, 1.16),
    ylabel = "Exact ProbLog probability",
    title = "Pollinator Resilience (EVPI = $(round(Float64(v_pol_evpi); digits = 2)), EVSI = $(round(Float64(v_pol_evsi); digits = 2)))",
    legend = :top,
    legend_columns = 2,
)
Plots.bar!(
    p_right,
    xp .+ 0.18,
    v_dwv;
    bar_width = 0.34,
    color = "#D97706",
    alpha = 0.88,
    label = "DWV Epizootic",
)
Plots.hline!(p_right, [0.75]; linestyle = :dash, color = "#1A202C", linewidth = 1.6, label = false)
Plots.annotate!(p_right, 0.48, 0.80, Plots.text("75% guardrail", 8, :left, "#1A202C"))

fig2 = Plots.plot(
    p_left,
    p_right;
    layout = (1, 2),
    size = (980, 450),
    left_margin = 9Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 8Plots.mm,
    top_margin = 5Plots.mm,
)
png_figure(fig2)
```

<div id="fig-pollinator-spillover-decision">

![](04_ta1_holobiont_and_pollinator_kgs_files/figure-commonmark/fig-pollinator-spillover-decision-output-1.png)

Figure 2: Left: PPDB/ECOTOX acute oral bee toxicity (`-log10(LD50)` in
ug/bee) across five UK agrochemicals coloured by sublethal
immune-suppression flag alongside Datalog co-exposure status. Right:
exact ProbLog DWV epizootic risk vs pollination-service maintenance
across four HLA / Penn State intervention portfolios.

</div>

<div id="refs" class="references csl-bib-body hanging-indent">

<div id="ref-BalfourEtAl2022" class="csl-entry">

Balfour, Nicholas J., Maria Clara Castellanos, Dave Goulson, Andy
Philippides, and Christopher Johnson. 2022. “DoPI: The Database of
Pollinator Interactions.” *Ecology* 103 (11): e3801.
<https://doi.org/10.1002/ecy.3801>.

</div>

<div id="ref-CaufieldEtAl2023" class="csl-entry">

Caufield, J. Harry, Tim Putman, Kevin Schaper, et al. 2023.
“KG-Hub—Building and Exchanging Biological Knowledge Graphs.”
*Bioinformatics* 39 (7): btad418.
<https://doi.org/10.1093/bioinformatics/btad418>.

</div>

<div id="ref-KooEtAl2021" class="csl-entry">

Koo, Michelle S., Vance T. Vredenburg, John B. Deck, Deanna H. Olson,
Kathryn L. Ronnenberg, and David B. Wake. 2021. “Tracking, Synthesizing,
and Sharing Global *Batrachochytrium* Data at
<span class="nocase">AmphibianDisease.org</span>.” *Frontiers in
Veterinary Science* 8: 728232.
<https://doi.org/10.3389/fvets.2021.728232>.

</div>

<div id="ref-LewisEtAl2016" class="csl-entry">

Lewis, Kathleen A., John Tzilivakis, Douglas J. Warner, and Andrew
Green. 2016. “An International Database for Pesticide Risk Assessments
and Management.” *Human and Ecological Risk Assessment* 22 (4): 1050–64.
<https://doi.org/10.1080/10807039.2016.1169661>.

</div>

<div id="ref-MaEtAl2025" class="csl-entry">

Ma, Tian, Yue Liu, Bing Yu, et al. 2025. “DRAMP 4.0: An Open-Access Data
Repository Dedicated to the Clinical Translation of Antimicrobial
Peptides.” *Nucleic Acids Research* 53 (D1).
<https://doi.org/10.1093/nar/gkae1046>.

</div>

<div id="ref-MiharaEtAl2016" class="csl-entry">

Mihara, Tomoko, Yosuke Nishimura, Yugo Shimizu, et al. 2016. “Linking
Virus Genomes with Host Taxonomy.” *Viruses* 8 (3): 66.
<https://doi.org/10.3390/v8030066>.

</div>

<div id="ref-OliveiraEtAl2017" class="csl-entry">

Oliveira, Brunno Freire, Vinícius Avelar São-Pedro, Georgina
Santos-Barrera, Caterina Penone, and Gabriel C. Costa. 2017. “AmphiBIO,
a Global Database for Amphibian Ecological Traits.” *Scientific Data* 4:
170123. <https://doi.org/10.1038/sdata.2017.123>.

</div>

<div id="ref-PoelenEtAl2014" class="csl-entry">

Poelen, Jorrit H., James D. Simons, and Christopher J. Mungall. 2014.
“Global Biotic Interactions: An Open Infrastructure to Share and Analyze
Species-Interaction Datasets.” *Ecological Informatics* 24: 148–59.
<https://doi.org/10.1016/j.ecoinf.2014.08.005>.

</div>

<div id="ref-WoodhamsEtAl2015" class="csl-entry">

Woodhams, Douglas C., Ross A. Alford, Rachael E. Antwis, et al. 2015.
“Antifungal Isolates Database of Amphibian Skin-Associated Bacteria and
Function Against Emerging Fungal Pathogens.” *Ecology* 96 (2): 595.
<https://doi.org/10.1890/14-1837.1>.

</div>

<div id="ref-ZdoucEtAl2025" class="csl-entry">

Zdouc, Mitja M., Kai Blin, Niek L. L. Louwen, et al. 2025. “MIBiG 4.0:
Advancing Biosynthetic Gene Cluster Curation Through Global Community
Contributions.” *Nucleic Acids Research* 53 (D1).
<https://doi.org/10.1093/nar/gkae1115>.

</div>

</div>
