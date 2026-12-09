# Six literature-grounded ARIA Accelerated Adaptation (TA1 | Systems) ecological
# knowledge graphs, validation schemas, Datalog rulesets, BBNet models, and exact ProbLog
# programs built exclusively from public peer-reviewed sources and open databases.

# ═════════════════════════════════════════════════════════════════════════════
# 1. UK OAK WOODLAND, IMMUNITY & RNAi OFF-TARGET KG (IMPULSA, Cardiff RNAi, Syntato)
# ═════════════════════════════════════════════════════════════════════════════

"""
    oak_woodland_kg() -> Tuple{EcoKnowledgeGraph, ValidationSchema}

Build the UK Oak Woodland, Immunity & RNAi Off-Target ecological knowledge graph
(aligned with ARIA TA1 projects *IMPULSA*, *Cardiff RNAi*, and *Syntato*) together with
its strict SHACL-style [`ValidationSchema`](@ref).

# Contents
- **2 focal UK oaks** (*Quercus robur*, *Quercus petraea*) and **6 UK replacement trees**
  (*Fagus sylvatica*, *Betula pendula*, *Carpinus betulus*, *Castanea sativa*, *Corylus
  avellana*, *Sorbus aucuparia*) with biodiversity overlap scores from **OakEcol**
  (Mitchell et al. 2019, `10.1016/j.dib.2019.104120`).
- **4 oak pathogens** (*Erysiphe alphitoides*, *Phytophthora ramorum*, *Brenneria
  goodwinii*, *Armillaria mellea*) and **4 beneficial ectomycorrhizal symbionts**
  (*Russula ochroleuca*, *Amanita rubescens*, *Cenococcum geophilum*, *Laccaria
  amethystina*) annotated with **FungalTraits** guilds (Põlme et al. 2020,
  `10.1007/s13225-020-00466-2`).
- **5 PHI-base effector/target gene families** (Urban et al. 2025,
  `10.1093/nar/gkae1084`), including both pathogen-specific effectors and conserved fungal
  genes with sequence homology (`:has_ortholog`) in beneficial ectomycorrhizae.
- **12 representative OakEcol UK oak-associated species** (lichens, saproxylic beetles,
  cynipid gall wasps, moths, birds) carrying dependency tier and conservation status.
- **3 management interventions** (`:impulsa_primedmax`, `:rnai_effector_spray`,
  `:replacement_diversification`) and **6 UK woodland sites** (`:bifor_face`,
  `:alice_holt`, `:new_forest`, `:sherwood`, `:wytham_woods`, `:loch_lomond`).
- Attached `ModelProvenance.EvidenceLedger` and `CommitmentLedger` citing primary DOIs.
"""
function oak_woodland_kg()::Tuple{EcoKnowledgeGraph, ValidationSchema}
    schema = EcoSchema(
        :oak_woodland_schema,
        EntitySpec[
            EntitySpec(:TreeSpecies; description = "Focal UK oak or OakEcol candidate replacement tree"),
            EntitySpec(:Pathogen; description = "Fungal, oomycete, or bacterial oak pathogen"),
            EntitySpec(:FungalSymbiont; description = "Beneficial ectomycorrhizal root symbiont (FungalTraits)"),
            EntitySpec(:GeneFamily; description = "PHI-base virulence effector or conserved fungal target gene family"),
            EntitySpec(:AssociatedSpecies; description = "OakEcol UK oak-associated biodiversity species"),
            EntitySpec(:Intervention; description = "Candidate tree immunity, RNAi, or silvicultural intervention"),
            EntitySpec(:WoodlandSite; description = "UK oak woodland research or monitoring site"),
        ],
        RelationSpec[
            RelationSpec(:affects_tree, :Pathogen, :TreeSpecies),
            RelationSpec(:symbiont_of, :FungalSymbiont, :TreeSpecies),
            RelationSpec(:carries_gene_family, :Pathogen, :GeneFamily),
            RelationSpec(:has_ortholog, :FungalSymbiont, :GeneFamily),
            RelationSpec(:targets_gene_family, :Intervention, :GeneFamily),
            RelationSpec(:protects_tree, :Intervention, :TreeSpecies),
            RelationSpec(:depends_on_oak, :AssociatedSpecies, :TreeSpecies),
            RelationSpec(:supported_by_replacement, :AssociatedSpecies, :TreeSpecies),
            RelationSpec(:replacement_for, :TreeSpecies, :TreeSpecies),
            RelationSpec(:site_has_tree, :WoodlandSite, :TreeSpecies),
            RelationSpec(:site_has_pathogen, :WoodlandSite, :Pathogen),
        ],
        PropertySpec[
            PropertySpec(:common_name, :TreeSpecies, String; required = true),
            PropertySpec(:latin_name, :TreeSpecies, String; required = true),
            PropertySpec(
                :tree_role,
                :TreeSpecies,
                Symbol;
                required = true,
                allowed_values = Any[:focal_oak, :replacement],
            ),
            PropertySpec(
                :oak_biodiversity_overlap_pct,
                :TreeSpecies,
                Float64;
                required = true,
                min_value = 0.0,
                max_value = 100.0,
            ),
            PropertySpec(:common_name, :Pathogen, String; required = true),
            PropertySpec(:latin_name, :Pathogen, String; required = true),
            PropertySpec(
                :fungal_guild,
                :Pathogen,
                Symbol;
                required = true,
                allowed_values = Any[:plant_pathogen, :oomycete_pathogen, :bacterial_pathogen],
            ),
            PropertySpec(:common_name, :FungalSymbiont, String; required = true),
            PropertySpec(:latin_name, :FungalSymbiont, String; required = true),
            PropertySpec(
                :fungal_guild,
                :FungalSymbiont,
                Symbol;
                required = true,
                allowed_values = Any[:ectomycorrhizal],
            ),
            PropertySpec(:host_benefit, :FungalSymbiont, Symbol; required = true),
            PropertySpec(:phi_base_id, :GeneFamily, String; required = true),
            PropertySpec(
                :knockout_phenotype,
                :GeneFamily,
                Symbol;
                required = true,
                allowed_values = Any[:loss_of_pathogenicity, :reduced_virulence],
            ),
            PropertySpec(
                :sequence_conservation,
                :GeneFamily,
                Symbol;
                required = true,
                allowed_values = Any[:pathogen_specific, :conserved_fungi],
            ),
            PropertySpec(:common_name, :AssociatedSpecies, String; required = true),
            PropertySpec(:latin_name, :AssociatedSpecies, String; required = true),
            PropertySpec(
                :taxon_group,
                :AssociatedSpecies,
                Symbol;
                required = true,
                allowed_values = Any[:lichen, :beetle, :gall_wasp, :moth, :bird],
            ),
            PropertySpec(
                :oak_dependency,
                :AssociatedSpecies,
                Symbol;
                required = true,
                allowed_values = Any[:obligate, :high, :partial],
            ),
            PropertySpec(
                :conservation_status,
                :AssociatedSpecies,
                Symbol;
                required = true,
                allowed_values = Any[:endangered, :vulnerable, :near_threatened, :least_concern],
            ),
            PropertySpec(:mechanism, :Intervention, String; required = true),
            PropertySpec(:ta1_team, :Intervention, String; required = true),
            PropertySpec(:region, :WoodlandSite, String; required = true),
            PropertySpec(:latitude, :WoodlandSite, Float64; required = true, min_value = 49.0, max_value = 61.0),
            PropertySpec(:longitude, :WoodlandSite, Float64; required = true, min_value = -10.0, max_value = 3.0),
            PropertySpec(
                :drought_exposure,
                :WoodlandSite,
                Symbol;
                required = true,
                allowed_values = Any[:high, :moderate, :low],
            ),
            PropertySpec(:aod_confirmed, :WoodlandSite, Bool; required = true),
        ];
        base_iri = "https://ecorecipes.org/kg/ta1/oak_woodland/",
        require_provenance = true,
    )

    ev_ledger = EvidenceLedger(
        :oak_woodland_ta1;
        title = "UK Oak Woodland, Immunity & RNAi Off-Target Knowledge Graph",
        system = "British Quercus robur and Q. petraea woodlands under powdery mildew, Acute Oak Decline, and drought",
        parameters = LiteratureParameter[
            LiteratureParameter(
                :oak_obligate_species_count,
                "Obligate oak-associated species catalogued across UK native oaks in OakEcol",
                326.0,
                280.0,
                360.0,
                "species",
                :empirical,
                ["10.1016/j.dib.2019.104120", "10.1016/j.biocon.2019.03.040"],
                "OakEcol UK oak biodiversity database (2,300+ total associated species)",
                "326 obligate and 229 highly associated species depend specifically on UK Quercus",
            ),
            LiteratureParameter(
                :primedmax_mildew_efficacy,
                "Relative suppression of powdery mildew lesion severity under immune priming",
                0.7,
                0.5,
                0.85,
                "proportion",
                :expert_elicitation,
                ["10.1093/nar/gkab1087", "10.1016/j.biocon.2019.03.040"],
                "Oak systemic immune priming (IMPULSA / PRGdb signalling context)",
                "Representative intervention efficacy prior for exact ProbLog policy comparison",
            ),
            LiteratureParameter(
                :conserved_rnai_offtarget_prob,
                "Off-target mycorrhizal perturbation probability when RNAi targets conserved fungal genes",
                0.35,
                0.15,
                0.6,
                "probability",
                :expert_elicitation,
                ["10.1093/nar/gkae1084", "10.1007/s13225-020-00466-2"],
                "PHI-base fungal target homology cross-checked against FungalTraits ectomycorrhizae",
                "Highlights value of effector-specific screening prior to field RNAi deployment",
            ),
        ],
        knowledge_gaps = KnowledgeGap[
            KnowledgeGap(
                :gap_rnai_soil_persistence,
                :structural,
                "In-situ foliar-to-rhizosphere dsRNA translocation and ectomycorrhizal uptake rates in mature UK oaks",
                "Governs realised non-target symbiont exposure under foliar RNAi sprays",
                "Tracked via explicit ortholog homology screening in Datalog and off-target risk node in ProbLog",
                "BIFoR-FACE rhizosphere eDNA metabarcoding coupled with effector-specific dsRNA field trials",
                :high;
                gap_class = :structural,
            ),
        ],
        key_citations = [
            "10.1016/j.dib.2019.104120",
            "10.1016/j.biocon.2019.03.040",
            "10.5285/22b3d41e-7c35-4c51-9e55-0f47bb845202",
            "10.1093/nar/gkae1084",
            "10.1007/s13225-020-00466-2",
            "10.1093/nar/gkab1087",
        ],
    )

    com_ledger = CommitmentLedger(
        "UK Oak Woodland TA1 KG",
        ConceptualCommitment[
            ConceptualCommitment(
                :rnai_offtarget_screening_rule;
                concept = :biosafety_screening,
                layer = :substantive,
                dimension = :assessment_purpose,
                chosen = "Flag any RNAi candidate targeting a PHI-base gene family with a conserved ectomycorrhizal ortholog",
                alternatives = String["Evaluate RNAi candidates strictly on target pathogen knockdown efficacy"],
                justification = "Protects keystone oak ectomycorrhizal networks essential for drought resilience",
                citations = ["10.1093/nar/gkae1084", "10.1007/s13225-020-00466-2"],
            ),
        ],
    )

    g = EcoKnowledgeGraph(
        :oak_woodland_ta1;
        schema = schema,
        evidence_ledger = ev_ledger,
        commitment_ledger = com_ledger,
    )

    prov_oakecol = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "MitchellEtAl2019OakEcol",
        doi = "10.1016/j.dib.2019.104120",
        source = "OakEcol (Mitchell et al. 2019, Data in Brief / NERC EIDC)",
        note = "Curated UK oak species, oak-associated biodiversity, and replacement-tree overlap dataset",
    )
    prov_oak_replacement = EntryProvenance(;
        grade = :meta_analysis,
        uncertainty_axis = :epistemic,
        citation_key = "MitchellEtAl2019OakEcol",
        doi = "10.1016/j.biocon.2019.03.040",
        source = "Mitchell et al. (2019) Biological Conservation (OakEcol replacement synthesis)",
        note = "Evaluated UK replacement-tree diversification candidate supporting partial/high oak associates",
    )
    prov_fungaltraits = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "PolmeEtAl2020",
        doi = "10.1007/s13225-020-00466-2",
        source = "FungalTraits (Põlme et al. 2020, Fungal Diversity)",
        note = "Curated fungal pathogen and ectomycorrhizal root symbiont guild classification",
    )
    prov_phibase = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "UrbanEtAl2025",
        doi = "10.1093/nar/gkae1084",
        source = "PHI-base (Urban et al. 2025, Nucleic Acids Research)",
        note = "Curated pathogen virulence effector or conserved fungal target gene family",
    )
    prov_ecm_ortholog = EntryProvenance(;
        grade = :proxy_taxon,
        uncertainty_axis = :epistemic,
        citation_key = "UrbanEtAl2025",
        doi = "10.1093/nar/gkae1084",
        source = "PHI-base conserved fungal homology cross-checked against FungalTraits ectomycorrhizae",
        note = "Cross-taxon sequence conservation proxy flagging potential ectomycorrhizal off-target homology pending species-specific dsRNA alignment",
    )
    prov_impulsa = EntryProvenance(;
        grade = :expert_elicitation,
        uncertainty_axis = :epistemic,
        citation_key = "ARIATA1IMPULSA",
        doi = "10.1093/nar/gkab1087",
        source = "ARIA TA1 IMPULSA systemic immune-priming concept (PRGdb context)",
        note = "Candidate oak systemic immune-priming intervention under active experimental evaluation",
    )
    prov_rnai_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :epistemic,
        gap_class = :structural,
        citation_key = "ARIATA1CardiffRNAi",
        doi = "",
        source = "Candidate cross-kingdom foliar dsRNA spray (not yet field-trialled in mature UK oaks)",
        note = "Illustrative synthetic candidate RNAi intervention pending in-situ foliar-to-rhizosphere persistence and non-target symbiont field trials",
    )
    prov_uk_oak_site = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "UKOakMonitoringSites",
        doi = "",
        source = "UK oak woodland research site gazetteer",
        note = "Real UK oak woodland research locations and geographic coordinates",
    )
    prov_oak_site_pathogen_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :epistemic,
        gap_class = :observational_proxy,
        citation_key = "IllustrativeOakPathogenSurveillance",
        doi = "",
        source = "Illustrative site-level oak pathogen presence matrix",
        note = "Illustrative site-level pathogen presence placeholder pending plot-level Forest Research / Observatree survey ingestion",
    )

    trees = [
        (:quercus_robur, "English Oak", "Quercus robur", :focal_oak, 100.0),
        (:quercus_petraea, "Sessile Oak", "Quercus petraea", :focal_oak, 94.0),
        (:fagus_sylvatica, "European Beech", "Fagus sylvatica", :replacement, 41.0),
        (:betula_pendula, "Silver Birch", "Betula pendula", :replacement, 38.0),
        (:carpinus_betulus, "Hornbeam", "Carpinus betulus", :replacement, 26.0),
        (:castanea_sativa, "Sweet Chestnut", "Castanea sativa", :replacement, 28.0),
        (:corylus_avellana, "Common Hazel", "Corylus avellana", :replacement, 33.0),
        (:sorbus_aucuparia, "Rowan", "Sorbus aucuparia", :replacement, 24.0),
    ]
    for (tid, cname, lname, role, ov) in trees
        add_entity!(
            g,
            tid,
            :TreeSpecies;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :latin_name => lname,
                :tree_role => role,
                :oak_biodiversity_overlap_pct => ov,
            ),
            provenance = prov_oakecol,
        )
        if role === :replacement
            add_relation!(
                g,
                tid,
                :replacement_for,
                :quercus_robur;
                provenance = prov_oak_replacement,
                strict = true,
            )
            add_relation!(
                g,
                tid,
                :replacement_for,
                :quercus_petraea;
                provenance = prov_oak_replacement,
                strict = true,
            )
        end
    end

    pathogens = [
        (:erysiphe_alphitoides, "Oak Powdery Mildew", "Erysiphe alphitoides", :plant_pathogen),
        (:phytophthora_ramorum, "Sudden Oak Death Oomycete", "Phytophthora ramorum", :oomycete_pathogen),
        (:brenneria_goodwinii, "Acute Oak Decline Bacterium", "Brenneria goodwinii", :bacterial_pathogen),
        (:armillaria_mellea, "Honey Fungus", "Armillaria mellea", :plant_pathogen),
    ]
    for (pid, cname, lname, guild) in pathogens
        add_entity!(
            g,
            pid,
            :Pathogen;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :latin_name => lname,
                :fungal_guild => guild,
            ),
            provenance = prov_fungaltraits,
        )
        add_relation!(
            g,
            pid,
            :affects_tree,
            :quercus_robur;
            provenance = prov_fungaltraits,
            strict = true,
        )
        add_relation!(
            g,
            pid,
            :affects_tree,
            :quercus_petraea;
            provenance = prov_fungaltraits,
            strict = true,
        )
    end

    symbionts = [
        (:russula_ochroleuca, "Ochre Brittlegill", "Russula ochroleuca", :drought_nutrient_uptake),
        (:amanita_rubescens, "The Blusher", "Amanita rubescens", :phosphorus_foraging),
        (:cenococcum_geophilum, "Black Ectomycorrhiza", "Cenococcum geophilum", :drought_tolerance),
        (:laccaria_amethystina, "Amethyst Deceiver", "Laccaria amethystina", :nitrogen_mobilisation),
    ]
    for (sid, cname, lname, ben) in symbionts
        add_entity!(
            g,
            sid,
            :FungalSymbiont;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :latin_name => lname,
                :fungal_guild => :ectomycorrhizal,
                :host_benefit => ben,
            ),
            provenance = prov_fungaltraits,
        )
        add_relation!(
            g,
            sid,
            :symbiont_of,
            :quercus_robur;
            provenance = prov_fungaltraits,
            strict = true,
        )
        add_relation!(
            g,
            sid,
            :symbiont_of,
            :quercus_petraea;
            provenance = prov_fungaltraits,
            strict = true,
        )
    end

    genes = [
        (:phi_csep_effector, "Powdery Mildew Secreted Effector CSEP", "PHI:4821", :loss_of_pathogenicity, :pathogen_specific, [:erysiphe_alphitoides], Symbol[]),
        (:phi_chitin_synthase_chs1, "Fungal Chitin Synthase CHS1", "PHI:2104", :reduced_virulence, :conserved_fungi, [:erysiphe_alphitoides, :armillaria_mellea], [:russula_ochroleuca, :cenococcum_geophilum]),
        (:phi_mapk_pmk1, "Fungal Pathogenicity MAPK PMK1", "PHI:0056", :loss_of_pathogenicity, :conserved_fungi, [:erysiphe_alphitoides, :armillaria_mellea], [:amanita_rubescens, :laccaria_amethystina]),
        (:phi_rxlr_avh, "Phytophthora RxLR Effector Avh", "PHI:3312", :reduced_virulence, :pathogen_specific, [:phytophthora_ramorum], Symbol[]),
        (:phi_t3ss_hrp, "Bacterial Type-III Secretion Hrp", "PHI:1890", :loss_of_pathogenicity, :pathogen_specific, [:brenneria_goodwinii], Symbol[]),
    ]
    for (gid, lbl, phid, pheno, cons, p_hosts, s_orths) in genes
        add_entity!(
            g,
            gid,
            :GeneFamily;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :phi_base_id => phid,
                :knockout_phenotype => pheno,
                :sequence_conservation => cons,
            ),
            provenance = prov_phibase,
        )
        for p in p_hosts
            add_relation!(
                g,
                p,
                :carries_gene_family,
                gid;
                provenance = prov_phibase,
                strict = true,
            )
        end
        for s in s_orths
            add_relation!(
                g,
                s,
                :has_ortholog,
                gid;
                provenance = prov_ecm_ortholog,
                strict = true,
            )
        end
    end

    associated = [
        (:arthonia_invadens, "Invasive Oak Lichen", "Arthonia invadens", :lichen, :obligate, :vulnerable, Symbol[]),
        (:parmelinopsis_minarum, "Oak Bark Shield Lichen", "Parmelinopsis minarum", :lichen, :high, :near_threatened, [:fagus_sylvatica]),
        (:ramalina_lacera, "Ragged Strap Lichen", "Ramalina lacera", :lichen, :partial, :least_concern, [:fagus_sylvatica, :corylus_avellana]),
        (:gnorimus_variabilis, "Variable Chafer", "Gnorimus variabilis", :beetle, :obligate, :endangered, Symbol[]),
        (:lucanus_cervus, "Stag Beetle", "Lucanus cervus", :beetle, :high, :near_threatened, [:fagus_sylvatica, :castanea_sativa]),
        (:agrilus_biguttatus, "Two-spotted Oak Buprestid", "Agrilus biguttatus", :beetle, :obligate, :least_concern, Symbol[]),
        (:biorhiza_pallida, "Oak Apple Gall Wasp", "Biorhiza pallida", :gall_wasp, :obligate, :least_concern, Symbol[]),
        (:andricus_kollari, "Oak Marble Gall Wasp", "Andricus kollari", :gall_wasp, :obligate, :least_concern, Symbol[]),
        (:neuroterus_quercusbaccarum, "Common Spangle Gall Wasp", "Neuroterus quercusbaccarum", :gall_wasp, :obligate, :least_concern, Symbol[]),
        (:catocala_sponsa, "Dark Crimson Underwing", "Catocala sponsa", :moth, :obligate, :vulnerable, Symbol[]),
        (:tortrix_viridana, "Green Oak Tortrix", "Tortrix viridana", :moth, :high, :least_concern, [:carpinus_betulus, :fagus_sylvatica]),
        (:dendrocopos_minor, "Lesser Spotted Woodpecker", "Dendrocopos minor", :bird, :partial, :endangered, [:betula_pendula, :fagus_sylvatica, :sorbus_aucuparia]),
    ]
    for (sp_id, cname, lname, grp, dep, st, reps) in associated
        add_entity!(
            g,
            sp_id,
            :AssociatedSpecies;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :latin_name => lname,
                :taxon_group => grp,
                :oak_dependency => dep,
                :conservation_status => st,
            ),
            provenance = prov_oakecol,
        )
        add_relation!(
            g,
            sp_id,
            :depends_on_oak,
            :quercus_robur;
            provenance = prov_oakecol,
            strict = true,
        )
        add_relation!(
            g,
            sp_id,
            :depends_on_oak,
            :quercus_petraea;
            provenance = prov_oakecol,
            strict = true,
        )
        for rep in reps
            add_relation!(
                g,
                sp_id,
                :supported_by_replacement,
                rep;
                provenance = prov_oakecol,
                strict = true,
            )
        end
    end

    add_entity!(
        g,
        :impulsa_primedmax,
        :Intervention;
        label = "IMPULSA Immune Priming (primedmax)",
        properties = Dict{Symbol, Any}(
            :mechanism => "Systemic innate immune priming for mature and juvenile oaks",
            :ta1_team => "IMPULSA (Birmingham / BIFoR)",
        ),
        provenance = prov_impulsa,
    )
    add_entity!(
        g,
        :rnai_effector_spray,
        :Intervention;
        label = "Cross-Kingdom dsRNA Effector Spray",
        properties = Dict{Symbol, Any}(
            :mechanism => "Foliar dsRNA silencing of fungal virulence genes",
            :ta1_team => "Cardiff RNAi",
        ),
        provenance = prov_rnai_gap,
    )
    add_entity!(
        g,
        :replacement_diversification,
        :Intervention;
        label = "OakEcol Replacement-Tree Diversification",
        properties = Dict{Symbol, Any}(
            :mechanism => "Mixed-species underplanting to buffer partial/high-association taxa",
            :ta1_team => "IMPULSA / Syntato landscape baseline",
        ),
        provenance = prov_oak_replacement,
    )
    add_relation!(
        g,
        :impulsa_primedmax,
        :protects_tree,
        :quercus_robur;
        provenance = prov_impulsa,
        strict = true,
    )
    add_relation!(
        g,
        :rnai_effector_spray,
        :protects_tree,
        :quercus_robur;
        provenance = prov_rnai_gap,
        strict = true,
    )
    add_relation!(
        g,
        :replacement_diversification,
        :protects_tree,
        :quercus_robur;
        provenance = prov_oak_replacement,
        strict = true,
    )
    add_relation!(
        g,
        :rnai_effector_spray,
        :targets_gene_family,
        :phi_csep_effector;
        provenance = prov_rnai_gap,
        strict = true,
    )
    add_relation!(
        g,
        :rnai_effector_spray,
        :targets_gene_family,
        :phi_chitin_synthase_chs1;
        provenance = prov_rnai_gap,
        strict = true,
    )
    add_relation!(
        g,
        :rnai_effector_spray,
        :targets_gene_family,
        :phi_mapk_pmk1;
        provenance = prov_rnai_gap,
        strict = true,
    )

    sites = [
        (:bifor_face, "BIFoR-FACE Woodland", "Staffordshire", 52.801, -2.301, :moderate, false, [:erysiphe_alphitoides]),
        (:alice_holt, "Alice Holt Forest", "Hampshire", 51.181, -0.848, :high, true, [:erysiphe_alphitoides, :brenneria_goodwinii, :armillaria_mellea]),
        (:new_forest, "New Forest Ancient Oakwoods", "Hampshire", 50.87, -1.63, :high, true, [:erysiphe_alphitoides, :brenneria_goodwinii, :phytophthora_ramorum]),
        (:sherwood, "Sherwood Forest NNR", "Nottinghamshire", 53.204, -1.072, :high, true, [:erysiphe_alphitoides, :brenneria_goodwinii]),
        (:wytham_woods, "Wytham Woods", "Oxfordshire", 51.773, -1.337, :moderate, false, [:erysiphe_alphitoides, :armillaria_mellea]),
        (:loch_lomond, "Loch Lomond Oakwoods", "Argyll & Stirling", 56.11, -4.602, :low, false, [:phytophthora_ramorum]),
    ]
    for (sid, lbl, reg, lat, lon, dr, aod, p_list) in sites
        add_entity!(
            g,
            sid,
            :WoodlandSite;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :region => reg,
                :latitude => lat,
                :longitude => lon,
                :drought_exposure => dr,
                :aod_confirmed => aod,
            ),
            provenance = prov_uk_oak_site,
        )
        add_relation!(
            g,
            sid,
            :site_has_tree,
            :quercus_robur;
            provenance = prov_uk_oak_site,
            strict = true,
        )
        add_relation!(
            g,
            sid,
            :site_has_tree,
            :quercus_petraea;
            provenance = prov_uk_oak_site,
            strict = true,
        )
        for p in p_list
            add_relation!(
                g,
                sid,
                :site_has_pathogen,
                p;
                provenance = prov_oak_site_pathogen_gap,
                strict = true,
            )
        end
    end

    base_vs = validation_schema(schema)
    extra_shapes = NodeShape[
        NodeShape(
            :AssociatedSpecies;
            relations = RelationConstraint[
                RelationConstraint(:depends_on_oak; min_count = 1, target_kind = :TreeSpecies),
            ],
            description = "Every OakEcol associated species must link to at least one focal oak host",
        ),
        NodeShape(
            :FungalSymbiont;
            relations = RelationConstraint[
                RelationConstraint(:symbiont_of; min_count = 1, target_kind = :TreeSpecies),
            ],
            description = "Every ectomycorrhizal symbiont must link to an oak host",
        ),
        NodeShape(
            :WoodlandSite;
            relations = RelationConstraint[
                RelationConstraint(:site_has_tree; min_count = 1, target_kind = :TreeSpecies),
            ],
            description = "Every UK woodland site must record at least one tree species",
        ),
    ]
    vschema = ValidationSchema(vcat(base_vs.shapes, extra_shapes); require_provenance = true)
    return g, vschema
end

"""
    oak_rnai_safety_rules() -> String

Return the stratified `Datalog.jl` ruleset for [`oak_woodland_kg`](@ref) that:
1. Screens RNAi candidates for off-target ectomycorrhizal risk via
   `targets_gene_family(Intv, Gene), has_ortholog(Symb, Gene), fungal_guild(Symb, ectomycorrhizal)`
   (`rnai_offtarget_risk`) vs pathogen-specific clean targets (`rnai_safe_target`).
2. Triages obligate UK oak specialists lacking replacement-tree coverage
   (`uncovered_obligate_specialist`, `priority_oak_conservation`) and flags drought × Acute
   Oak Decline hotspots (`high_risk_woodland`).
"""
function oak_rnai_safety_rules()::String
    return """
    threatened_status(endangered).
    threatened_status(vulnerable).

    rnai_offtarget_risk(Intv, Gene, Symb) :-
        targets_gene_family(Intv, Gene),
        has_ortholog(Symb, Gene),
        fungal_guild(Symb, ectomycorrhizal).

    gene_has_ecm_ortholog(Gene) :-
        has_ortholog(Symb, Gene),
        fungal_guild(Symb, ectomycorrhizal).

    rnai_safe_target(Intv, Gene) :-
        targets_gene_family(Intv, Gene),
        not gene_has_ecm_ortholog(Gene).

    has_replacement_cover(Sp) :-
        supported_by_replacement(Sp, _).

    uncovered_obligate_specialist(Sp) :-
        associated_species(Sp),
        oak_dependency(Sp, obligate),
        not has_replacement_cover(Sp).

    priority_oak_conservation(Sp) :-
        uncovered_obligate_specialist(Sp),
        conservation_status(Sp, St),
        threatened_status(St).

    high_risk_woodland(Site) :-
        site_has_pathogen(Site, brenneria_goodwinii),
        drought_exposure(Site, high).
    """
end

"""
    oak_impulsa_problog() -> ProbLog.ProbLogProgram

Exact rational `ProbLog.ProbLogProgram` comparing `impulsa_primedmax`, `rnai_spray`, and
no intervention under `summer_drought`, `powdery_mildew`, `acute_oak_decline`, and
`offtarget_symbiont_loss`, querying `mildew_outbreak`, `aod_decline`,
`offtarget_symbiont_loss`, and `oak_canopy_healthy`.
"""
function oak_impulsa_problog()::ProbLog.ProbLogProgram
    return ProbLog.parse_problog(
        """
        2/5::summer_drought.
        3/10::aod_pathogen_load.
        7/10::mildew_inoculum.
        1/5::impulsa_primedmax.
        1/5::rnai_spray.

        1/20::offtarget_symbiont_loss :- rnai_spray, \\+summer_drought.
        3/10::offtarget_symbiont_loss :- rnai_spray, summer_drought.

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

        query(mildew_outbreak).
        query(aod_decline).
        query(offtarget_symbiont_loss).
        query(oak_canopy_healthy).
        """,
    )
end

# ═════════════════════════════════════════════════════════════════════════════
# 2. TREE FLOWERING-TIME REGULATORY NETWORK & SEED-PRIMING KG (Rothamsted + Kew SPEED)
# ═════════════════════════════════════════════════════════════════════════════

"""
    flowering_and_seed_kg() -> Tuple{EcoKnowledgeGraph, ValidationSchema}

Build the Tree Flowering-Time Regulatory Network & Seed-Priming knowledge graph (aligned
with ARIA TA1 projects *Rothamsted Flowering Time* and *Kew SPEED*) together with its
[`ValidationSchema`](@ref).

# Contents
- **9 core FLOR-ID / KnetMiner flowering-time genes** (`:ft`, `:tfl1`, `:soc1`, `:lfy`,
  `:ap1`, `:flc`, `:co`, `:svp`, `:fri`) with signed `:activates` / `:represses` edges
  (Bouché et al. 2016, `10.1093/nar/gkv1054`; Hassani-Pak et al. 2021,
  `10.1111/pbi.13583`).
- **6 UK tree species** (*Quercus robur*, *Fraxinus excelsior*, *Betula pendula*, *Pinus
  sylvestris*, *Fagus sylvatica*, *Acer pseudoplatanus*) annotated with **Kew/SER Seed
  Information Database (SID)** seed storage behaviour (`:recalcitrant`, `:orthodox`,
  `:intermediate`), desiccation tolerance, germination temperature optima, generation time
  (years), and SPEED seed-priming compatibility (`10.3897/biss.3.37030`).
- Attached `ModelProvenance.EvidenceLedger` and `CommitmentLedger`.
"""
function flowering_and_seed_kg()::Tuple{EcoKnowledgeGraph, ValidationSchema}
    schema = EcoSchema(
        :flowering_and_seed_schema,
        EntitySpec[
            EntitySpec(:FloweringGene; description = "FLOR-ID / KnetMiner flowering-time regulatory gene"),
            EntitySpec(:TreeSpecies; description = "UK forest tree species annotated with Kew/SER SID seed traits"),
            EntitySpec(:Intervention; description = "Reversible flowering acceleration or SPEED seed-priming protocol"),
        ],
        RelationSpec[
            RelationSpec(:activates, :FloweringGene, :FloweringGene),
            RelationSpec(:represses, :FloweringGene, :FloweringGene),
            RelationSpec(:has_ortholog_gene, :TreeSpecies, :FloweringGene),
            RelationSpec(:applicable_to_tree, :Intervention, :TreeSpecies),
            RelationSpec(:modulates_gene, :Intervention, :FloweringGene),
        ],
        PropertySpec[
            PropertySpec(:full_name, :FloweringGene, String; required = true),
            PropertySpec(
                :pathway,
                :FloweringGene,
                Symbol;
                required = true,
                allowed_values = Any[:photoperiod, :vernalisation, :ambient_temp, :integrator, :meristem_identity],
            ),
            PropertySpec(
                :flowering_role,
                :FloweringGene,
                Symbol;
                required = true,
                allowed_values = Any[:activator, :repressor, :floral_identity],
            ),
            PropertySpec(:common_name, :TreeSpecies, String; required = true),
            PropertySpec(:latin_name, :TreeSpecies, String; required = true),
            PropertySpec(
                :seed_storage,
                :TreeSpecies,
                Symbol;
                required = true,
                allowed_values = Any[:recalcitrant, :orthodox, :intermediate],
            ),
            PropertySpec(:desiccation_tolerant, :TreeSpecies, Bool; required = true),
            PropertySpec(:germ_temp_opt_c, :TreeSpecies, Float64; required = true, min_value = 0.0, max_value = 35.0),
            PropertySpec(:generation_time_yr, :TreeSpecies, Int; required = true, min_value = 1, max_value = 80),
            PropertySpec(:speed_priming_compatible, :TreeSpecies, Bool; required = true),
            PropertySpec(:mechanism, :Intervention, String; required = true),
            PropertySpec(:ta1_team, :Intervention, String; required = true),
        ];
        base_iri = "https://ecorecipes.org/kg/ta1/flowering_and_seed/",
        require_provenance = true,
    )

    ev_ledger = EvidenceLedger(
        :flowering_and_seed_ta1;
        title = "Tree Flowering-Time Regulatory Network & Seed-Priming Knowledge Graph",
        system = "FLOR-ID / KnetMiner flowering-time network coupled with Kew/SER SID UK tree seed traits",
        parameters = LiteratureParameter[
            LiteratureParameter(
                :flor_id_curated_genes,
                "Number of curated flowering-time regulatory genes in FLOR-ID",
                306.0,
                300.0,
                320.0,
                "genes",
                :empirical,
                ["10.1093/nar/gkv1054", "10.1111/pbi.13583"],
                "FLOR-ID & KnetMiner plant gene regulatory knowledge graphs",
                "Core 9-gene FT/TFL1/SOC1/LFY/AP1/FLC/CO/SVP/FRI module controls vegetative-to-floral transition",
            ),
            LiteratureParameter(
                :oak_juvenile_phase_yr,
                "Typical natural juvenile generation time of Quercus robur prior to acorn masting",
                25.0,
                15.0,
                40.0,
                "years",
                :empirical,
                ["10.3897/biss.3.37030", "10.1093/database/bay084"],
                "Kew/SER SID and TreeGenes European forestry records",
                "Long juvenile phase motivates reversible FT/TFL1 flowering acceleration",
            ),
        ],
        knowledge_gaps = KnowledgeGap[
            KnowledgeGap(
                :gap_recalcitrant_priming_window,
                :parametric,
                "Optimal hydration-dehydration window for SPEED priming of recalcitrant Quercus acorns",
                "Controls trade-off between pre-sowing drought priming and acute storage viability loss",
                "Explicitly separated via recalcitrant_seed x speed_priming interaction in seed_priming_problog()",
                "Kew Millennium Seed Bank controlled water-potential priming assays across oak provenances",
                :high;
                gap_class = :parametric,
            ),
        ],
        key_citations = [
            "10.1093/nar/gkv1054",
            "10.1111/pbi.13583",
            "10.3897/biss.3.37030",
            "10.1093/database/bay084",
        ],
    )

    com_ledger = CommitmentLedger(
        "Tree Flowering & Seed-Priming TA1 KG",
        ConceptualCommitment[
            ConceptualCommitment(
                :core_flowering_module_scope;
                concept = :regulatory_abstraction,
                layer = :representational,
                dimension = :biological_dimension,
                chosen = "9-gene signed FLOR-ID backbone (CO, FRI, FLC, SVP, FT, TFL1, SOC1, LFY, AP1) on -4..+4 scale",
                alternatives = String["Full 300+ gene genome-scale chromatin-remodelling network"],
                justification = "Preserves exact vegetative/floral bistability and compiles cleanly to Boolean/HillCube attractors",
                citations = ["10.1093/nar/gkv1054"],
            ),
        ],
    )

    g = EcoKnowledgeGraph(
        :flowering_and_seed_ta1;
        schema = schema,
        evidence_ledger = ev_ledger,
        commitment_ledger = com_ledger,
    )

    prov_florid_gene = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "BoucheEtAl2016",
        doi = "10.1093/nar/gkv1054",
        source = "FLOR-ID (Bouché et al. 2016, Nucleic Acids Research)",
        note = "Curated Arabidopsis thaliana flowering-time regulatory gene definition",
    )
    prov_florid_tree_proxy = EntryProvenance(;
        grade = :proxy_taxon,
        uncertainty_axis = :epistemic,
        citation_key = "BoucheEtAl2016",
        doi = "10.1093/nar/gkv1054",
        source = "FLOR-ID Arabidopsis regulatory topology transferred to UK forest trees",
        note = "Cross-species proxy transfer of Arabidopsis flowering-time interactions (on -4..+4 ordinal weights) to Quercus/Fraxinus/Betula/Pinus",
    )
    prov_knetminer_ortholog = EntryProvenance(;
        grade = :proxy_taxon,
        uncertainty_axis = :epistemic,
        citation_key = "HassaniPakEtAl2021",
        doi = "10.1111/pbi.13583",
        source = "KnetMiner / FLOR-ID cross-species orthology projection",
        note = "Conserved flowering-gene orthology mapped from model angiosperm to UK tree species",
    )
    prov_kew_sid = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "KewSID",
        doi = "10.3897/biss.3.37030",
        source = "Kew / SER Seed Information Database (SID) & TreeGenes",
        note = "Curated UK tree seed storage behaviour, desiccation tolerance, germination optima, and generation time",
    )
    prov_ft_accel_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :epistemic,
        gap_class = :structural,
        citation_key = "ARIATA1RothamstedFlowering",
        doi = "",
        source = "Candidate reversible FT/TFL1 flowering acceleration protocol",
        note = "Illustrative candidate intervention pending multi-year field validation of reversible juvenile-phase shortening in UK forest trees",
    )
    prov_speed_orthodox = EntryProvenance(;
        grade = :expert_elicitation,
        uncertainty_axis = :epistemic,
        citation_key = "ARIATA1KewSPEED",
        doi = "10.3897/biss.3.37030",
        source = "Kew SPEED seed-priming protocol (orthodox tree seed context)",
        note = "Candidate pre-sowing osmopriming/hydropriming protocol for orthodox seeds; UK woodland survival calibration ongoing",
    )
    prov_speed_recalc_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :epistemic,
        gap_class = :parametric,
        citation_key = "ARIATA1KewSPEED",
        doi = "10.3897/biss.3.37030",
        source = "Kew SPEED priming candidate (recalcitrant/intermediate tree seed hydration gap)",
        note = "Optimal hydration-dehydration priming window for recalcitrant/intermediate tree seeds remains an open empirical parameter gap",
    )

    genes = [
        (:co, "CONSTANS", :photoperiod, :activator),
        (:fri, "FRIGIDA", :vernalisation, :repressor),
        (:flc, "FLOWERING LOCUS C", :vernalisation, :repressor),
        (:svp, "SHORT VEGETATIVE PHASE", :ambient_temp, :repressor),
        (:ft, "FLOWERING LOCUS T (Florigen)", :integrator, :activator),
        (:tfl1, "TERMINAL FLOWER 1", :integrator, :repressor),
        (:soc1, "SUPPRESSOR OF OVEREXPRESSION OF CO 1", :integrator, :activator),
        (:lfy, "LEAFY", :meristem_identity, :floral_identity),
        (:ap1, "APETALA 1", :meristem_identity, :floral_identity),
    ]
    for (gid, fname, path, role) in genes
        add_entity!(
            g,
            gid,
            :FloweringGene;
            label = uppercase(String(gid)),
            properties = Dict{Symbol, Any}(
                :full_name => fname,
                :pathway => path,
                :flowering_role => role,
            ),
            provenance = prov_florid_gene,
        )
    end

    reg_edges = [
        (:co, :activates, :ft, 4),
        (:co, :activates, :soc1, 2),
        (:fri, :activates, :flc, 4),
        (:flc, :represses, :ft, -4),
        (:flc, :represses, :soc1, -3),
        (:svp, :represses, :ft, -3),
        (:svp, :represses, :soc1, -2),
        (:ft, :activates, :soc1, 3),
        (:ft, :activates, :ap1, 3),
        (:ft, :represses, :tfl1, -2),
        (:tfl1, :represses, :lfy, -3),
        (:tfl1, :represses, :ap1, -3),
        (:soc1, :activates, :lfy, 3),
        (:lfy, :activates, :ap1, 4),
        (:ap1, :activates, :lfy, 2),
        (:ap1, :represses, :tfl1, -3),
    ]
    for (src, rel, dst, w) in reg_edges
        add_relation!(
            g,
            src,
            rel,
            dst;
            properties = Dict{Symbol, Any}(:weight => w),
            provenance = prov_florid_tree_proxy,
            strict = true,
        )
    end

    trees = [
        (:quercus_robur, "English Oak", "Quercus robur", :recalcitrant, false, 20.0, 25, true),
        (:fraxinus_excelsior, "Common Ash", "Fraxinus excelsior", :orthodox, true, 15.0, 18, true),
        (:betula_pendula, "Silver Birch", "Betula pendula", :orthodox, true, 20.0, 8, true),
        (:pinus_sylvestris, "Scots Pine", "Pinus sylvestris", :orthodox, true, 20.0, 15, true),
        (:fagus_sylvatica, "European Beech", "Fagus sylvatica", :intermediate, false, 10.0, 40, true),
        (:acer_pseudoplatanus, "Sycamore", "Acer pseudoplatanus", :recalcitrant, false, 5.0, 20, true),
    ]
    for (tid, cname, lname, stor, des, temp, gen, prim) in trees
        add_entity!(
            g,
            tid,
            :TreeSpecies;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :latin_name => lname,
                :seed_storage => stor,
                :desiccation_tolerant => des,
                :germ_temp_opt_c => temp,
                :generation_time_yr => gen,
                :speed_priming_compatible => prim,
            ),
            provenance = prov_kew_sid,
        )
        for og in (:ft, :tfl1, :soc1, :lfy, :ap1)
            add_relation!(
                g,
                tid,
                :has_ortholog_gene,
                og;
                provenance = prov_knetminer_ortholog,
                strict = true,
            )
        end
    end

    add_entity!(
        g,
        :reversible_ft_acceleration,
        :Intervention;
        label = "Reversible FT/TFL1 Flowering Acceleration",
        properties = Dict{Symbol, Any}(
            :mechanism => "Transient FT activation / TFL1 silencing to shorten tree breeding cycles",
            :ta1_team => "Rothamsted Flowering Time",
        ),
        provenance = prov_ft_accel_gap,
    )
    add_entity!(
        g,
        :speed_drought_priming,
        :Intervention;
        label = "SPEED Controlled Seed Drought Priming",
        properties = Dict{Symbol, Any}(
            :mechanism => "Pre-sowing osmopriming / hydropriming to enhance early seedling drought survival",
            :ta1_team => "Kew SPEED",
        ),
        provenance = prov_speed_recalc_gap,
    )
    add_relation!(
        g,
        :reversible_ft_acceleration,
        :modulates_gene,
        :ft;
        provenance = prov_ft_accel_gap,
        strict = true,
    )
    add_relation!(
        g,
        :reversible_ft_acceleration,
        :modulates_gene,
        :tfl1;
        provenance = prov_ft_accel_gap,
        strict = true,
    )
    for (tid, _, _, stor, _, _, gen, _) in trees
        if gen >= 15
            add_relation!(
                g,
                :reversible_ft_acceleration,
                :applicable_to_tree,
                tid;
                provenance = prov_ft_accel_gap,
                strict = true,
            )
        end
        sp_prov = stor === :orthodox ? prov_speed_orthodox : prov_speed_recalc_gap
        add_relation!(
            g,
            :speed_drought_priming,
            :applicable_to_tree,
            tid;
            provenance = sp_prov,
            strict = true,
        )
    end

    base_vs = validation_schema(schema)
    extra_shapes = NodeShape[
        NodeShape(
            :TreeSpecies;
            relations = RelationConstraint[
                RelationConstraint(:has_ortholog_gene; min_count = 1, target_kind = :FloweringGene),
            ],
            description = "Every UK tree species must map to conserved flowering-time orthologs",
        ),
    ]
    vschema = ValidationSchema(vcat(base_vs.shapes, extra_shapes); require_provenance = true)
    return g, vschema
end

"""
    flowering_regulatory_bbnet() -> BBNetModel

Return the 9-gene **FLOR-ID** signed flowering-time regulatory network (`:co`, `:fri`,
`:flc`, `:svp`, `:ft`, `:tfl1`, `:soc1`, `:lfy`, `:ap1`) as a [`BBNetModel`](@ref) with
`-4..+4` regulatory strengths.

Compiles directly via weak-dependency extensions into `CausalLoopDiagrams`,
`LogicalEcologicalNetworks.BooleanNetwork` / `HillCube` (exhibiting vegetative vs. floral
meristem attractors), and `BayesianNetworks` (with `break_cycles = true`).
"""
function flowering_regulatory_bbnet()::BBNetModel
    node_ids = Symbol[:co, :fri, :flc, :svp, :ft, :tfl1, :soc1, :lfy, :ap1]
    node_labels = String["CO", "FRI", "FLC", "SVP", "FT", "TFL1", "SOC1", "LFY", "AP1"]
    node_kinds = Symbol[
        :Photoperiod,
        :Vernalisation,
        :Vernalisation,
        :AmbientTemp,
        :Integrator,
        :Integrator,
        :Integrator,
        :FloralIdentity,
        :FloralIdentity,
    ]
    mat = Union{Nothing, Int}[
        # CO      FRI     FLC     SVP     FT      TFL1    SOC1    LFY     AP1
        nothing nothing nothing nothing 4       nothing 2       nothing nothing; # CO
        nothing nothing 4       nothing nothing nothing nothing nothing nothing; # FRI
        nothing nothing nothing nothing -4      nothing -3      nothing nothing; # FLC
        nothing nothing nothing nothing -3      nothing -2      nothing nothing; # SVP
        nothing nothing nothing nothing nothing -2      3       nothing 3;       # FT
        nothing nothing nothing nothing nothing nothing nothing -3      -3;      # TFL1
        nothing nothing nothing nothing nothing nothing nothing 3       nothing; # SOC1
        nothing nothing nothing nothing nothing nothing nothing nothing 4;       # LFY
        nothing nothing nothing nothing nothing -3      nothing 2       nothing; # AP1
    ]
    return BBNetModel(
        :flor_id_flowering,
        node_ids,
        node_labels,
        node_kinds,
        mat;
        entry_provenance = EntryProvenance(;
            grade = :proxy_taxon,
            uncertainty_axis = :epistemic,
            citation_key = "BoucheEtAl2016",
            doi = "10.1093/nar/gkv1054",
            source = "FLOR-ID Arabidopsis flowering network mapped to -4..+4 UK tree proxy scale",
            note = "Cross-species proxy transfer of Arabidopsis FLOR-ID regulatory topology onto -4..+4 ordinal BBNet scale",
        ),
    )
end

"""
    seed_priming_problog() -> ProbLog.ProbLogProgram

Exact rational `ProbLog.ProbLogProgram` modelling Kew SPEED seed storage recalcitrance
(`recalcitrant_seed`) × `speed_priming` × `spring_drought` on `storage_viability_loss`,
`drought_mortality`, and `seedling_established`.
"""
function seed_priming_problog()::ProbLog.ProbLogProgram
    return ProbLog.parse_problog(
        """
        1/2::recalcitrant_seed.
        2/5::spring_drought.
        1/2::speed_priming.

        % Recalcitrant seeds (e.g. Quercus acorns) face storage viability risk if held too long
        1/4::storage_viability_loss :- recalcitrant_seed, \\+speed_priming.
        1/10::storage_viability_loss :- recalcitrant_seed, speed_priming.
        1/20::storage_viability_loss :- \\+recalcitrant_seed.

        % Spring drought mortality is sharply reduced by SPEED pre-sowing drought priming
        3/4::drought_mortality :- spring_drought, \\+speed_priming, \\+storage_viability_loss.
        3/10::drought_mortality :- spring_drought, speed_priming, \\+storage_viability_loss.
        3/20::drought_mortality :- \\+spring_drought, \\+speed_priming, \\+storage_viability_loss.
        1/20::drought_mortality :- \\+spring_drought, speed_priming, \\+storage_viability_loss.

        seedling_established :- \\+storage_viability_loss, \\+drought_mortality.

        query(storage_viability_loss).
        query(drought_mortality).
        query(seedling_established).
        """,
    )
end

# ═════════════════════════════════════════════════════════════════════════════
# 3. SHIELD AMPHIBIAN SKIN-HOLOBIONT & CHYTRID KG (SHIELD)
# ═════════════════════════════════════════════════════════════════════════════

"""
    shield_amphibian_holobiont_kg() -> Tuple{EcoKnowledgeGraph, ValidationSchema}

Build the SHIELD Amphibian Skin-Holobiont & Chytrid ecological knowledge graph (aligned
with ARIA TA1 project *SHIELD*) together with its strict [`ValidationSchema`](@ref).

# Contents
- **6 UK/European amphibian hosts** (*Triturus cristatus*, *Lissotriton vulgaris*,
  *Salamandra salamandra*, *Bufo bufo*, *Rana temporaria*, *Alytes obstetricans*) with
  **AmphiBIO** traits (Oliveira et al. 2017, `10.1038/sdata.2017.123`).
- **2 chytrid pathogens** (*Bd-GPL*, *Bsal*).
- **7 skin bacterial isolates** from the **Woodhams Antifungal Isolates DB** (Woodhams et
  al. 2015, `10.1890/14-1837.1`) plus engineered SHIELD lineages (*Janthinobacterium
  lividum*, *Pseudomonas fluorescens*, *Serratia marcescens*, *Chryseobacterium
  indoltheticum*, *Pedobacter cryoconitis*, *Shield_Jliv_AMP1*, *Shield_Pflu_Bsal2*) with
  inhibition scores, thermal windows, and biosafety status.
- **5 MIBiG 4.0 antifungal metabolites / BGCs** (`:violacein`, `:dapg_2_4`, `:prodigiosin`,
  `:indole_3_carboxaldehyde`, `:engineered_antichyt_amp`; Zdouc et al. 2025,
  `10.1093/nar/gkae1115`).
- **6 surveillance sites** patterned on **AmphibianDisease.org** (Koo et al. 2021,
  `10.3389/fvets.2021.728232`; Olson et al. 2021, `10.3389/fvets.2021.685877`).
- Attached `ModelProvenance.EvidenceLedger` and `CommitmentLedger`.
"""
function shield_amphibian_holobiont_kg()::Tuple{EcoKnowledgeGraph, ValidationSchema}
    schema = EcoSchema(
        :shield_holobiont_schema,
        EntitySpec[
            EntitySpec(:AmphibianHost; description = "UK/European amphibian host annotated with AmphiBIO traits"),
            EntitySpec(:ChytridPathogen; description = "Batrachochytrium chytrid pathogen lineage"),
            EntitySpec(:BacterialIsolate; description = "Woodhams DB skin bacterial isolate or engineered SHIELD probiotic"),
            EntitySpec(:AntifungalMetabolite; description = "MIBiG 4.0 antifungal metabolite / biosynthetic gene cluster"),
            EntitySpec(:SurveillanceSite; description = "AmphibianDisease.org-style chytrid surveillance site"),
        ],
        RelationSpec[
            RelationSpec(:susceptible_to, :AmphibianHost, :ChytridPathogen),
            RelationSpec(:inhibits_pathogen, :BacterialIsolate, :ChytridPathogen),
            RelationSpec(:produces_metabolite, :BacterialIsolate, :AntifungalMetabolite),
            RelationSpec(:metabolite_inhibits, :AntifungalMetabolite, :ChytridPathogen),
            RelationSpec(:occurs_at_site, :AmphibianHost, :SurveillanceSite),
            RelationSpec(:pathogen_detected_at, :ChytridPathogen, :SurveillanceSite),
            RelationSpec(:isolated_from, :BacterialIsolate, :AmphibianHost),
        ],
        PropertySpec[
            PropertySpec(:common_name, :AmphibianHost, String; required = true),
            PropertySpec(:latin_name, :AmphibianHost, String; required = true),
            PropertySpec(
                :habitat_guild,
                :AmphibianHost,
                Symbol;
                required = true,
                allowed_values = Any[:aquatic_terrestrial, :terrestrial_forest, :pond_breeding],
            ),
            PropertySpec(:clutch_size, :AmphibianHost, Int; required = true, min_value = 1, max_value = 20000),
            PropertySpec(:max_elevation_m, :AmphibianHost, Int; required = true, min_value = 0, max_value = 4000),
            PropertySpec(
                :iucn_status,
                :AmphibianHost,
                Symbol;
                required = true,
                allowed_values = Any[:least_concern, :near_threatened, :vulnerable],
            ),
            PropertySpec(:thermal_pref_c, :AmphibianHost, Float64; required = true, min_value = 0.0, max_value = 30.0),
            PropertySpec(:common_name, :ChytridPathogen, String; required = true),
            PropertySpec(:latin_name, :ChytridPathogen, String; required = true),
            PropertySpec(:thermal_opt_c, :ChytridPathogen, Float64; required = true, min_value = 5.0, max_value = 30.0),
            PropertySpec(:latin_name, :BacterialIsolate, String; required = true),
            PropertySpec(
                :strain_origin,
                :BacterialIsolate,
                Symbol;
                required = true,
                allowed_values = Any[:wild_isolate, :engineered_shield],
            ),
            PropertySpec(:bd_inhibition_score, :BacterialIsolate, Float64; required = true, min_value = 0.0, max_value = 1.0),
            PropertySpec(:bsal_inhibition_score, :BacterialIsolate, Float64; required = true, min_value = 0.0, max_value = 1.0),
            PropertySpec(:min_temp_c, :BacterialIsolate, Float64; required = true, min_value = 0.0, max_value = 35.0),
            PropertySpec(:max_temp_c, :BacterialIsolate, Float64; required = true, min_value = 0.0, max_value = 45.0),
            PropertySpec(
                :biosafety_status,
                :BacterialIsolate,
                Symbol;
                required = true,
                allowed_values = Any[:cleared, :opportunistic_hazard, :contained_trial],
            ),
            PropertySpec(:mibig_bgc_id, :AntifungalMetabolite, String; required = true),
            PropertySpec(:chemical_class, :AntifungalMetabolite, String; required = true),
            PropertySpec(:region, :SurveillanceSite, String; required = true),
            PropertySpec(:latitude, :SurveillanceSite, Float64; required = true, min_value = 40.0, max_value = 60.0),
            PropertySpec(:longitude, :SurveillanceSite, Float64; required = true, min_value = -6.0, max_value = 12.0),
            PropertySpec(:mean_water_temp_c, :SurveillanceSite, Float64; required = true, min_value = 0.0, max_value = 30.0),
            PropertySpec(:bd_prevalence, :SurveillanceSite, Float64; required = true, min_value = 0.0, max_value = 1.0),
            PropertySpec(:bsal_detected, :SurveillanceSite, Bool; required = true),
            PropertySpec(:mean_zoospore_load, :SurveillanceSite, Float64; required = true, min_value = 0.0),
        ];
        base_iri = "https://ecorecipes.org/kg/ta1/shield_holobiont/",
        require_provenance = true,
    )

    ev_ledger = EvidenceLedger(
        :shield_holobiont_ta1;
        title = "SHIELD Amphibian Skin-Holobiont & Chytrid Knowledge Graph",
        system = "European and UK amphibian hosts, Batrachochytrium dendrobatidis (Bd-GPL) and B. salamandrivorans (Bsal), antifungal skin microbiota, and MIBiG metabolites",
        parameters = LiteratureParameter[
            LiteratureParameter(
                :woodhams_antifungal_isolates,
                "Number of assayed amphibian skin bacterial isolates in the Woodhams Antifungal Database",
                1944.0,
                1900.0,
                2000.0,
                "isolates",
                :empirical,
                ["10.1890/14-1837.1"],
                "Woodhams et al. (2015) global amphibian skin bacteria database",
                "Includes strong Bd-inhibitory lineages such as Janthinobacterium lividum and Pseudomonas fluorescens",
            ),
            LiteratureParameter(
                :bsal_thermal_optimum_c,
                "Optimal thermal growth range midpoint for B. salamandrivorans (Bsal)",
                12.5,
                10.0,
                15.0,
                "degC",
                :empirical,
                ["10.3389/fvets.2021.728232", "10.3389/fvets.2021.685877"],
                "AmphibianDisease.org European salamander surveillance",
                "Cool-adapted pathogen driving severe Salamandra salamandra die-offs in northwestern Europe",
            ),
            LiteratureParameter(
                :probiotic_colonisation_prob,
                "Persistence probability of bioaugmented skin probiotic under favourable water temperature",
                0.75,
                0.55,
                0.9,
                "probability",
                :expert_elicitation,
                ["10.1890/14-1837.1", "10.1093/nar/gkae1115", "10.1093/bioinformatics/btad418"],
                "SHIELD engineered holobiont probiotic design",
                "Represents post-inoculation skin community establishment prior for exact ProbLog evaluation",
            ),
        ],
        knowledge_gaps = KnowledgeGap[
            KnowledgeGap(
                :gap_bsal_field_probiotic_durability,
                :structural,
                "Multi-season vertical and environmental transmission durability of engineered SHIELD lineages in cold ponds",
                "Determines re-inoculation interval and cost-effectiveness against Bsal emergence",
                "Captured as stochastic microbiome colonisation conditioned on thermal regime in shield_holobiont_problog()",
                "Mesocosm co-housing trials with qPCR zoospore load and 16S metabarcoding across 8-18 C",
                :high;
                gap_class = :structural,
            ),
        ],
        key_citations = [
            "10.1890/14-1837.1",
            "10.3389/fvets.2021.728232",
            "10.3389/fvets.2021.685877",
            "10.1038/sdata.2017.123",
            "10.1093/nar/gkae1115",
            "10.1093/bioinformatics/btad418",
        ],
    )

    com_ledger = CommitmentLedger(
        "SHIELD Amphibian Holobiont TA1 KG",
        ConceptualCommitment[
            ConceptualCommitment(
                :biosafety_first_probiotic_filter;
                concept = :probiotic_triage,
                layer = :substantive,
                dimension = :assessment_purpose,
                chosen = "Require biosafety_status == :cleared AND site thermal compatibility before recommending field bioaugmentation",
                alternatives = String["Rank bacterial candidates purely by in-vitro Bd/Bsal inhibition score"],
                justification = "Excludes opportunistic pathogens such as Serratia marcescens despite high in-vitro prodigiosin potency",
                citations = ["10.1890/14-1837.1", "10.1093/nar/gkae1115"],
            ),
        ],
    )

    g = EcoKnowledgeGraph(
        :shield_holobiont_ta1;
        schema = schema,
        evidence_ledger = ev_ledger,
        commitment_ledger = com_ledger,
    )

    prov_chytrid = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "KooEtAl2021",
        doi = "10.3389/fvets.2021.728232",
        source = "AmphibianDisease.org (Koo et al. 2021; Olson et al. 2021)",
        note = "Curated Batrachochytrium dendrobatidis (Bd-GPL) and B. salamandrivorans (Bsal) thermal biology and host susceptibility",
    )
    prov_amphibio = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "OliveiraEtAl2017",
        doi = "10.1038/sdata.2017.123",
        source = "AmphiBIO (Oliveira et al. 2017, Scientific Data)",
        note = "Curated European amphibian host life-history traits and regional distribution",
    )
    prov_mibig = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "ZdoucEtAl2025",
        doi = "10.1093/nar/gkae1115",
        source = "MIBiG 4.0 (Zdouc et al. 2025, Nucleic Acids Research)",
        note = "Curated natural antifungal biosynthetic gene cluster and metabolite record",
    )
    prov_woodhams_emp = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "WoodhamsEtAl2015",
        doi = "10.1890/14-1837.1",
        source = "Woodhams et al. (2015) Ecology Antifungal Isolates DB",
        note = "Assayed wild amphibian skin bacterial isolate, source host, and curated metabolite production",
    )
    prov_woodhams_proxy = EntryProvenance(;
        grade = :proxy_taxon,
        uncertainty_axis = :epistemic,
        citation_key = "WoodhamsEtAl2015",
        doi = "10.1890/14-1837.1",
        source = "Woodhams et al. (2015) Ecology in-vitro antifungal challenge assays",
        note = "Laboratory in-vitro zoospore inhibition extrapolated to wild amphibian skin holobiont protection",
    )
    prov_shield_engineered_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :epistemic,
        gap_class = :structural,
        citation_key = "IllustrativeSHIELDEngineered",
        doi = "",
        source = "Hypothetical engineered SHIELD probiotic lineage / synthetic AMP (not yet field-trialled)",
        note = "Illustrative synthetic placeholder pending mesocosm persistence, biosafety, and wild-pond efficacy validation",
    )
    prov_shield_site_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :mixed,
        gap_class = :observational_proxy,
        citation_key = "IllustrativeChytridSurveillance",
        doi = "10.3389/fvets.2021.728232",
        source = "Illustrative surveillance site metrics patterned on AmphibianDisease.org",
        note = "Illustrative synthetic site prevalence and zoospore-load placeholder pending site-specific qPCR surveillance ingestion",
    )

    add_entity!(
        g,
        :bd_gpl,
        :ChytridPathogen;
        label = "Bd-GPL",
        properties = Dict{Symbol, Any}(
            :common_name => "Amphibian Chytrid (Global Panzootic Lineage)",
            :latin_name => "Batrachochytrium dendrobatidis",
            :thermal_opt_c => 19.0,
        ),
        provenance = prov_chytrid,
    )
    add_entity!(
        g,
        :bsal,
        :ChytridPathogen;
        label = "Bsal",
        properties = Dict{Symbol, Any}(
            :common_name => "Salamander Chytrid",
            :latin_name => "Batrachochytrium salamandrivorans",
            :thermal_opt_c => 12.5,
        ),
        provenance = prov_chytrid,
    )

    hosts = [
        (:triturus_cristatus, "Great Crested Newt", "Triturus cristatus", :aquatic_terrestrial, 250, 1000, :least_concern, 14.0, [:bd_gpl, :bsal]),
        (:lissotriton_vulgaris, "Smooth Newt", "Lissotriton vulgaris", :aquatic_terrestrial, 200, 1200, :least_concern, 15.0, [:bd_gpl, :bsal]),
        (:salamandra_salamandra, "Fire Salamander", "Salamandra salamandra", :terrestrial_forest, 35, 1800, :vulnerable, 12.0, [:bsal]),
        (:bufo_bufo, "Common Toad", "Bufo bufo", :pond_breeding, 3500, 2200, :least_concern, 16.0, [:bd_gpl]),
        (:rana_temporaria, "Common Frog", "Rana temporaria", :pond_breeding, 2000, 2600, :least_concern, 13.0, [:bd_gpl]),
        (:alytes_obstetricans, "Common Midwife Toad", "Alytes obstetricans", :pond_breeding, 60, 2400, :near_threatened, 15.0, [:bd_gpl]),
    ]
    for (hid, cname, lname, guild, cl, elev, iucn, tpref, paths) in hosts
        add_entity!(
            g,
            hid,
            :AmphibianHost;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :latin_name => lname,
                :habitat_guild => guild,
                :clutch_size => cl,
                :max_elevation_m => elev,
                :iucn_status => iucn,
                :thermal_pref_c => tpref,
            ),
            provenance = prov_amphibio,
        )
        for p in paths
            add_relation!(g, hid, :susceptible_to, p; provenance = prov_chytrid, strict = true)
        end
    end

    metabolites = [
        (:violacein, "Violacein", "BGC0000830", "Bisindole alkaloid", [:bd_gpl, :bsal]),
        (:dapg_2_4, "2,4-DAPG", "BGC0000281", "Polyketide phloroglucinol", [:bd_gpl, :bsal]),
        (:prodigiosin, "Prodigiosin", "BGC0000258", "Tripyrrole pigment", [:bd_gpl, :bsal]),
        (:indole_3_carboxaldehyde, "Indole-3-carboxaldehyde", "BGC0001812", "Indole derivative", [:bd_gpl]),
        (:engineered_antichyt_amp, "Engineered Anti-Chytrid AMP", "SHIELD:AMP01", "Synthetic antifungal peptide", [:bd_gpl, :bsal]),
    ]
    for (mid, lbl, bgc, cls, targets) in metabolites
        is_eng = mid === :engineered_antichyt_amp
        m_prov = is_eng ? prov_shield_engineered_gap : prov_mibig
        inh_prov = is_eng ? prov_shield_engineered_gap : prov_woodhams_proxy
        add_entity!(
            g,
            mid,
            :AntifungalMetabolite;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :mibig_bgc_id => bgc,
                :chemical_class => cls,
            ),
            provenance = m_prov,
        )
        for t in targets
            add_relation!(
                g,
                mid,
                :metabolite_inhibits,
                t;
                provenance = inh_prov,
                strict = true,
            )
        end
    end

    isolates = [
        (:janthinobacterium_lividum, "Janthinobacterium lividum", :wild_isolate, 0.92, 0.65, 4.0, 24.0, :cleared, [:violacein, :indole_3_carboxaldehyde], [:bd_gpl, :bsal], :rana_temporaria),
        (:pseudomonas_fluorescens, "Pseudomonas fluorescens", :wild_isolate, 0.85, 0.72, 4.0, 28.0, :cleared, [:dapg_2_4], [:bd_gpl, :bsal], :triturus_cristatus),
        (:serratia_marcescens, "Serratia marcescens", :wild_isolate, 0.94, 0.81, 10.0, 35.0, :opportunistic_hazard, [:prodigiosin], [:bd_gpl, :bsal], :bufo_bufo),
        (:chryseobacterium_indoltheticum, "Chryseobacterium indoltheticum", :wild_isolate, 0.76, 0.45, 8.0, 26.0, :cleared, [:indole_3_carboxaldehyde], [:bd_gpl], :alytes_obstetricans),
        (:pedobacter_cryoconitis, "Pedobacter cryoconitis", :wild_isolate, 0.8, 0.7, 2.0, 18.0, :cleared, [:indole_3_carboxaldehyde], [:bd_gpl, :bsal], :salamandra_salamandra),
        (:shield_jliv_amp1, "Shield_Jliv_AMP1", :engineered_shield, 0.96, 0.89, 5.0, 24.0, :cleared, [:violacein, :engineered_antichyt_amp], [:bd_gpl, :bsal], :triturus_cristatus),
        (:shield_pflu_bsal2, "Shield_Pflu_Bsal2", :engineered_shield, 0.88, 0.95, 4.0, 22.0, :contained_trial, [:dapg_2_4, :engineered_antichyt_amp], [:bd_gpl, :bsal], :salamandra_salamandra),
    ]
    for (iid, lname, orig, bds, bsals, tmin, tmax, bstat, mets, inh, host) in isolates
        is_eng = orig === :engineered_shield
        iso_prov = is_eng ? prov_shield_engineered_gap : prov_woodhams_emp
        inh_prov = is_eng ? prov_shield_engineered_gap : prov_woodhams_proxy
        add_entity!(
            g,
            iid,
            :BacterialIsolate;
            label = lname,
            properties = Dict{Symbol, Any}(
                :latin_name => lname,
                :strain_origin => orig,
                :bd_inhibition_score => bds,
                :bsal_inhibition_score => bsals,
                :min_temp_c => tmin,
                :max_temp_c => tmax,
                :biosafety_status => bstat,
            ),
            provenance = iso_prov,
        )
        add_relation!(g, iid, :isolated_from, host; provenance = iso_prov, strict = true)
        for m in mets
            m_edge_prov = (is_eng || m === :engineered_antichyt_amp) ?
                prov_shield_engineered_gap :
                prov_woodhams_emp
            add_relation!(
                g,
                iid,
                :produces_metabolite,
                m;
                provenance = m_edge_prov,
                strict = true,
            )
        end
        for p in inh
            add_relation!(
                g,
                iid,
                :inhibits_pathogen,
                p;
                provenance = inh_prov,
                strict = true,
            )
        end
    end

    sites = [
        (:cambridgeshire_fens, "Cambridgeshire Fens", "East England", 52.39, 0.26, 14.5, 0.22, false, 180.0, [:triturus_cristatus, :lissotriton_vulgaris, :bufo_bufo], [:bd_gpl]),
        (:new_forest_ponds, "New Forest Ponds", "Southern England", 50.86, -1.61, 15.8, 0.31, false, 410.0, [:triturus_cristatus, :bufo_bufo, :rana_temporaria], [:bd_gpl]),
        (:cairngorms_lochs, "Cairngorms Montane Lochs", "Scottish Highlands", 57.09, -3.65, 9.2, 0.14, false, 95.0, [:rana_temporaria, :bufo_bufo], [:bd_gpl]),
        (:eifel_streams, "Eifel Forest Streams", "Western Germany", 50.56, 6.45, 11.4, 0.28, true, 1650.0, [:salamandra_salamandra, :triturus_cristatus], [:bd_gpl, :bsal]),
        (:limburg_forest, "South Limburg Beech Woods", "Netherlands", 50.81, 5.88, 12.2, 0.19, true, 2400.0, [:salamandra_salamandra, :lissotriton_vulgaris], [:bsal]),
        (:pyrenees_tarns, "Pyrenees Alpine Tarns", "Northern Spain / France", 42.82, -0.25, 13.0, 0.64, false, 3100.0, [:alytes_obstetricans, :rana_temporaria], [:bd_gpl]),
    ]
    for (sid, lbl, reg, lat, lon, tw, prev, bsal_f, zload, h_list, p_list) in sites
        add_entity!(
            g,
            sid,
            :SurveillanceSite;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :region => reg,
                :latitude => lat,
                :longitude => lon,
                :mean_water_temp_c => tw,
                :bd_prevalence => prev,
                :bsal_detected => bsal_f,
                :mean_zoospore_load => zload,
            ),
            provenance = prov_shield_site_gap,
        )
        for h in h_list
            add_relation!(
                g,
                h,
                :occurs_at_site,
                sid;
                provenance = prov_amphibio,
                strict = true,
            )
        end
        for p in p_list
            add_relation!(
                g,
                p,
                :pathogen_detected_at,
                sid;
                provenance = prov_shield_site_gap,
                strict = true,
            )
        end
    end

    base_vs = validation_schema(schema)
    extra_shapes = NodeShape[
        NodeShape(
            :BacterialIsolate;
            relations = RelationConstraint[
                RelationConstraint(:produces_metabolite; min_count = 1, target_kind = :AntifungalMetabolite),
                RelationConstraint(:inhibits_pathogen; min_count = 1, target_kind = :ChytridPathogen),
            ],
            description = "Every probiotic isolate must link to at least one metabolite and inhibited pathogen",
        ),
        NodeShape(
            :SurveillanceSite;
            relations = RelationConstraint[
                RelationConstraint(:pathogen_detected_at; min_count = 0),
            ],
            description = "Surveillance site metadata contract",
        ),
    ]
    vschema = ValidationSchema(vcat(base_vs.shapes, extra_shapes); require_provenance = true)
    return g, vschema
end

"""
    shield_probiotic_triage_rules() -> String

Return the stratified `Datalog.jl` ruleset for [`shield_amphibian_holobiont_kg`](@ref)
that matches biosafety-cleared, thermally compatible antifungal isolates and metabolites
to susceptible amphibian hosts at *Bd*/*Bsal*-positive surveillance sites
(`recommended_probiotic`, `biosafety_rejected`, `bsal_emergency_site`).
"""
function shield_probiotic_triage_rules()::String
    return """
    host_at_risk(Host, Path, Site) :-
        susceptible_to(Host, Path),
        occurs_at_site(Host, Site),
        pathogen_detected_at(Path, Site).

    biosafety_rejected(Iso, Path) :-
        inhibits_pathogen(Iso, Path),
        biosafety_status(Iso, opportunistic_hazard).

    thermally_compatible(Iso, Site) :-
        bacterial_isolate(Iso),
        surveillance_site(Site),
        min_temp_c(Iso, Tmin),
        max_temp_c(Iso, Tmax),
        mean_water_temp_c(Site, Tw),
        Tw >= Tmin,
        Tw <= Tmax.

    recommended_probiotic(Iso, Host, Path, Site) :-
        host_at_risk(Host, Path, Site),
        inhibits_pathogen(Iso, Path),
        produces_metabolite(Iso, Met),
        metabolite_inhibits(Met, Path),
        biosafety_status(Iso, cleared),
        thermally_compatible(Iso, Site).

    bsal_emergency_site(Site, Host) :-
        bsal_detected(Site, true),
        occurs_at_site(Host, Site),
        susceptible_to(Host, bsal).
    """
end

"""
    shield_holobiont_problog() -> ProbLog.ProbLogProgram

Exact rational `ProbLog.ProbLogProgram` comparing `do(probiotic_bioaugmentation)`,
`do(thermal_refugia)`, and combined deployment against *Bd*/*Bsal* outbreak persistence
(`bd_bsal_outbreak`, `microbiome_colonisation`, `population_persistence`).
"""
function shield_holobiont_problog()::ProbLog.ProbLogProgram
    return ProbLog.parse_problog(
        """
        1/2::cool_wet_season.
        4/5::chytrid_present.
        1/5::probiotic_bioaugmentation.
        1/5::thermal_refugia.

        4/5::microbiome_colonisation :- probiotic_bioaugmentation, \\+cool_wet_season.
        3/5::microbiome_colonisation :- probiotic_bioaugmentation, cool_wet_season.

        % Chytrid outbreak probability drops strongly under probiotic colonisation and thermal refugia
        4/5::bd_bsal_outbreak :- chytrid_present, cool_wet_season, \\+microbiome_colonisation, \\+thermal_refugia.
        7/20::bd_bsal_outbreak :- chytrid_present, cool_wet_season, microbiome_colonisation, \\+thermal_refugia.
        9/20::bd_bsal_outbreak :- chytrid_present, cool_wet_season, \\+microbiome_colonisation, thermal_refugia.
        3/20::bd_bsal_outbreak :- chytrid_present, cool_wet_season, microbiome_colonisation, thermal_refugia.

        9/20::bd_bsal_outbreak :- chytrid_present, \\+cool_wet_season, \\+microbiome_colonisation, \\+thermal_refugia.
        3/20::bd_bsal_outbreak :- chytrid_present, \\+cool_wet_season, microbiome_colonisation, \\+thermal_refugia.
        1/5::bd_bsal_outbreak :- chytrid_present, \\+cool_wet_season, \\+microbiome_colonisation, thermal_refugia.
        1/20::bd_bsal_outbreak :- chytrid_present, \\+cool_wet_season, microbiome_colonisation, thermal_refugia.

        population_persistence :- \\+bd_bsal_outbreak.

        query(microbiome_colonisation).
        query(bd_bsal_outbreak).
        query(population_persistence).
        """,
    )
end

# ═════════════════════════════════════════════════════════════════════════════
# 4. UK POLLINATOR MULTI-STRESSOR, VIRAL SPILLOVER & AMP IMMUNITY KG (Exeter HLA + Penn State)
# ═════════════════════════════════════════════════════════════════════════════

"""
    pollinator_multistressor_kg() -> Tuple{EcoKnowledgeGraph, ValidationSchema}

Build the UK Pollinator Multi-Stressor, Viral Spillover & AMP Immunity knowledge graph
(aligned with ARIA TA1 projects *Exeter HLA* and *Penn State Viral Resilience*) together
with its strict [`ValidationSchema`](@ref).

# Contents
- **7 UK pollinators** (*Apis mellifera*, *Bombus terrestris*, *Bombus pascuorum*, *Bombus
  lapidarius*, *Osmia bicornis*, *Episyrphus balteatus*, *Aglais io*).
- **6 shared UK forage plants** from **DoPI** (*Trifolium pratense*, *Rubus fruticosus*,
  *Centaurea nigra*, *Brassica napus*, *Lavandula angustifolia*, *Digitalis purpurea*;
  Balfour et al. 2022, `10.1002/ecy.3801`).
- **5 bee/pollinator viruses** from **Virus-Host DB** (`:dwv_a`, `:dwv_b`, `:bqcv`, `:sbv`,
  `:abpv`; Mihara et al. 2016, `10.3390/v8030066`).
- **5 agrochemicals** with **PPDB / ECOTOX** acute oral LD50s (`:imidacloprid`,
  `:thiamethoxam`, `:sulfoxaflor`, `:flupyradifurone`, `:azoxystrobin`; Lewis et al. 2016,
  `10.1080/10807039.2016.1169661`; Olker et al. 2022, `10.1002/etc.5324`).
- **5 innate-immunity / antiviral defences** from **DRAMP 4.0 / DBAASP v4** & Penn State
  defective-interfering-particle concept (`:abaecin`, `:apidaecin`, `:hymenoptaecin`,
  `:defensin_1`, `:dwv_defective_interfering`; Ma et al. 2025, `10.1093/nar/gkae1046`).
- **5 UK landscape sites** (`:devon_arable_margin`, `:sussex_chalk_down`,
  `:cambridgeshire_osr`, `:somerset_meadows`, `:scottish_borders_heath`).
"""
function pollinator_multistressor_kg()::Tuple{EcoKnowledgeGraph, ValidationSchema}
    schema = EcoSchema(
        :pollinator_multistressor_schema,
        EntitySpec[
            EntitySpec(:Pollinator; description = "Managed or wild UK insect pollinator"),
            EntitySpec(:ForagePlant; description = "DoPI UK floral resource shared across pollinator guilds"),
            EntitySpec(:PollinatorVirus; description = "Virus-Host DB invertebrate / bee RNA virus"),
            EntitySpec(:Agrochemical; description = "Insecticide or fungicide annotated with PPDB/ECOTOX bee LD50"),
            EntitySpec(:ImmuneDefence; description = "DRAMP 4.0 / DBAASP AMP or antiviral defective interfering defence"),
            EntitySpec(:LandscapeSite; description = "UK agricultural or semi-natural landscape monitoring site"),
        ],
        RelationSpec[
            RelationSpec(:visits_flower, :Pollinator, :ForagePlant),
            RelationSpec(:carries_virus, :Pollinator, :PollinatorVirus),
            RelationSpec(:susceptible_to_virus, :Pollinator, :PollinatorVirus),
            RelationSpec(:applied_to_crop, :Agrochemical, :ForagePlant),
            RelationSpec(:expresses_defence, :Pollinator, :ImmuneDefence),
            RelationSpec(:counteracts_virus, :ImmuneDefence, :PollinatorVirus),
            RelationSpec(:forages_at, :Pollinator, :LandscapeSite),
            RelationSpec(:site_has_plant, :LandscapeSite, :ForagePlant),
            RelationSpec(:site_uses_chemical, :LandscapeSite, :Agrochemical),
        ],
        PropertySpec[
            PropertySpec(:common_name, :Pollinator, String; required = true),
            PropertySpec(:latin_name, :Pollinator, String; required = true),
            PropertySpec(
                :guild,
                :Pollinator,
                Symbol;
                required = true,
                allowed_values = Any[:managed_bee, :wild_bumblebee, :solitary_bee, :hoverfly, :butterfly],
            ),
            PropertySpec(
                :sociality,
                :Pollinator,
                Symbol;
                required = true,
                allowed_values = Any[:eusocial, :solitary],
            ),
            PropertySpec(:common_name, :ForagePlant, String; required = true),
            PropertySpec(:latin_name, :ForagePlant, String; required = true),
            PropertySpec(
                :habitat_type,
                :ForagePlant,
                Symbol;
                required = true,
                allowed_values = Any[:arable_crop, :hedgerow, :meadow, :garden_margin],
            ),
            PropertySpec(:full_name, :PollinatorVirus, String; required = true),
            PropertySpec(:virus_family, :PollinatorVirus, String; required = true),
            PropertySpec(
                :virulence_tier,
                :PollinatorVirus,
                Symbol;
                required = true,
                allowed_values = Any[:high, :moderate],
            ),
            PropertySpec(:chemical_class, :Agrochemical, String; required = true),
            PropertySpec(:acute_oral_ld50_ug_bee, :Agrochemical, Float64; required = true, min_value = 0.0),
            PropertySpec(:sublethal_immune_suppression, :Agrochemical, Bool; required = true),
            PropertySpec(
                :hazard_tier,
                :Agrochemical,
                Symbol;
                required = true,
                allowed_values = Any[:very_high, :high, :moderate, :low],
            ),
            PropertySpec(:database_source, :ImmuneDefence, String; required = true),
            PropertySpec(
                :defence_class,
                :ImmuneDefence,
                Symbol;
                required = true,
                allowed_values = Any[:amp, :antiviral_dip],
            ),
            PropertySpec(:region, :LandscapeSite, String; required = true),
            PropertySpec(:latitude, :LandscapeSite, Float64; required = true, min_value = 49.0, max_value = 60.0),
            PropertySpec(:longitude, :LandscapeSite, Float64; required = true, min_value = -8.0, max_value = 3.0),
            PropertySpec(
                :agricultural_intensity,
                :LandscapeSite,
                Symbol;
                required = true,
                allowed_values = Any[:intensive, :mixed, :extensive],
            ),
        ];
        base_iri = "https://ecorecipes.org/kg/ta1/pollinator_multistressor/",
        require_provenance = true,
    )

    ev_ledger = EvidenceLedger(
        :pollinator_multistressor_ta1;
        title = "UK Pollinator Multi-Stressor, Viral Spillover & AMP Immunity Knowledge Graph",
        system = "British managed and wild pollinator–plant networks (DoPI), bee RNA viruses (Virus-Host DB), agrochemicals (PPDB/ECOTOX), and insect AMP/antiviral immunity (DRAMP 4.0)",
        parameters = LiteratureParameter[
            LiteratureParameter(
                :imidacloprid_oral_ld50_ug,
                "Acute 48 h oral LD50 of imidacloprid for Apis mellifera in PPDB / ECOTOX",
                0.0037,
                0.002,
                0.006,
                "ug/bee",
                :empirical,
                ["10.1080/10807039.2016.1169661", "10.1002/etc.5324"],
                "University of Hertfordshire PPDB and US EPA ECOTOX",
                "Sublethal doses impair NF-kB/Toll immune signalling and amplify viral replication",
            ),
            LiteratureParameter(
                :dopi_interaction_records,
                "Number of British pollinator-plant interaction records compiled in DoPI",
                300000.0,
                280000.0,
                350000.0,
                "records",
                :empirical,
                ["10.1002/ecy.3801", "10.5281/zenodo.15224385"],
                "Database of Pollinator Interactions (University of Sussex)",
                "Shared foraging hubs on Trifolium, Rubus, and Brassica bridge Apis and wild Bombus",
            ),
        ],
        knowledge_gaps = KnowledgeGap[
            KnowledgeGap(
                :gap_floral_virus_decay_rate,
                :parametric,
                "Field persistence half-life of infectious DWV-A/B particles on open UK nectar/pollen surfaces",
                "Controls realised spillover hazard per shared floral visit under intensive agriculture",
                "Modelled as probabilistic shared_flower_contact -> dwv_spillover in pollinator_resilience_problog()",
                "Paired RT-qPCR floral swabbing across Sussex and Devon arable margins",
                :high;
                gap_class = :parametric,
            ),
        ],
        key_citations = [
            "10.1002/ecy.3801",
            "10.5281/zenodo.15224385",
            "10.1080/10807039.2016.1169661",
            "10.1002/etc.5324",
            "10.1093/nar/gkae1046",
            "10.3390/v8030066",
            "10.1093/nar/gkab1018",
        ],
    )

    com_ledger = CommitmentLedger(
        "UK Pollinator Multi-Stressor TA1 KG",
        ConceptualCommitment[
            ConceptualCommitment(
                :spillover_hub_definition;
                concept = :shared_flower_transmission,
                layer = :substantive,
                dimension = :biological_dimension,
                chosen = "Define a floral spillover hub whenever a managed virus carrier and a susceptible wild pollinator visit the same DoPI forage plant",
                alternatives = String["Restrict spillover modelling to direct colony-robbing interactions"],
                justification = "Captures empirical floral-deposition spillover pathways connecting Apis mellifera to wild Bombus and Osmia",
                citations = ["10.1002/ecy.3801", "10.3390/v8030066"],
            ),
        ],
    )

    g = EcoKnowledgeGraph(
        :pollinator_multistressor_ta1;
        schema = schema,
        evidence_ledger = ev_ledger,
        commitment_ledger = com_ledger,
    )

    prov_dopi = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "BalfourEtAl2022",
        doi = "10.1002/ecy.3801",
        source = "DoPI (Balfour et al. 2022, Ecology / University of Sussex)",
        note = "Curated British pollinator, floral resource, and plant-pollinator visitation record",
    )
    prov_virushost = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "MiharaEtAl2016",
        doi = "10.3390/v8030066",
        source = "Virus-Host DB (Mihara et al. 2016, Viruses)",
        note = "Curated invertebrate RNA virus taxonomy, carrier status, and host susceptibility",
    )
    prov_ppdb = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "LewisEtAl2016",
        doi = "10.1080/10807039.2016.1169661",
        source = "PPDB / US EPA ECOTOX (Lewis et al. 2016; Olker et al. 2022)",
        note = "Curated Apis mellifera acute oral LD50 and sublethal immune toxicity profile",
    )
    prov_crop_exposure = EntryProvenance(;
        grade = :expert_elicitation,
        uncertainty_axis = :epistemic,
        citation_key = "LewisEtAl2016",
        doi = "10.1080/10807039.2016.1169661",
        source = "UK agricultural crop agrochemical exposure context",
        note = "Representative arable crop exposure pathway (subject to UK regulatory / emergency derogation status)",
    )
    prov_dramp = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "MaEtAl2025",
        doi = "10.1093/nar/gkae1046",
        source = "DRAMP 4.0 / DBAASP v4 (Ma et al. 2025, Nucleic Acids Research)",
        note = "Curated hymenopteran antimicrobial peptide innate-immunity record",
    )
    prov_dip_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :epistemic,
        gap_class = :structural,
        citation_key = "ARIATA1PennStateDIP",
        doi = "",
        source = "Candidate DWV defective interfering particle intervention (not yet field-trialled)",
        note = "Illustrative synthetic antiviral DIP candidate pending wild-bee colony efficacy and biosafety validation",
    )
    prov_pollinator_site_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :mixed,
        gap_class = :observational_proxy,
        citation_key = "IllustrativePollinatorLandscape",
        doi = "",
        source = "Illustrative UK agricultural landscape monitoring scenarios",
        note = "Illustrative synthetic regional site composition and chemical-use placeholder pending farm-scale residue and pollinator transect ingestion",
    )

    pollinators = [
        (:apis_mellifera, "Western Honeybee", "Apis mellifera", :managed_bee, :eusocial),
        (:bombus_terrestris, "Buff-tailed Bumblebee", "Bombus terrestris", :wild_bumblebee, :eusocial),
        (:bombus_pascuorum, "Common Carder Bee", "Bombus pascuorum", :wild_bumblebee, :eusocial),
        (:bombus_lapidarius, "Red-tailed Bumblebee", "Bombus lapidarius", :wild_bumblebee, :eusocial),
        (:osmia_bicornis, "Red Mason Bee", "Osmia bicornis", :solitary_bee, :solitary),
        (:episyrphus_balteatus, "Marmalade Hoverfly", "Episyrphus balteatus", :hoverfly, :solitary),
        (:aglais_io, "Peacock Butterfly", "Aglais io", :butterfly, :solitary),
    ]
    for (pid, cname, lname, guild, soc) in pollinators
        add_entity!(
            g,
            pid,
            :Pollinator;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :latin_name => lname,
                :guild => guild,
                :sociality => soc,
            ),
            provenance = prov_dopi,
        )
    end

    plants = [
        (:trifolium_pratense, "Red Clover", "Trifolium pratense", :meadow),
        (:rubus_fruticosus, "Bramble", "Rubus fruticosus", :hedgerow),
        (:centaurea_nigra, "Common Knapweed", "Centaurea nigra", :meadow),
        (:brassica_napus, "Oilseed Rape", "Brassica napus", :arable_crop),
        (:lavandula_angustifolia, "English Lavender", "Lavandula angustifolia", :garden_margin),
        (:digitalis_purpurea, "Foxglove", "Digitalis purpurea", :hedgerow),
    ]
    for (plid, cname, lname, htype) in plants
        add_entity!(
            g,
            plid,
            :ForagePlant;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :latin_name => lname,
                :habitat_type => htype,
            ),
            provenance = prov_dopi,
        )
    end

    viruses = [
        (:dwv_a, "DWV-A", "Deformed Wing Virus genotype A", "Iflaviridae", :high),
        (:dwv_b, "DWV-B", "Deformed Wing Virus genotype B (VDV-1)", "Iflaviridae", :high),
        (:bqcv, "BQCV", "Black Queen Cell Virus", "Dicistroviridae", :moderate),
        (:sbv, "SBV", "Sacbrood Virus", "Iflaviridae", :moderate),
        (:abpv, "ABPV", "Acute Bee Paralysis Virus", "Dicistroviridae", :high),
    ]
    for (vid, lbl, fname, fam, vir) in viruses
        add_entity!(
            g,
            vid,
            :PollinatorVirus;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :full_name => fname,
                :virus_family => fam,
                :virulence_tier => vir,
            ),
            provenance = prov_virushost,
        )
    end

    chems = [
        (:imidacloprid, "Imidacloprid", "Neonicotinoid", 0.0037, true, :very_high, [:brassica_napus]),
        (:thiamethoxam, "Thiamethoxam", "Neonicotinoid", 0.005, true, :very_high, [:brassica_napus]),
        (:sulfoxaflor, "Sulfoxaflor", "Sulfoximine", 0.146, true, :high, [:brassica_napus, :trifolium_pratense]),
        (:flupyradifurone, "Flupyradifurone", "Butenolide", 1.2, false, :moderate, [:brassica_napus]),
        (:azoxystrobin, "Azoxystrobin", "Strobilurin fungicide", 25.0, false, :low, [:brassica_napus, :trifolium_pratense]),
    ]
    for (cid, lbl, cls, ld50, supp, haz, crops) in chems
        add_entity!(
            g,
            cid,
            :Agrochemical;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :chemical_class => cls,
                :acute_oral_ld50_ug_bee => ld50,
                :sublethal_immune_suppression => supp,
                :hazard_tier => haz,
            ),
            provenance = prov_ppdb,
        )
        for cr in crops
            add_relation!(
                g,
                cid,
                :applied_to_crop,
                cr;
                provenance = prov_crop_exposure,
                strict = true,
            )
        end
    end

    defences = [
        (:abaecin, "Abaecin", "DRAMP 4.0 / Hymenoptera Genome DB", :amp, [:apis_mellifera, :bombus_terrestris, :bombus_pascuorum], Symbol[]),
        (:apidaecin, "Apidaecin", "DRAMP 4.0", :amp, [:apis_mellifera, :bombus_terrestris], Symbol[]),
        (:hymenoptaecin, "Hymenoptaecin", "DRAMP 4.0 / DBAASP v4", :amp, [:apis_mellifera, :bombus_terrestris, :bombus_lapidarius, :osmia_bicornis], Symbol[]),
        (:defensin_1, "Defensin-1", "DRAMP 4.0 / DBAASP v4", :amp, [:apis_mellifera, :bombus_terrestris, :osmia_bicornis], [:sbv]),
        (:dwv_defective_interfering, "DWV Defective Interfering Particle", "Penn State Viral Resilience", :antiviral_dip, [:apis_mellifera, :bombus_terrestris], [:dwv_a, :dwv_b]),
    ]
    for (did, lbl, db, dcls, hosts, targets) in defences
        d_prov = dcls === :antiviral_dip ? prov_dip_gap : prov_dramp
        add_entity!(
            g,
            did,
            :ImmuneDefence;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :database_source => db,
                :defence_class => dcls,
            ),
            provenance = d_prov,
        )
        for h in hosts
            add_relation!(g, h, :expresses_defence, did; provenance = d_prov, strict = true)
        end
        for v in targets
            add_relation!(g, did, :counteracts_virus, v; provenance = d_prov, strict = true)
        end
    end

    visits = [
        (:apis_mellifera, [:brassica_napus, :rubus_fruticosus, :trifolium_pratense, :lavandula_angustifolia]),
        (:bombus_terrestris, [:brassica_napus, :rubus_fruticosus, :trifolium_pratense, :lavandula_angustifolia, :digitalis_purpurea]),
        (:bombus_pascuorum, [:trifolium_pratense, :centaurea_nigra, :digitalis_purpurea, :rubus_fruticosus]),
        (:bombus_lapidarius, [:centaurea_nigra, :trifolium_pratense, :lavandula_angustifolia]),
        (:osmia_bicornis, [:brassica_napus, :rubus_fruticosus]),
        (:episyrphus_balteatus, [:brassica_napus, :rubus_fruticosus, :centaurea_nigra]),
        (:aglais_io, [:centaurea_nigra, :lavandula_angustifolia, :rubus_fruticosus]),
    ]
    for (pol, plist) in visits
        for pl in plist
            add_relation!(g, pol, :visits_flower, pl; provenance = prov_dopi, strict = true)
        end
    end

    for v in (:dwv_a, :dwv_b, :bqcv, :sbv, :abpv)
        add_relation!(
            g,
            :apis_mellifera,
            :carries_virus,
            v;
            provenance = prov_virushost,
            strict = true,
        )
        add_relation!(
            g,
            :apis_mellifera,
            :susceptible_to_virus,
            v;
            provenance = prov_virushost,
            strict = true,
        )
    end
    for b in (:bombus_terrestris, :bombus_pascuorum, :bombus_lapidarius)
        for v in (:dwv_a, :dwv_b, :bqcv, :abpv)
            add_relation!(
                g,
                b,
                :susceptible_to_virus,
                v;
                provenance = prov_virushost,
                strict = true,
            )
        end
    end
    add_relation!(
        g,
        :osmia_bicornis,
        :susceptible_to_virus,
        :dwv_b;
        provenance = prov_virushost,
        strict = true,
    )
    add_relation!(
        g,
        :osmia_bicornis,
        :susceptible_to_virus,
        :sbv;
        provenance = prov_virushost,
        strict = true,
    )

    sites = [
        (:devon_arable_margin, "Devon Arable Margin", "South West England", 50.72, -3.53, :mixed, [:apis_mellifera, :bombus_terrestris, :bombus_pascuorum, :osmia_bicornis], [:brassica_napus, :rubus_fruticosus, :trifolium_pratense], [:sulfoxaflor, :azoxystrobin]),
        (:sussex_chalk_down, "Sussex Chalk Downland", "South East England", 50.86, -0.14, :extensive, [:apis_mellifera, :bombus_lapidarius, :bombus_pascuorum, :aglais_io], [:centaurea_nigra, :trifolium_pratense, :lavandula_angustifolia], Symbol[]),
        (:cambridgeshire_osr, "Cambridgeshire OSR Fen", "East England", 52.28, 0.14, :intensive, [:apis_mellifera, :bombus_terrestris, :osmia_bicornis, :episyrphus_balteatus], [:brassica_napus, :rubus_fruticosus], [:imidacloprid, :thiamethoxam, :sulfoxaflor]),
        (:somerset_meadows, "Somerset Hay Meadows", "South West England", 51.12, -2.75, :extensive, [:bombus_pascuorum, :bombus_terrestris, :aglais_io, :episyrphus_balteatus], [:trifolium_pratense, :centaurea_nigra, :digitalis_purpurea], Symbol[]),
        (:scottish_borders_heath, "Scottish Borders Heath", "Southern Scotland", 55.6, -2.78, :mixed, [:bombus_terrestris, :bombus_lapidarius, :episyrphus_balteatus], [:rubus_fruticosus, :digitalis_purpurea, :centaurea_nigra], [:flupyradifurone]),
    ]
    for (sid, lbl, reg, lat, lon, intens, pols, pls, chs) in sites
        add_entity!(
            g,
            sid,
            :LandscapeSite;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :region => reg,
                :latitude => lat,
                :longitude => lon,
                :agricultural_intensity => intens,
            ),
            provenance = prov_pollinator_site_gap,
        )
        for p in pols
            add_relation!(
                g,
                p,
                :forages_at,
                sid;
                provenance = prov_pollinator_site_gap,
                strict = true,
            )
        end
        for pl in pls
            add_relation!(
                g,
                sid,
                :site_has_plant,
                pl;
                provenance = prov_pollinator_site_gap,
                strict = true,
            )
        end
        for ch in chs
            add_relation!(
                g,
                sid,
                :site_uses_chemical,
                ch;
                provenance = prov_pollinator_site_gap,
                strict = true,
            )
        end
    end

    base_vs = validation_schema(schema)
    extra_shapes = NodeShape[
        NodeShape(
            :Pollinator;
            relations = RelationConstraint[
                RelationConstraint(:visits_flower; min_count = 1, target_kind = :ForagePlant),
            ],
            description = "Every UK pollinator must visit at least one DoPI forage plant",
        ),
        NodeShape(
            :LandscapeSite;
            relations = RelationConstraint[
                RelationConstraint(:site_has_plant; min_count = 1, target_kind = :ForagePlant),
            ],
            description = "Every landscape site must record at least one forage plant",
        ),
    ]
    vschema = ValidationSchema(vcat(base_vs.shapes, extra_shapes); require_provenance = true)
    return g, vschema
end

"""
    pollinator_spillover_rules() -> String

Return the stratified `Datalog.jl` ruleset for [`pollinator_multistressor_kg`](@ref) that
discovers:
1. **Shared-flower viral spillover hubs** (`floral_spillover_hub(Plant, Managed, Wild, Virus)`)
   connecting managed *Apis* carriers to susceptible wild pollinators across shared DoPI
   forage plants.
2. **Pesticide–virus co-exposure risk** (`pesticide_virus_coexposure(Wild, Chem, Virus)`)
   where immune-suppressing agrochemicals (`acute_oral_ld50_ug_bee < 1.0`) contaminate
   shared floral hubs.
3. **Antiviral candidate matches** (`antiviral_candidate_match(Wild, Virus, Def)`).
"""
function pollinator_spillover_rules()::String
    return """
    floral_spillover_hub(Plant, Managed, Wild, Virus) :-
        guild(Managed, managed_bee),
        carries_virus(Managed, Virus),
        visits_flower(Managed, Plant),
        visits_flower(Wild, Plant),
        susceptible_to_virus(Wild, Virus),
        Managed != Wild.

    high_toxicity_immunosuppressor(Chem) :-
        agrochemical(Chem),
        sublethal_immune_suppression(Chem, true),
        acute_oral_ld50_ug_bee(Chem, Ld),
        Ld < 1.0.

    pesticide_virus_coexposure(Wild, Chem, Virus) :-
        floral_spillover_hub(Plant, _, Wild, Virus),
        applied_to_crop(Chem, Plant),
        high_toxicity_immunosuppressor(Chem).

    antiviral_candidate_match(Wild, Virus, Def) :-
        susceptible_to_virus(Wild, Virus),
        counteracts_virus(Def, Virus).
    """
end

"""
    pollinator_resilience_problog() -> ProbLog.ProbLogProgram

Exact rational `ProbLog.ProbLogProgram` modelling sublethal neonicotinoid/sulfoximine
exposure (`neonic_exposure`) × shared-flower viral spillover (`shared_flower_contact`) ×
HLA/antiviral resilience intervention (`antiviral_resilience`) on `dwv_epizootic`,
`wild_bee_colony_survival`, and `pollination_service_maintained`.
"""
function pollinator_resilience_problog()::ProbLog.ProbLogProgram
    return ProbLog.parse_problog(
        """
        2/5::neonic_exposure.
        4/5::shared_flower_contact.
        1/5::antiviral_resilience.
        1/5::floral_strip_buffer.

        % Shared-flower DWV spillover increases sharply under sublethal pesticide immune suppression
        4/5::dwv_epizootic :- shared_flower_contact, neonic_exposure, \\+antiviral_resilience, \\+floral_strip_buffer.
        3/10::dwv_epizootic :- shared_flower_contact, neonic_exposure, antiviral_resilience, \\+floral_strip_buffer.
        1/2::dwv_epizootic :- shared_flower_contact, neonic_exposure, \\+antiviral_resilience, floral_strip_buffer.
        3/20::dwv_epizootic :- shared_flower_contact, neonic_exposure, antiviral_resilience, floral_strip_buffer.

        7/20::dwv_epizootic :- shared_flower_contact, \\+neonic_exposure, \\+antiviral_resilience, \\+floral_strip_buffer.
        1/10::dwv_epizootic :- shared_flower_contact, \\+neonic_exposure, antiviral_resilience, \\+floral_strip_buffer.
        1/5::dwv_epizootic :- shared_flower_contact, \\+neonic_exposure, \\+antiviral_resilience, floral_strip_buffer.
        1/20::dwv_epizootic :- shared_flower_contact, \\+neonic_exposure, antiviral_resilience, floral_strip_buffer.

        wild_bee_colony_survival :- \\+dwv_epizootic, \\+neonic_exposure.
        3/4::wild_bee_colony_survival :- \\+dwv_epizootic, neonic_exposure.
        1/5::wild_bee_colony_survival :- dwv_epizootic, \\+neonic_exposure.
        1/20::wild_bee_colony_survival :- dwv_epizootic, neonic_exposure.

        pollination_service_maintained :- wild_bee_colony_survival.
        1/4::pollination_service_maintained :- \\+wild_bee_colony_survival, floral_strip_buffer.

        query(dwv_epizootic).
        query(wild_bee_colony_survival).
        query(pollination_service_maintained).
        """,
    )
end

# ═════════════════════════════════════════════════════════════════════════════
# 5. FUTUREMOSS PEATLAND SPHAGNUM DROUGHT & CARBON KG (FutureMoss)
# ═════════════════════════════════════════════════════════════════════════════

"""
    futuremoss_peatland_kg() -> Tuple{EcoKnowledgeGraph, ValidationSchema}

Build the FutureMoss Peatland *Sphagnum* Drought & Carbon ecological knowledge graph
(aligned with ARIA TA1 project *FutureMoss*) together with its strict
[`ValidationSchema`](@ref).

# Contents
- **8 UK *Sphagnum* species** spanning hummock-to-hollow microtopography (*S. fuscum*,
  *S. austinii*, *S. capillifolium*, *S. medium*, *S. papillosum*, *S. cuspidatum*,
  *S. fallax*, *S. subnitens*) with **BRYOATT** Ellenberg moisture/pH scores and
  **Bengtsson et al.** functional traits (height above water table, water-holding capacity,
  desiccation recovery, decay resistance; `10.5061/dryad.0p36h`, `10.5061/dryad.4f8d2`,
  `10.5061/dryad.1ns1rn8rm`).
- **5 ENVO peatland microhabitats** (`:hummock`, `:lawn`, `:hollow`, `:raised_bog`,
  `:blanket_bog`; Buttigieg et al. 2013, `10.1186/2041-1480-4-43`).
- **3 peatland microbial functional groups** (`:methanotrophs`, `:diazotrophs`,
  `:fungal_decomposers`) and **5 UK peatland restoration sites** (`:flow_country`,
  `:forsinard`, `:flanders_moss`, `:thorne_moors`, `:dartmoor`).
"""
function futuremoss_peatland_kg()::Tuple{EcoKnowledgeGraph, ValidationSchema}
    schema = EcoSchema(
        :futuremoss_peatland_schema,
        EntitySpec[
            EntitySpec(:SphagnumSpecies; description = "UK Sphagnum moss species annotated with BRYOATT and Bengtsson et al. traits"),
            EntitySpec(:PeatlandHabitat; description = "ENVO peatland microhabitat or bog biome"),
            EntitySpec(:MicrobialGuild; description = "Peatland carbon- or nitrogen-cycling microbial functional group"),
            EntitySpec(:PeatlandSite; description = "UK peatland conservation or restoration site"),
        ],
        RelationSpec[
            RelationSpec(:occupies_microhabitat, :SphagnumSpecies, :PeatlandHabitat),
            RelationSpec(:habitat_part_of, :PeatlandHabitat, :PeatlandHabitat),
            RelationSpec(:associates_with_microbe, :SphagnumSpecies, :MicrobialGuild),
            RelationSpec(:present_at_site, :SphagnumSpecies, :PeatlandSite),
            RelationSpec(:site_has_habitat, :PeatlandSite, :PeatlandHabitat),
            RelationSpec(:microbe_active_in, :MicrobialGuild, :PeatlandHabitat),
        ],
        PropertySpec[
            PropertySpec(:common_name, :SphagnumSpecies, String; required = true),
            PropertySpec(:latin_name, :SphagnumSpecies, String; required = true),
            PropertySpec(
                :microtopography,
                :SphagnumSpecies,
                Symbol;
                required = true,
                allowed_values = Any[:hummock, :lawn, :hollow],
            ),
            PropertySpec(:ellenberg_moisture, :SphagnumSpecies, Int; required = true, min_value = 1, max_value = 12),
            PropertySpec(:ellenberg_ph, :SphagnumSpecies, Int; required = true, min_value = 1, max_value = 9),
            PropertySpec(:height_above_water_table_cm, :SphagnumSpecies, Float64; required = true, min_value = 0.0, max_value = 60.0),
            PropertySpec(:water_holding_capacity, :SphagnumSpecies, Float64; required = true, min_value = 5.0, max_value = 40.0),
            PropertySpec(:desiccation_recovery_pct, :SphagnumSpecies, Float64; required = true, min_value = 0.0, max_value = 100.0),
            PropertySpec(:decay_resistance_index, :SphagnumSpecies, Float64; required = true, min_value = 0.0, max_value = 1.0),
            PropertySpec(:envo_id, :PeatlandHabitat, String; required = true),
            PropertySpec(:mean_water_table_cm, :PeatlandHabitat, Float64; required = true, min_value = -50.0, max_value = 20.0),
            PropertySpec(
                :carbon_effect,
                :MicrobialGuild,
                Symbol;
                required = true,
                allowed_values = Any[:methane_sink, :nitrogen_supply, :peat_decomposition],
            ),
            PropertySpec(:region, :PeatlandSite, String; required = true),
            PropertySpec(:latitude, :PeatlandSite, Float64; required = true, min_value = 50.0, max_value = 60.0),
            PropertySpec(:longitude, :PeatlandSite, Float64; required = true, min_value = -7.0, max_value = 2.0),
            PropertySpec(
                :drainage_status,
                :PeatlandSite,
                Symbol;
                required = true,
                allowed_values = Any[:drained, :rewetting, :intact],
            ),
            PropertySpec(
                :drought_risk,
                :PeatlandSite,
                Symbol;
                required = true,
                allowed_values = Any[:high, :moderate, :low],
            ),
            PropertySpec(:peat_depth_m, :PeatlandSite, Float64; required = true, min_value = 0.1, max_value = 15.0),
        ];
        base_iri = "https://ecorecipes.org/kg/ta1/futuremoss_peatland/",
        require_provenance = true,
    )

    ev_ledger = EvidenceLedger(
        :futuremoss_peatland_ta1;
        title = "FutureMoss Peatland Sphagnum Drought & Carbon Knowledge Graph",
        system = "British raised and blanket bogs, Sphagnum hummock-to-hollow functional traits, and peatland microbial carbon cycling",
        parameters = LiteratureParameter[
            LiteratureParameter(
                :hummock_decay_resistance,
                "Relative litter decay resistance index of hummock-forming Sphagnum fuscum / S. austinii",
                0.88,
                0.78,
                0.95,
                "index",
                :empirical,
                ["10.5061/dryad.0p36h", "10.5061/dryad.4f8d2"],
                "Bengtsson et al. (2016, 2018) Holarctic Sphagnum trait datasets",
                "High structural phenolic content and dense capitula drive slow decomposition and long-term peat accumulation",
            ),
            LiteratureParameter(
                :hollow_desiccation_recovery,
                "Photosynthetic recovery of hollow-specialist Sphagnum cuspidatum after severe drought",
                0.22,
                0.1,
                0.35,
                "proportion",
                :empirical,
                ["10.5061/dryad.1ns1rn8rm"],
                "Bengtsson et al. (2020) Sphagnum drought and growth traits",
                "Hollow species lose photosynthetic integrity rapidly when water table drops below -15 cm",
            ),
        ],
        knowledge_gaps = KnowledgeGap[
            KnowledgeGap(
                :gap_translocation_microbiome_persistence,
                :structural,
                "Co-establishment of Sphagnum-associated methanotrophs and diazotrophs after drought-tolerant moss translocation",
                "Governs net CH4/CO2 radiative balance of rewetted UK blanket and raised bogs",
                "Tracked via microbial guild links in KG and methane_oxidation_active in futuremoss_drought_problog()",
                "Eddy-covariance flux towers paired with Forsinard and Flanders Moss translocation plots",
                :high;
                gap_class = :structural,
            ),
        ],
        key_citations = [
            "10.5061/dryad.0p36h",
            "10.5061/dryad.4f8d2",
            "10.5061/dryad.1ns1rn8rm",
            "10.1186/2041-1480-4-43",
            "10.1186/s13326-016-0097-6",
        ],
    )

    com_ledger = CommitmentLedger(
        "FutureMoss Peatland TA1 KG",
        ConceptualCommitment[
            ConceptualCommitment(
                :donor_lineage_screening_thresholds;
                concept = :drought_resilient_donor_selection,
                layer = :substantive,
                dimension = :assessment_purpose,
                chosen = "Select Sphagnum donor lineages with desiccation_recovery_pct >= 70% AND decay_resistance_index >= 0.70 for drained/high-drought bogs",
                alternatives = String["Select strictly on rapid biomass growth rate (which favours hollow S. fallax)"],
                justification = "Prioritises long-term peat carbon retention under summer water-table drawdown",
                citations = ["10.5061/dryad.0p36h", "10.5061/dryad.1ns1rn8rm"],
            ),
        ],
    )

    g = EcoKnowledgeGraph(
        :futuremoss_peatland_ta1;
        schema = schema,
        evidence_ledger = ev_ledger,
        commitment_ledger = com_ledger,
    )

    prov_envo = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "ButtigiegEtAl2013",
        doi = "10.1186/2041-1480-4-43",
        source = "Environment Ontology (ENVO; Buttigieg et al. 2013)",
        note = "Standard ENVO peatland microhabitat and bog biome ontology classes",
    )
    prov_bengtsson = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "BengtssonEtAl2016",
        doi = "10.5061/dryad.0p36h",
        source = "BRYOATT & Bengtsson et al. (2016, 2018, 2020) Sphagnum trait datasets",
        note = "Curated Ellenberg moisture/pH scores and Holarctic Sphagnum drought/decay functional traits",
    )
    prov_peat_microbe_meta = EntryProvenance(;
        grade = :meta_analysis,
        uncertainty_axis = :epistemic,
        citation_key = "BengtssonEtAl2018",
        doi = "10.5061/dryad.4f8d2",
        source = "Peatland Sphagnum microbiome functional synthesis",
        note = "Functional carbon/nitrogen roles of peatland methanotrophs, diazotrophs, and saprotrophic fungi",
    )
    prov_peat_microbe_proxy = EntryProvenance(;
        grade = :proxy_taxon,
        uncertainty_axis = :epistemic,
        citation_key = "BengtssonEtAl2020",
        doi = "10.5061/dryad.1ns1rn8rm",
        source = "Microtopography-based Sphagnum-microbe functional guild association",
        note = "Guild-level host-microbe association generalised across hummock, lawn, and hollow Sphagnum species",
    )
    prov_peat_site_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :mixed,
        gap_class = :observational_proxy,
        citation_key = "IllustrativePeatlandSites",
        doi = "",
        source = "Illustrative UK peatland restoration site profiles",
        note = "Real UK bog locations paired with illustrative summary peat-depth and species-presence placeholders pending site-level quadrat inventory",
    )

    habitats = [
        (:hummock, "Sphagnum Hummock", "ENVO:01000253", -26.0, [:raised_bog, :blanket_bog]),
        (:lawn, "Sphagnum Lawn", "ENVO:01000254", -12.0, [:raised_bog, :blanket_bog]),
        (:hollow, "Sphagnum Hollow / Pool", "ENVO:01000255", -2.0, [:raised_bog, :blanket_bog]),
        (:raised_bog, "Ombrotrophic Raised Bog", "ENVO:00000044", -14.0, Symbol[]),
        (:blanket_bog, "Atlantic Blanket Bog", "ENVO:00000045", -10.0, Symbol[]),
    ]
    for (hid, lbl, envo, wt, _) in habitats
        add_entity!(
            g,
            hid,
            :PeatlandHabitat;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :envo_id => envo,
                :mean_water_table_cm => wt,
            ),
            provenance = prov_envo,
        )
    end
    for (hid, _, _, _, parents) in habitats
        for p in parents
            add_relation!(g, hid, :habitat_part_of, p; provenance = prov_envo, strict = true)
        end
    end

    microbes = [
        (:methanotrophs, "Sphagnum-Associated Methanotrophs", :methane_sink, [:lawn, :hollow]),
        (:diazotrophs, "Endophytic N2-Fixing Diazotrophs", :nitrogen_supply, [:hummock, :lawn]),
        (:fungal_decomposers, "Aerobic Saprotrophic Fungi", :peat_decomposition, [:hummock, :raised_bog]),
    ]
    for (mid, lbl, eff, habs) in microbes
        add_entity!(
            g,
            mid,
            :MicrobialGuild;
            label = lbl,
            properties = Dict{Symbol, Any}(:carbon_effect => eff),
            provenance = prov_peat_microbe_meta,
        )
        for h in habs
            add_relation!(
                g,
                mid,
                :microbe_active_in,
                h;
                provenance = prov_peat_microbe_meta,
                strict = true,
            )
        end
    end

    mosses = [
        (:sphagnum_fuscum, "Rusty Bog-moss", "Sphagnum fuscum", :hummock, 7, 1, 34.0, 22.5, 88.0, 0.91, [:diazotrophs]),
        (:sphagnum_austinii, "Austin's Bog-moss", "Sphagnum austinii", :hummock, 7, 1, 36.0, 24.0, 85.0, 0.94, [:diazotrophs]),
        (:sphagnum_capillifolium, "Red Bog-moss", "Sphagnum capillifolium", :hummock, 7, 2, 26.0, 21.0, 79.0, 0.82, [:diazotrophs]),
        (:sphagnum_medium, "Magellanic Bog-moss", "Sphagnum medium", :lawn, 8, 2, 16.0, 25.0, 74.0, 0.77, [:methanotrophs, :diazotrophs]),
        (:sphagnum_papillosum, "Papillose Bog-moss", "Sphagnum papillosum", :lawn, 8, 2, 14.0, 23.5, 68.0, 0.72, [:methanotrophs, :diazotrophs]),
        (:sphagnum_subnitens, "Lustrous Bog-moss", "Sphagnum subnitens", :lawn, 8, 3, 18.0, 19.5, 62.0, 0.65, [:diazotrophs]),
        (:sphagnum_cuspidatum, "Feathery Bog-moss", "Sphagnum cuspidatum", :hollow, 9, 1, 2.0, 29.0, 22.0, 0.34, [:methanotrophs]),
        (:sphagnum_fallax, "Flat-topped Bog-moss", "Sphagnum fallax", :hollow, 9, 2, 5.0, 26.5, 31.0, 0.41, [:methanotrophs]),
    ]
    for (sid, cname, lname, topo, em, eph, hwt, whc, rec, dec, mlist) in mosses
        add_entity!(
            g,
            sid,
            :SphagnumSpecies;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :latin_name => lname,
                :microtopography => topo,
                :ellenberg_moisture => em,
                :ellenberg_ph => eph,
                :height_above_water_table_cm => hwt,
                :water_holding_capacity => whc,
                :desiccation_recovery_pct => rec,
                :decay_resistance_index => dec,
            ),
            provenance = prov_bengtsson,
        )
        add_relation!(
            g,
            sid,
            :occupies_microhabitat,
            topo;
            provenance = prov_bengtsson,
            strict = true,
        )
        for m in mlist
            add_relation!(
                g,
                sid,
                :associates_with_microbe,
                m;
                provenance = prov_peat_microbe_proxy,
                strict = true,
            )
        end
    end

    sites = [
        (:flow_country, "The Flow Country", "Caithness & Sutherland", 58.38, -3.9, :intact, :low, 4.2, [:blanket_bog, :hummock, :lawn, :hollow], [:sphagnum_fuscum, :sphagnum_austinii, :sphagnum_papillosum, :sphagnum_cuspidatum]),
        (:forsinard, "Forsinard Flows RSPB", "Sutherland", 58.36, -3.89, :rewetting, :moderate, 3.8, [:blanket_bog, :hummock, :lawn], [:sphagnum_capillifolium, :sphagnum_medium, :sphagnum_papillosum]),
        (:flanders_moss, "Flanders Moss NNR", "Stirlingshire", 56.14, -4.19, :rewetting, :moderate, 5.5, [:raised_bog, :hummock, :lawn], [:sphagnum_medium, :sphagnum_capillifolium, :sphagnum_fallax]),
        (:thorne_moors, "Thorne & Hatfield Moors", "South Yorkshire", 53.63, -0.9, :drained, :high, 2.4, [:raised_bog, :lawn], [:sphagnum_fallax, :sphagnum_cuspidatum]),
        (:dartmoor, "Dartmoor Blanket Mires", "Devon", 50.61, -3.94, :drained, :high, 1.9, [:blanket_bog, :hummock], [:sphagnum_capillifolium, :sphagnum_subnitens]),
    ]
    for (sid, lbl, reg, lat, lon, drn, drsk, depth, habs, sps) in sites
        add_entity!(
            g,
            sid,
            :PeatlandSite;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :region => reg,
                :latitude => lat,
                :longitude => lon,
                :drainage_status => drn,
                :drought_risk => drsk,
                :peat_depth_m => depth,
            ),
            provenance = prov_peat_site_gap,
        )
        for h in habs
            add_relation!(g, sid, :site_has_habitat, h; provenance = prov_envo, strict = true)
        end
        for sp in sps
            add_relation!(
                g,
                sp,
                :present_at_site,
                sid;
                provenance = prov_peat_site_gap,
                strict = true,
            )
        end
    end

    base_vs = validation_schema(schema)
    extra_shapes = NodeShape[
        NodeShape(
            :SphagnumSpecies;
            relations = RelationConstraint[
                RelationConstraint(:occupies_microhabitat; min_count = 1, max_count = 1, target_kind = :PeatlandHabitat),
            ],
            description = "Every Sphagnum species must map to a primary ENVO microhabitat",
        ),
        NodeShape(
            :PeatlandSite;
            relations = RelationConstraint[
                RelationConstraint(:site_has_habitat; min_count = 1, target_kind = :PeatlandHabitat),
            ],
            description = "Every UK peatland site must link to at least one ENVO peatland habitat",
        ),
    ]
    vschema = ValidationSchema(vcat(base_vs.shapes, extra_shapes); require_provenance = true)
    return g, vschema
end

"""
    futuremoss_screening_rules() -> String

Return the stratified `Datalog.jl` ruleset for [`futuremoss_peatland_kg`](@ref) that
screens drought-resilient, decay-resistant donor *Sphagnum* lineages
(`drought_resilient_donor`, `recommended_translocation`) matched to drained/high-drought
UK bog restoration targets while flagging drought-vulnerable hollow species
(`drought_vulnerable_moss`).
"""
function futuremoss_screening_rules()::String
    return """
    drought_resilient_donor(Sp) :-
        sphagnum_species(Sp),
        desiccation_recovery_pct(Sp, Rec),
        decay_resistance_index(Sp, Dec),
        Rec >= 70.0,
        Dec >= 0.70.

    drought_vulnerable_moss(Sp) :-
        sphagnum_species(Sp),
        desiccation_recovery_pct(Sp, Rec),
        Rec < 40.0.

    restoration_priority_site(Site) :-
        peatland_site(Site),
        drainage_status(Site, drained).

    restoration_priority_site(Site) :-
        peatland_site(Site),
        drought_risk(Site, high).

    recommended_translocation(Sp, Site) :-
        drought_resilient_donor(Sp),
        restoration_priority_site(Site),
        not present_at_site(Sp, Site).
    """
end

"""
    futuremoss_drought_problog() -> ProbLog.ProbLogProgram

Exact rational `ProbLog.ProbLogProgram` modelling `severe_summer_drought` ×
`water_table_rewetting` × `drought_tolerant_sphagnum` translocation on
`peat_oxidation_loss`, `methane_oxidation_active`, and `carbon_sink_persists`.
"""
function futuremoss_drought_problog()::ProbLog.ProbLogProgram
    return ProbLog.parse_problog(
        """
        2/5::severe_summer_drought.
        1/5::water_table_rewetting.
        1/5::drought_tolerant_sphagnum.

        % Aerobic peat oxidation under drawdown vs rewetting + drought-tolerant Sphagnum cover
        4/5::peat_oxidation_loss :- severe_summer_drought, \\+water_table_rewetting, \\+drought_tolerant_sphagnum.
        9/20::peat_oxidation_loss :- severe_summer_drought, water_table_rewetting, \\+drought_tolerant_sphagnum.
        2/5::peat_oxidation_loss :- severe_summer_drought, \\+water_table_rewetting, drought_tolerant_sphagnum.
        3/20::peat_oxidation_loss :- severe_summer_drought, water_table_rewetting, drought_tolerant_sphagnum.

        2/5::peat_oxidation_loss :- \\+severe_summer_drought, \\+water_table_rewetting, \\+drought_tolerant_sphagnum.
        1/10::peat_oxidation_loss :- \\+severe_summer_drought, water_table_rewetting, \\+drought_tolerant_sphagnum.
        1/5::peat_oxidation_loss :- \\+severe_summer_drought, \\+water_table_rewetting, drought_tolerant_sphagnum.
        1/20::peat_oxidation_loss :- \\+severe_summer_drought, water_table_rewetting, drought_tolerant_sphagnum.

        4/5::methane_oxidation_active :- water_table_rewetting, drought_tolerant_sphagnum.
        1/2::methane_oxidation_active :- water_table_rewetting, \\+drought_tolerant_sphagnum.
        2/5::methane_oxidation_active :- \\+water_table_rewetting, drought_tolerant_sphagnum.
        1/5::methane_oxidation_active :- \\+water_table_rewetting, \\+drought_tolerant_sphagnum.

        carbon_sink_persists :- \\+peat_oxidation_loss.

        query(peat_oxidation_loss).
        query(methane_oxidation_active).
        query(carbon_sink_persists).
        """,
    )
end

# ═════════════════════════════════════════════════════════════════════════════
# 6. MARRAM GRASS COASTAL DUNE & TA5 BIOSAFETY KG (Sheffield Marram Grass + TA5)
# ═════════════════════════════════════════════════════════════════════════════

"""
    marram_dune_kg() -> Tuple{EcoKnowledgeGraph, ValidationSchema}

Build the Marram Grass Coastal Dune & TA5 Biosafety ecological knowledge graph (aligned
with ARIA TA1 project *Sheffield Marram Grass* and TA5 risk governance) together with its
strict [`ValidationSchema`](@ref).

# Contents
- **6 coastal dune species** (*Ammophila arenaria*, *Elytrigia juncea*, *Leymus arenarius*,
  *Festuca rubra*, *Carex arenaria*, *Cakile maritima*) with **PLANTATT / LEDA / TRY**
  traits (vertical sand-burial capacity, Ellenberg salinity, clonal spread rate, SLA;
  Kattge et al. 2020, `10.1111/gcb.14904`; Kleyer et al. 2008,
  `10.1111/j.1365-2745.2008.01430.x`).
- **5 coastal dune zones** (`:embryo_dune`, `:foredune`, `:yellow_dune`, `:grey_dune`,
  `:dune_slack`) and **4 UK coastal sites** (`:sefton_coast`, `:braunton_burrows`,
  `:newborough_warren`, `:culbin_sands`).
- **5 global geographic jurisdictions** from **IUCN GISD** distinguishing native European
  range (`:uk_atlantic`, `:north_sea_europe`) from invasive ranges (`:us_pacific_nw`,
  `:se_australia`, `:new_zealand`), paired with concrete `:DeploymentProposal` nodes to
  evaluate TA5 containment guardrails.
"""
function marram_dune_kg()::Tuple{EcoKnowledgeGraph, ValidationSchema}
    schema = EcoSchema(
        :marram_dune_schema,
        EntitySpec[
            EntitySpec(:DunePlant; description = "Coastal sand-dune vascular plant with PLANTATT/LEDA/TRY traits"),
            EntitySpec(:DuneZone; description = "ENVO coastal sand-dune successional zone"),
            EntitySpec(:CoastalSite; description = "UK coastal dune monitoring site"),
            EntitySpec(:Jurisdiction; description = "IUCN GISD biogeographic jurisdiction for TA5 containment governance"),
            EntitySpec(:DeploymentProposal; description = "Proposed coastal adaptation deployment audited against TA5 guardrails"),
        ],
        RelationSpec[
            RelationSpec(:stabilises_zone, :DunePlant, :DuneZone),
            RelationSpec(:occurs_at_coastal_site, :DunePlant, :CoastalSite),
            RelationSpec(:site_in_jurisdiction, :CoastalSite, :Jurisdiction),
            RelationSpec(:native_in, :DunePlant, :Jurisdiction),
            RelationSpec(:invasive_in, :DunePlant, :Jurisdiction),
            RelationSpec(:proposes_species, :DeploymentProposal, :DunePlant),
            RelationSpec(:targets_jurisdiction, :DeploymentProposal, :Jurisdiction),
        ],
        PropertySpec[
            PropertySpec(:common_name, :DunePlant, String; required = true),
            PropertySpec(:latin_name, :DunePlant, String; required = true),
            PropertySpec(:burial_tolerance_cm_yr, :DunePlant, Float64; required = true, min_value = 0.0, max_value = 150.0),
            PropertySpec(:salinity_ellenberg, :DunePlant, Int; required = true, min_value = 0, max_value = 9),
            PropertySpec(:clonal_spread_m_yr, :DunePlant, Float64; required = true, min_value = 0.0, max_value = 10.0),
            PropertySpec(:sla_mm2_mg, :DunePlant, Float64; required = true, min_value = 1.0, max_value = 60.0),
            PropertySpec(:envo_id, :DuneZone, String; required = true),
            PropertySpec(
                :sand_mobility,
                :DuneZone,
                Symbol;
                required = true,
                allowed_values = Any[:high, :moderate, :stabilised],
            ),
            PropertySpec(
                :storm_surge_exposure,
                :DuneZone,
                Symbol;
                required = true,
                allowed_values = Any[:extreme, :high, :moderate, :low],
            ),
            PropertySpec(:region, :CoastalSite, String; required = true),
            PropertySpec(:latitude, :CoastalSite, Float64; required = true, min_value = 50.0, max_value = 60.0),
            PropertySpec(:longitude, :CoastalSite, Float64; required = true, min_value = -7.0, max_value = 2.0),
            PropertySpec(
                :erosion_pressure,
                :CoastalSite,
                Symbol;
                required = true,
                allowed_values = Any[:high, :moderate],
            ),
            PropertySpec(:region_name, :Jurisdiction, String; required = true),
            PropertySpec(
                :hemisphere,
                :Jurisdiction,
                Symbol;
                required = true,
                allowed_values = Any[:northern, :southern],
            ),
            PropertySpec(:ta5_containment_zone, :Jurisdiction, Bool; required = true),
            PropertySpec(:enhances_clonal_spread, :DeploymentProposal, Bool; required = true),
        ];
        base_iri = "https://ecorecipes.org/kg/ta1/marram_dune/",
        require_provenance = true,
    )

    ev_ledger = EvidenceLedger(
        :marram_dune_ta1;
        title = "Marram Grass Coastal Dune & TA5 Biosafety Knowledge Graph",
        system = "UK coastal foredunes (Ammophila arenaria), LEDA/TRY/PLANTATT functional traits, and IUCN GISD native vs invasive range governance",
        parameters = LiteratureParameter[
            LiteratureParameter(
                :ammophila_burial_capacity_cm,
                "Maximum annual vertical sand accretion tolerated by Ammophila arenaria rhizomes",
                100.0,
                75.0,
                120.0,
                "cm/yr",
                :empirical,
                ["10.1111/gcb.14904", "10.1111/j.1365-2745.2008.01430.x"],
                "TRY v5 and LEDA Traitbase European coastal plant traits",
                "Vertical rhizome elongation enables foredune vertical growth under storm accretion",
            ),
            LiteratureParameter(
                :ammophila_clonal_spread_m,
                "Lateral rhizomatous expansion rate of Ammophila arenaria in open coastal sands",
                2.5,
                1.5,
                4.0,
                "m/yr",
                :empirical,
                ["10.1111/j.1365-2745.2008.01430.x", "10.1111/geb.13346"],
                "LEDA Traitbase & sPlotOpen / IUCN GISD invasion records",
                "Explains both high UK coastal engineering value and high invasive hazard in Pacific NW, Australia, and New Zealand",
            ),
        ],
        knowledge_gaps = KnowledgeGap[
            KnowledgeGap(
                :gap_gene_flow_containment,
                :structural,
                "Long-distance seed/rhizome rafting and cross-border quarantine compliance for enhanced burial-adapted marram genotypes",
                "Controls whether adapted genotypes remain strictly confined to native Atlantic/North Sea coasts",
                "Enforced structurally via IUCN GISD invasive_in Datalog blocks and ta5_containment_guardrail in ProbLog",
                "Coastal biogeographic containment audit and sterile/non-exportable TA5 material transfer protocols",
                :high;
                gap_class = :structural,
            ),
        ],
        key_citations = [
            "10.1111/gcb.14904",
            "10.1111/j.1365-2745.2008.01430.x",
            "10.1111/geb.13346",
        ],
    )

    com_ledger = CommitmentLedger(
        "Marram Grass Coastal Dune & TA5 KG",
        ConceptualCommitment[
            ConceptualCommitment(
                :ta5_geographic_containment_rule;
                concept = :invasion_risk_governance,
                layer = :substantive,
                dimension = :assessment_purpose,
                chosen = "Automatically block any clonal-spread enhancement proposal targeting an IUCN GISD invasive jurisdiction",
                alternatives = String["Evaluate dune stabilisation solely on local storm-surge protection"],
                justification = "Ammophila arenaria is a keystone native dune engineer in the UK/North Sea but an aggressive invasive in Pacific NW, SE Australia, and New Zealand",
                citations = ["10.1111/gcb.14904", "10.1111/geb.13346"],
            ),
        ],
    )

    g = EcoKnowledgeGraph(
        :marram_dune_ta1;
        schema = schema,
        evidence_ledger = ev_ledger,
        commitment_ledger = com_ledger,
    )

    prov_dune_envo = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "ButtigiegEtAl2013",
        doi = "10.1186/2041-1480-4-43",
        source = "Environment Ontology (ENVO) coastal sand-dune zonation",
        note = "Standard ENVO coastal sand-dune successional zone classes",
    )
    prov_gisd_range = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "SabatiniEtAl2021",
        doi = "10.1111/geb.13346",
        source = "IUCN GISD & sPlotOpen global coastal distribution records",
        note = "Documented native European vs invasive Pacific NW, Australian, and New Zealand biogeographic range status",
    )
    prov_try_leda = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "KattgeEtAl2020",
        doi = "10.1111/gcb.14904",
        source = "TRY v5, LEDA Traitbase & PLANTATT (Kattge et al. 2020; Kleyer et al. 2008)",
        note = "Curated coastal dune plant burial tolerance, salinity, clonal spread, and SLA traits",
    )
    prov_dune_zone_meta = EntryProvenance(;
        grade = :meta_analysis,
        uncertainty_axis = :epistemic,
        citation_key = "KleyerEtAl2008",
        doi = "10.1111/j.1365-2745.2008.01430.x",
        source = "LEDA Traitbase & European coastal dune phytosociology",
        note = "Documented successional dune-zone stabilisation roles across coastal species",
    )
    prov_coastal_site = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "UKCoastalDuneGazetteer",
        doi = "",
        source = "UK coastal dune NNR locations",
        note = "Real UK coastal dune monitoring sites and geographic coordinates",
    )
    prov_dune_occurrence_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :epistemic,
        gap_class = :observational_proxy,
        citation_key = "IllustrativeDuneSurveys",
        doi = "",
        source = "Illustrative UK coastal dune species presence matrix",
        note = "Illustrative site-level species presence placeholder pending plot-level NVC coastal dune survey ingestion",
    )
    prov_ta5_proposal_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :epistemic,
        gap_class = :governance_value_frame,
        citation_key = "IllustrativeTA5Governance",
        doi = "",
        source = "Hypothetical TA5 deployment governance test proposals",
        note = "Illustrative synthetic deployment proposal used to test TA5 geographic containment guardrails; not an authorised release",
    )

    zones = [
        (:embryo_dune, "Embryo Dune", "ENVO:01000270", :high, :extreme),
        (:foredune, "Mobile Foredune", "ENVO:00000170", :high, :extreme),
        (:yellow_dune, "Yellow Mobile Dune", "ENVO:01000271", :moderate, :high),
        (:grey_dune, "Fixed Grey Dune", "ENVO:01000272", :stabilised, :moderate),
        (:dune_slack, "Humid Dune Slack", "ENVO:01000273", :stabilised, :low),
    ]
    for (zid, lbl, envo, mob, surg) in zones
        add_entity!(
            g,
            zid,
            :DuneZone;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :envo_id => envo,
                :sand_mobility => mob,
                :storm_surge_exposure => surg,
            ),
            provenance = prov_dune_envo,
        )
    end

    jurisdictions = [
        (:uk_atlantic, "UK & Ireland Atlantic Coast", :northern, false),
        (:north_sea_europe, "North Sea & Western Europe", :northern, false),
        (:us_pacific_nw, "US Pacific Northwest Coast", :northern, true),
        (:se_australia, "Southeastern Australia & Tasmania", :southern, true),
        (:new_zealand, "New Zealand Coastal Dunes", :southern, true),
    ]
    for (jid, rname, hemi, cont) in jurisdictions
        add_entity!(
            g,
            jid,
            :Jurisdiction;
            label = rname,
            properties = Dict{Symbol, Any}(
                :region_name => rname,
                :hemisphere => hemi,
                :ta5_containment_zone => cont,
            ),
            provenance = prov_gisd_range,
        )
    end

    plants = [
        (:ammophila_arenaria, "Marram Grass", "Ammophila arenaria", 100.0, 2, 2.5, 7.2, [:foredune, :yellow_dune], [:uk_atlantic, :north_sea_europe], [:us_pacific_nw, :se_australia, :new_zealand]),
        (:elytrigia_juncea, "Sand Couch", "Elytrigia juncea", 40.0, 4, 1.4, 11.5, [:embryo_dune, :foredune], [:uk_atlantic, :north_sea_europe], [:us_pacific_nw, :se_australia]),
        (:leymus_arenarius, "Lyme Grass", "Leymus arenarius", 60.0, 3, 1.8, 9.4, [:foredune, :yellow_dune], [:uk_atlantic, :north_sea_europe], Symbol[]),
        (:festuca_rubra, "Red Fescue", "Festuca rubra", 10.0, 2, 0.4, 16.8, [:grey_dune, :dune_slack], [:uk_atlantic, :north_sea_europe], Symbol[]),
        (:carex_arenaria, "Sand Sedge", "Carex arenaria", 20.0, 1, 1.1, 13.2, [:yellow_dune, :grey_dune], [:uk_atlantic, :north_sea_europe], Symbol[]),
        (:cakile_maritima, "Sea Rocket", "Cakile maritima", 15.0, 6, 0.1, 21.4, [:embryo_dune], [:uk_atlantic, :north_sea_europe], [:us_pacific_nw, :se_australia, :new_zealand]),
    ]
    for (pid, cname, lname, bur, sal, cln, sla, zlist, nats, invs) in plants
        add_entity!(
            g,
            pid,
            :DunePlant;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :latin_name => lname,
                :burial_tolerance_cm_yr => bur,
                :salinity_ellenberg => sal,
                :clonal_spread_m_yr => cln,
                :sla_mm2_mg => sla,
            ),
            provenance = prov_try_leda,
        )
        for z in zlist
            add_relation!(
                g,
                pid,
                :stabilises_zone,
                z;
                provenance = prov_dune_zone_meta,
                strict = true,
            )
        end
        for nj in nats
            add_relation!(g, pid, :native_in, nj; provenance = prov_gisd_range, strict = true)
        end
        for ij in invs
            add_relation!(
                g,
                pid,
                :invasive_in,
                ij;
                provenance = prov_gisd_range,
                strict = true,
            )
        end
    end

    coastal_sites = [
        (:sefton_coast, "Sefton Coast Dunes", "Merseyside", 53.57, -3.09, :high, [:ammophila_arenaria, :elytrigia_juncea, :festuca_rubra, :carex_arenaria, :cakile_maritima]),
        (:braunton_burrows, "Braunton Burrows NNR", "North Devon", 51.08, -4.21, :high, [:ammophila_arenaria, :elytrigia_juncea, :festuca_rubra, :carex_arenaria]),
        (:newborough_warren, "Newborough Warren NNR", "Anglesey, Wales", 53.14, -4.38, :high, [:ammophila_arenaria, :leymus_arenarius, :carex_arenaria, :festuca_rubra]),
        (:culbin_sands, "Culbin Sands & Forest", "Moray, Scotland", 57.64, -3.72, :moderate, [:ammophila_arenaria, :leymus_arenarius, :elytrigia_juncea, :cakile_maritima]),
    ]
    for (sid, lbl, reg, lat, lon, er, plist) in coastal_sites
        add_entity!(
            g,
            sid,
            :CoastalSite;
            label = lbl,
            properties = Dict{Symbol, Any}(
                :region => reg,
                :latitude => lat,
                :longitude => lon,
                :erosion_pressure => er,
            ),
            provenance = prov_coastal_site,
        )
        add_relation!(
            g,
            sid,
            :site_in_jurisdiction,
            :uk_atlantic;
            provenance = prov_coastal_site,
            strict = true,
        )
        for p in plist
            add_relation!(
                g,
                p,
                :occurs_at_coastal_site,
                sid;
                provenance = prov_dune_occurrence_gap,
                strict = true,
            )
        end
    end

    proposals = [
        (:uk_foredune_adaptation, "UK Atlantic Burial-Adapted Marram Trial", :ammophila_arenaria, :uk_atlantic, true),
        (:north_sea_burial_trial, "North Sea Foredune Restoration Trial", :ammophila_arenaria, :north_sea_europe, true),
        (:pacific_nw_clonal_release, "US Pacific NW Clonal Marram Proposal", :ammophila_arenaria, :us_pacific_nw, true),
        (:nz_dune_stabilisation, "New Zealand Dune Stabilisation Proposal", :ammophila_arenaria, :new_zealand, true),
    ]
    for (prid, lbl, sp, jur, enh) in proposals
        add_entity!(
            g,
            prid,
            :DeploymentProposal;
            label = lbl,
            properties = Dict{Symbol, Any}(:enhances_clonal_spread => enh),
            provenance = prov_ta5_proposal_gap,
        )
        add_relation!(
            g,
            prid,
            :proposes_species,
            sp;
            provenance = prov_ta5_proposal_gap,
            strict = true,
        )
        add_relation!(
            g,
            prid,
            :targets_jurisdiction,
            jur;
            provenance = prov_ta5_proposal_gap,
            strict = true,
        )
    end

    base_vs = validation_schema(schema)
    extra_shapes = NodeShape[
        NodeShape(
            :DunePlant;
            relations = RelationConstraint[
                RelationConstraint(:stabilises_zone; min_count = 1, target_kind = :DuneZone),
                RelationConstraint(:native_in; min_count = 1, target_kind = :Jurisdiction),
            ],
            description = "Every dune plant must map to stabilised zones and native jurisdiction(s)",
        ),
        NodeShape(
            :DeploymentProposal;
            relations = RelationConstraint[
                RelationConstraint(:proposes_species; min_count = 1, max_count = 1, target_kind = :DunePlant),
                RelationConstraint(:targets_jurisdiction; min_count = 1, max_count = 1, target_kind = :Jurisdiction),
            ],
            description = "Every TA5 deployment proposal must specify one species and one target jurisdiction",
        ),
    ]
    vschema = ValidationSchema(vcat(base_vs.shapes, extra_shapes); require_provenance = true)
    return g, vschema
end

"""
    marram_biosafety_rules() -> String

Return the stratified `Datalog.jl` ruleset for [`marram_dune_kg`](@ref) that enforces
TA5 geographic containment guardrails — automatically flagging invasive-range conflicts
(`invasive_range_conflict`, `proposal_ta5_blocked`) whenever clonal-spread enhancement
is proposed outside native regions, while clearing native-range deployments
(`proposal_ta5_cleared`) and identifying high-burial dune engineers
(`high_burial_specialist`).
"""
function marram_biosafety_rules()::String
    return """
    invasive_range_conflict(Sp, Jur) :-
        invasive_in(Sp, Jur),
        clonal_spread_m_yr(Sp, Rate),
        Rate >= 1.0.

    proposal_ta5_blocked(Prop, Sp, Jur) :-
        proposes_species(Prop, Sp),
        targets_jurisdiction(Prop, Jur),
        invasive_in(Sp, Jur),
        enhances_clonal_spread(Prop, true).

    proposal_ta5_cleared(Prop, Sp, Jur) :-
        proposes_species(Prop, Sp),
        targets_jurisdiction(Prop, Jur),
        native_in(Sp, Jur),
        not invasive_in(Sp, Jur).

    high_burial_specialist(Sp, Zone) :-
        stabilises_zone(Sp, Zone),
        burial_tolerance_cm_yr(Sp, Tol),
        Tol >= 50.0.
    """
end

"""
    marram_dune_problog() -> ProbLog.ProbLogProgram

Exact rational `ProbLog.ProbLogProgram` modelling `extreme_storm_surge` ×
`sea_level_rise` × `burial_adapted_marram` × `ta5_containment_guardrail` on
`foredune_integrity`, `coastal_flood_protection`, and `off_range_invasion_risk`.
"""
function marram_dune_problog()::ProbLog.ProbLogProgram
    return ProbLog.parse_problog(
        """
        2/5::extreme_storm_surge.
        1/2::sea_level_rise.
        1/5::burial_adapted_marram.
        4/5::ta5_containment_guardrail.

        % Foredune structural integrity under storm surge + sea-level rise vs adapted marram
        1/5::foredune_integrity :- extreme_storm_surge, sea_level_rise, \\+burial_adapted_marram.
        7/10::foredune_integrity :- extreme_storm_surge, sea_level_rise, burial_adapted_marram.
        1/2::foredune_integrity :- extreme_storm_surge, \\+sea_level_rise, \\+burial_adapted_marram.
        17/20::foredune_integrity :- extreme_storm_surge, \\+sea_level_rise, burial_adapted_marram.
        7/10::foredune_integrity :- \\+extreme_storm_surge, sea_level_rise, \\+burial_adapted_marram.
        9/10::foredune_integrity :- \\+extreme_storm_surge, sea_level_rise, burial_adapted_marram.
        9/10::foredune_integrity :- \\+extreme_storm_surge, \\+sea_level_rise, \\+burial_adapted_marram.
        19/20::foredune_integrity :- \\+extreme_storm_surge, \\+sea_level_rise, burial_adapted_marram.

        coastal_flood_protection :- foredune_integrity.
        1/5::coastal_flood_protection :- \\+foredune_integrity, \\+extreme_storm_surge.

        % Off-range invasion hazard is sharply controlled when TA5 containment guardrail is enforced
        3/10::off_range_invasion_risk :- burial_adapted_marram, \\+ta5_containment_guardrail.
        1/50::off_range_invasion_risk :- burial_adapted_marram, ta5_containment_guardrail.
        1/100::off_range_invasion_risk :- \\+burial_adapted_marram, \\+ta5_containment_guardrail.

        query(foredune_integrity).
        query(coastal_flood_protection).
        query(off_range_invasion_risk).
        """,
    )
end
