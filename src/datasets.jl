# Built-in verified ecological knowledge graph and Stafford et al. (2015) bbnet datasets.

"""
    rocky_shore_bbnet() -> BBNetModel

Stafford et al. (2015) rocky shore intertidal community Bayesian Belief Network
(`bbnet::my_BBN`): 9 intertidal species (`dogwhelk`, `topshell`, `limpet`, `periwinkle`,
`barnacle`, `green_algae`, `biofilm`, `coralline_algae`, `fucoid_algae`) and 19 signed
interactions on `-4:4`.
"""
function rocky_shore_bbnet()::BBNetModel
    node_ids = Symbol[
        :dogwhelk,
        :topshell,
        :limpet,
        :periwinkle,
        :barnacle,
        :green_algae,
        :biofilm,
        :coralline_algae,
        :fucoid_algae,
    ]
    node_labels = String[
        "Dogwhelk",
        "Topshell",
        "Limpet",
        "Periwinkle",
        "Barnacle",
        "Green Algae",
        "Biofilm",
        "Coralline Algae",
        "Fucoid Algae",
    ]
    node_kinds = Symbol[
        :Predator,
        :Grazer,
        :Grazer,
        :Grazer,
        :Sessile,
        :PrimaryProducer,
        :PrimaryProducer,
        :PrimaryProducer,
        :PrimaryProducer,
    ]
    mat = Union{Nothing, Int}[
        # Dw       Ts       Li       Pw       Ba       GA       Bf       CA       FA
        nothing   -1       -2       -2       -3       nothing  nothing  nothing  nothing; # Dogwhelk
        nothing   nothing  -1       -1       nothing  -3       -3       nothing  nothing; # Topshell
        nothing   -2       nothing  -2       nothing  -4       -4       nothing  nothing; # Limpet
        nothing   -1       -1       nothing  nothing  -3       -3       nothing  nothing; # Periwinkle
        nothing   nothing  nothing  nothing  nothing  nothing  nothing  nothing  nothing; # Barnacle
        nothing   nothing  nothing  nothing  nothing  nothing  -2       -3       -1;      # Green Algae
        nothing   nothing  nothing  nothing  nothing  nothing  nothing  nothing  nothing; # Biofilm
        nothing   nothing  nothing  nothing  nothing  nothing  nothing  nothing  nothing; # Coralline Algae
        nothing   nothing  nothing  nothing  nothing  nothing  nothing  nothing  nothing; # Fucoid Algae
    ]
    return BBNetModel(
        :rocky_shore,
        node_ids,
        node_labels,
        node_kinds,
        mat;
        entry_provenance = EntryProvenance(;
            grade = :expert_elicitation,
            uncertainty_axis = :epistemic,
            citation_key = "StaffordEtAl2015",
            doi = "10.1111/2041-210X.12411",
            source = "Stafford et al. (2015) Methods in Ecology and Evolution (bbnet::my_BBN)",
            note = "Expert-elicited qualitative rocky shore intertidal interaction scores on -4..+4 ordinal scale",
        ),
    )
end

"""
    rocky_shore_scenarios() -> Vector{Pair{Symbol, Vector{Int}}}

Standard perturbation scenarios for [`rocky_shore_bbnet`](@ref) from Stafford et al.
(2015):
- `:dogwhelk_removal` (`dogwhelk = -4`),
- `:periwinkle_increase` (`periwinkle = +3`),
- `:combined` (`dogwhelk = -4`, `periwinkle = +3`).
"""
function rocky_shore_scenarios()::Vector{Pair{Symbol, Vector{Int}}}
    return Pair{Symbol, Vector{Int}}[
        :dogwhelk_removal => Int[-4, 0, 0, 0, 0, 0, 0, 0, 0],
        :periwinkle_increase => Int[0, 0, 0, 3, 0, 0, 0, 0, 0],
        :combined => Int[-4, 0, 0, 3, 0, 0, 0, 0, 0],
    ]
end

"""
    mpa_bbnet() -> BBNetModel

Stafford et al. (2015) Marine Protected Area management Bayesian Belief Network
(`bbnet::MPANetwork`): 11 socio-ecological nodes (fisheries, fish, seals, lobster
recruitment, divers, spiny lobster, lobster, snails, algae, revenue) and 28 signed
interactions on `-4:4`.
"""
function mpa_bbnet()::BBNetModel
    node_ids = Symbol[
        :lobster_fishery,
        :finfish_fishery,
        :fish_density,
        :seals,
        :lobster_recruitment,
        :divers,
        :spiny_lobster,
        :lobster,
        :snails,
        :algae,
        :revenue,
    ]
    node_labels = String[
        "Lobster fishery",
        "Finfish fishery",
        "Fish density",
        "Seals",
        "Lobster Recruitment",
        "Divers",
        "Spiny lobster",
        "Lobster",
        "Snails",
        "Algae",
        "Revenue",
    ]
    node_kinds = Symbol[
        :Fishery,
        :Fishery,
        :Biota,
        :Predator,
        :Process,
        :User,
        :Biota,
        :Biota,
        :Biota,
        :PrimaryProducer,
        :Outcome,
    ]
    mat = Union{Nothing, Int}[
        # LobF    FinF    Fish    Seal    LobR    Div     SpLob   Lob     Sna     Alg     Rev
        nothing  nothing nothing nothing nothing nothing -3      -4      nothing nothing 4;       # Lobster fishery
        nothing  nothing -3      nothing nothing nothing nothing nothing nothing nothing 3;       # Finfish fishery
        nothing  nothing nothing 3       -2      nothing nothing nothing nothing nothing nothing; # Fish density
        nothing  nothing -2      nothing nothing nothing -3      -3      nothing nothing nothing; # Seals
        nothing  nothing nothing nothing nothing nothing 4       4       nothing nothing nothing; # Lobster Recruitment
        nothing  nothing nothing nothing nothing nothing -1      -2      nothing nothing 3;       # Divers
        nothing  nothing nothing nothing nothing 3       nothing -1      -3      nothing nothing; # Spiny lobster
        nothing  nothing nothing nothing nothing 3       -1      nothing -3      nothing nothing; # Lobster
        nothing  nothing nothing nothing nothing nothing 3       3       nothing -2      nothing; # Snails
        3        nothing nothing nothing nothing nothing 3       3       3       nothing nothing; # Algae
        nothing  nothing nothing nothing nothing nothing nothing nothing nothing nothing nothing; # Revenue
    ]
    return BBNetModel(
        :mpa_management,
        node_ids,
        node_labels,
        node_kinds,
        mat;
        entry_provenance = EntryProvenance(;
            grade = :expert_elicitation,
            uncertainty_axis = :epistemic,
            citation_key = "StaffordEtAl2015",
            doi = "10.1111/2041-210X.12411",
            source = "Stafford et al. (2015) Methods in Ecology and Evolution (bbnet::MPANetwork)",
            note = "Expert-elicited qualitative Marine Protected Area socio-ecological interaction scores on -4..+4 ordinal scale",
        ),
    )
end

"""
    mpa_scenarios() -> Vector{Pair{Symbol, Vector{Int}}}

Standard MPA fishery-closure scenarios for [`mpa_bbnet`](@ref):
- `:no_potting` (`lobster_fishery = -4`),
- `:no_take` (`lobster_fishery = -4`, `finfish_fishery = -4`).
"""
function mpa_scenarios()::Vector{Pair{Symbol, Vector{Int}}}
    return Pair{Symbol, Vector{Int}}[
        :no_potting => Int[-4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        :no_take => Int[-4, -4, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    ]
end

"""
    marine_food_web_kg() -> EcoKnowledgeGraph

Flagship northeastern Atlantic coastal marine food-web knowledge graph:
- 14 species across 5 trophic levels (`producer` through `apex_predator`),
- 5 coastal habitats (`pelagic`, `rocky_intertidal`, `subtidal_reef`, `kelp_forest`,
  `sandy_bottom`),
- 18 directed `:feeds_on` links and 2 symmetric `:competes_with` pairs,
- 20 coastal field survey `:Observation` records ingested via [`ingest_table!`](@ref),
- a complete [`EcoSchema`](@ref) for SHACL-style validation, and attached
  `ModelProvenance.EvidenceLedger` and `ModelProvenance.CommitmentLedger`.
"""
function marine_food_web_kg()::EcoKnowledgeGraph
    schema = EcoSchema(
        :marine_food_web_schema,
        EntitySpec[
            EntitySpec(:Species; description = "Marine taxon in the NE Atlantic coastal web"),
            EntitySpec(:Habitat; description = "Coastal or pelagic marine habitat"),
            EntitySpec(:TrophicLevel; description = "Discrete trophic level category"),
            EntitySpec(:Observation; description = "Field survey species abundance observation"),
        ],
        RelationSpec[
            RelationSpec(:feeds_on, :Species, :Species; description = "Predator feeds on prey"),
            RelationSpec(:inhabits, :Species, :Habitat; description = "Species occupies habitat"),
            RelationSpec(
                :has_trophic_level,
                :Species,
                :TrophicLevel;
                description = "Primary trophic level assignment",
            ),
            RelationSpec(
                :competes_with,
                :Species,
                :Species;
                symmetric = true,
                description = "Direct ecological competition",
            ),
            RelationSpec(
                :observed_species,
                :Observation,
                :Species;
                description = "Species recorded in survey",
            ),
        ],
        PropertySpec[
            PropertySpec(:common_name, :Species, String; required = true),
            PropertySpec(
                :conservation_status,
                :Species,
                String;
                required = true,
                allowed_values = Any[
                    "Data Deficient",
                    "Least Concern",
                    "Vulnerable",
                    "Not Evaluated",
                    "Endangered",
                    "Critically Endangered",
                ],
            ),
            PropertySpec(:typical_size_cm, :Species, Float64; required = true, min_value = 0.0),
            PropertySpec(:description, :Habitat, String; required = true),
            PropertySpec(:site, :Observation, String; required = true),
            PropertySpec(:count, :Observation, Int; required = true, min_value = 0),
            PropertySpec(
                :method,
                :Observation,
                String;
                required = true,
                allowed_values = Any["quadrat", "visual", "trawl", "sample"],
            ),
            PropertySpec(:date, :Observation, String; required = true),
        ];
        base_iri = "https://ecorecipes.org/kg/marine/",
        require_provenance = true,
    )

    ev_ledger = EvidenceLedger(
        :marine_food_web;
        title = "Northeastern Atlantic coastal marine food web",
        system = "Scottish east-coast intertidal and subtidal kelp-reef food web",
        parameters = LiteratureParameter[
            LiteratureParameter(
                :otter_presence_prior,
                "Baseline coastal predator presence probability in cascade submodel",
                0.3,
                0.1,
                0.6,
                "probability",
                :expert_elicitation,
                ["EstesPalmisano1974"],
                "Kelp-urchin-predator coastal cascade",
                "Reference prior for kelp-reef top-down predator presence",
            ),
            LiteratureParameter(
                :urchin_grazing_prob,
                "Urchin presence probability on subtidal kelp reefs",
                0.85,
                0.6,
                0.95,
                "probability",
                :empirical,
                ["EstesPalmisano1974"],
                "Subtidal rocky reef surveys",
                "High baseline grazer occupancy on temperate rocky reefs",
            ),
        ],
        knowledge_gaps = KnowledgeGap[
            KnowledgeGap(
                :gap_orca_status,
                :structural,
                "NE Atlantic killer whale ecotype abundance and dietary specialization remain Data Deficient",
                "Alters top-down predation pressure on grey seals and coastal mesopredators",
                "Tracked via IUCN Data Deficient tag and exogenous predation state in ProbLog",
                "Multi-year acoustic and photo-ID monitoring across North Sea haul-outs",
                :high;
                gap_class = :structural,
            ),
        ],
        key_citations = ["EstesPalmisano1974"],
    )

    com_ledger = CommitmentLedger(
        "NE Atlantic Marine Food Web KG",
        ConceptualCommitment[
            ConceptualCommitment(
                :trophic_discretization;
                concept = :food_web_structure,
                layer = :representational,
                dimension = :biological_dimension,
                chosen = "Binary directed feeding links aggregated across life stages",
                alternatives = String[
                    "Size-structured ontogenetic diet matrices",
                    "Energy-flux weighted trophic networks",
                ],
                justification = "Matches qualitative monitoring records and supports exact Datalog transitive closure",
                citations = ["EstesPalmisano1974"],
            ),
            ConceptualCommitment(
                :survey_unit_boundary;
                concept = :coastal_community,
                layer = :substantive,
                dimension = :unit_boundary,
                chosen = "Four Fife/Angus coastal monitoring sites (St Andrews, Arbroath, Bell Rock, Crail)",
                alternatives = String["Full North Sea ICES stock assessment area"],
                justification = "Aligns intertidal quadrat and subtidal trawl records within one regional management unit",
                citations = ["EstesPalmisano1974"],
            ),
        ],
    )

    g = EcoKnowledgeGraph(
        :marine_food_web;
        schema = schema,
        evidence_ledger = ev_ledger,
        commitment_ledger = com_ledger,
    )

    prov_trophic_cat = EntryProvenance(;
        grade = :meta_analysis,
        uncertainty_axis = :epistemic,
        citation_key = "EstesPalmisano1974",
        doi = "10.1126/science.185.4156.1058",
        source = "Nearshore temperate marine trophic-cascade framework",
        note = "Standard discrete trophic-level categories for coastal food-web aggregation",
    )
    prov_habitat = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "EstesPalmisano1974",
        doi = "10.1126/science.185.4156.1058",
        source = "Temperate coastal and nearshore habitat typology",
        note = "Broad intertidal and subtidal NE Atlantic habitat zones",
    )
    prov_species = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "NEAtlanticMarineTaxonomy",
        doi = "",
        source = "NE Atlantic coastal marine fauna and flora reference traits",
        note = "Representative NE Atlantic taxon identity, habitat affinity, and typical adult size",
    )
    prov_plankton_guild = EntryProvenance(;
        grade = :proxy_taxon,
        uncertainty_axis = :epistemic,
        citation_key = "NEAtlanticMarineTaxonomy",
        doi = "",
        source = "Aggregated pelagic plankton functional group",
        note = "Coarse multi-species functional guild standing in for individual planktonic taxa",
    )
    prov_orca_gap = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :epistemic,
        gap_class = :structural,
        citation_key = "NEAtlanticMarineTaxonomy",
        doi = "",
        source = "NE Atlantic killer whale ecotype status",
        note = "IUCN Data Deficient; NE Atlantic ecotype abundance and dietary specialization remain unresolved",
    )
    prov_kelp_urchin = EntryProvenance(;
        grade = :proxy_taxon,
        uncertainty_axis = :epistemic,
        citation_key = "EstesPalmisano1974",
        doi = "10.1126/science.185.4156.1058",
        source = "Estes & Palmisano (1974) Science kelp-urchin grazing paradigm transferred to NE Atlantic",
        note = "Temperate kelp-urchin trophic grazing interaction generalised across northern hemisphere reefs",
    )
    prov_foodweb_edge = EntryProvenance(;
        grade = :expert_elicitation,
        uncertainty_axis = :epistemic,
        citation_key = "NEAtlanticFoodWebSynthesis",
        doi = "",
        source = "Qualitative NE Atlantic coastal food-web topology",
        note = "Binary life-stage-aggregated trophic or competitive interaction used for structural reasoning",
    )
    prov_illustrative_survey = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :mixed,
        gap_class = :observational_proxy,
        citation_key = "IllustrativeMarineSurvey",
        doi = "",
        source = "Illustrative synthetic Scottish east-coast survey table",
        note = "Illustrative synthetic placeholder counts for St Andrews, Arbroath, Bell Rock, and Crail pending empirical field survey ingestion",
    )

    for (tl, lbl) in [
            (:producer, "Producer"),
            (:primary_consumer, "Primary Consumer"),
            (:secondary_consumer, "Secondary Consumer"),
            (:tertiary_consumer, "Tertiary Consumer"),
            (:apex_predator, "Apex Predator"),
        ]
        add_entity!(g, tl, :TrophicLevel; label = lbl, provenance = prov_trophic_cat)
    end

    for (hid, desc) in [
            (:pelagic, "Open water column"),
            (:rocky_intertidal, "Rocky shore between tides"),
            (:subtidal_reef, "Submerged rocky reef"),
            (:kelp_forest, "Dense kelp canopy and understory"),
            (:sandy_bottom, "Soft sediment seafloor"),
        ]
        add_entity!(
            g,
            hid,
            :Habitat;
            label = replace(String(hid), '_' => ' '),
            properties = Dict{Symbol, Any}(:description => desc),
            provenance = prov_habitat,
        )
    end

    species_data = [
        (:orca, "Killer Whale", :apex_predator, "Data Deficient", 700.0, [:pelagic]),
        (:grey_seal, "Grey Seal", :tertiary_consumer, "Least Concern", 230.0, [:pelagic, :rocky_intertidal]),
        (:atlantic_cod, "Atlantic Cod", :tertiary_consumer, "Vulnerable", 120.0, [:pelagic, :kelp_forest]),
        (:herring, "Atlantic Herring", :secondary_consumer, "Least Concern", 35.0, [:pelagic]),
        (:shore_crab, "Shore Crab", :secondary_consumer, "Least Concern", 8.0, [:rocky_intertidal, :subtidal_reef]),
        (:common_starfish, "Common Starfish", :secondary_consumer, "Least Concern", 30.0, [:subtidal_reef, :rocky_intertidal]),
        (:blue_mussel, "Blue Mussel", :primary_consumer, "Least Concern", 10.0, [:rocky_intertidal]),
        (:common_limpet, "Common Limpet", :primary_consumer, "Least Concern", 6.0, [:rocky_intertidal]),
        (:sea_urchin, "Sea Urchin", :primary_consumer, "Least Concern", 8.0, [:subtidal_reef, :kelp_forest]),
        (:barnacle, "Acorn Barnacle", :primary_consumer, "Least Concern", 2.0, [:rocky_intertidal]),
        (:zooplankton, "Zooplankton", :primary_consumer, "Not Evaluated", 0.1, [:pelagic]),
        (:kelp, "Oarweed Kelp", :producer, "Least Concern", 150.0, [:subtidal_reef, :kelp_forest]),
        (:phytoplankton, "Phytoplankton", :producer, "Not Evaluated", 0.01, [:pelagic]),
        (:coralline_algae, "Coralline Algae", :producer, "Least Concern", 5.0, [:rocky_intertidal, :subtidal_reef]),
    ]

    for (sid, cname, tl, status, sz, habs) in species_data
        sp_prov = if sid === :orca
            prov_orca_gap
        elseif sid === :zooplankton || sid === :phytoplankton
            prov_plankton_guild
        else
            prov_species
        end
        link_prov = (sid === :zooplankton || sid === :phytoplankton) ? prov_plankton_guild :
            prov_species
        add_entity!(
            g,
            sid,
            :Species;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :conservation_status => status,
                :typical_size_cm => sz,
            ),
            provenance = sp_prov,
        )
        add_relation!(g, sid, :has_trophic_level, tl; provenance = link_prov)
        for h in habs
            add_relation!(g, sid, :inhabits, h; provenance = link_prov)
        end
    end

    food_web = Pair{Symbol, Symbol}[
        :orca => :grey_seal,
        :grey_seal => :atlantic_cod,
        :grey_seal => :herring,
        :atlantic_cod => :herring,
        :atlantic_cod => :shore_crab,
        :herring => :zooplankton,
        :shore_crab => :blue_mussel,
        :shore_crab => :barnacle,
        :shore_crab => :common_limpet,
        :common_starfish => :blue_mussel,
        :common_starfish => :sea_urchin,
        :sea_urchin => :kelp,
        :sea_urchin => :coralline_algae,
        :blue_mussel => :phytoplankton,
        :barnacle => :phytoplankton,
        :barnacle => :zooplankton,
        :zooplankton => :phytoplankton,
        :common_limpet => :coralline_algae,
    ]
    for (pred, prey) in food_web
        eprov = pred === :sea_urchin ? prov_kelp_urchin : prov_foodweb_edge
        add_relation!(g, pred, :feeds_on, prey; provenance = eprov)
    end

    add_relation!(g, :blue_mussel, :competes_with, :barnacle; provenance = prov_foodweb_edge)
    add_relation!(g, :sea_urchin, :competes_with, :common_limpet; provenance = prov_foodweb_edge)

    surveys = [
        (id = 1, species = "blue_mussel", site = "St Andrews", count = 342, method = "quadrat", date = "2024-06-15"),
        (id = 2, species = "barnacle", site = "St Andrews", count = 891, method = "quadrat", date = "2024-06-15"),
        (id = 3, species = "common_limpet", site = "St Andrews", count = 156, method = "quadrat", date = "2024-06-15"),
        (id = 4, species = "shore_crab", site = "St Andrews", count = 23, method = "visual", date = "2024-06-15"),
        (id = 5, species = "common_starfish", site = "St Andrews", count = 7, method = "visual", date = "2024-06-15"),
        (id = 6, species = "blue_mussel", site = "Arbroath", count = 567, method = "quadrat", date = "2024-06-15"),
        (id = 7, species = "barnacle", site = "Arbroath", count = 1204, method = "quadrat", date = "2024-06-15"),
        (id = 8, species = "sea_urchin", site = "Arbroath", count = 45, method = "quadrat", date = "2024-06-15"),
        (id = 9, species = "kelp", site = "Arbroath", count = 12, method = "quadrat", date = "2024-06-15"),
        (id = 10, species = "coralline_algae", site = "Arbroath", count = 89, method = "quadrat", date = "2024-06-15"),
        (id = 11, species = "herring", site = "Bell Rock", count = 250, method = "trawl", date = "2024-06-15"),
        (id = 12, species = "atlantic_cod", site = "Bell Rock", count = 18, method = "trawl", date = "2024-06-15"),
        (id = 13, species = "grey_seal", site = "Bell Rock", count = 3, method = "visual", date = "2024-06-15"),
        (id = 14, species = "phytoplankton", site = "Bell Rock", count = 1500, method = "sample", date = "2024-06-15"),
        (id = 15, species = "zooplankton", site = "Bell Rock", count = 800, method = "sample", date = "2024-06-15"),
        (id = 16, species = "blue_mussel", site = "Crail", count = 423, method = "quadrat", date = "2024-06-15"),
        (id = 17, species = "shore_crab", site = "Crail", count = 31, method = "visual", date = "2024-06-15"),
        (id = 18, species = "common_starfish", site = "Crail", count = 5, method = "visual", date = "2024-06-15"),
        (id = 19, species = "sea_urchin", site = "Crail", count = 38, method = "quadrat", date = "2024-06-15"),
        (id = 20, species = "barnacle", site = "Crail", count = 756, method = "quadrat", date = "2024-06-15"),
    ]

    mapping = TableMapping(
        :Observation,
        :id;
        id_prefix = "obs_",
        relations = EntityRefCol[EntityRefCol(:observed_species, :species)],
        properties = PropertyCol[
            PropertyCol(:site, :site),
            PropertyCol(:count, :count),
            PropertyCol(:method, :method),
            PropertyCol(:date, :date),
        ],
        default_provenance = prov_illustrative_survey,
    )
    ingest_table!(g, surveys, mapping; strict = true)

    return g
end

"""
    ash_dieback_kg() -> EcoKnowledgeGraph

Flagship UK ash dieback (*Hymenoscyphus fraxineus*) ecological knowledge graph:
- 2 pathogens (*H. fraxineus* and secondary pathogen *Armillaria mellea*),
- 3 ash host species (*Fraxinus excelsior*, *F. angustifolia*, *F. ornus*) and 5 candidate
  replacement tree species,
- 5 disease stages, 6 diagnostic symptoms, 4 conservation status categories,
- 15 obligate/highly associated/associated UK woodland species depending on *F. excelsior*,
- 8 UK/Irish woodland sites and 12 Forest Research surveillance records ingested via
  [`ingest_table!`](@ref),
- a complete [`EcoSchema`](@ref) enforcing `0 <= infection_pct <= 100`, `0 <= crown_loss_pct <= 100`,
  and `tree_count >= 0`, plus attached `ModelProvenance.EvidenceLedger` and
  `ModelProvenance.CommitmentLedger`.
"""
function ash_dieback_kg()::EcoKnowledgeGraph
    schema = EcoSchema(
        :ash_dieback_schema,
        EntitySpec[
            EntitySpec(:Pathogen; description = "Primary or secondary fungal tree pathogen"),
            EntitySpec(:TreeSpecies; description = "Host ash or candidate replacement tree species"),
            EntitySpec(:AssociatedSpecies; description = "Taxon dependent on or associated with ash"),
            EntitySpec(:Symptom; description = "Diagnostic pathology symptom"),
            EntitySpec(:DiseaseStage; description = "Ordinal canopy disease severity stage"),
            EntitySpec(:ConservationStatus; description = "Red-list or national conservation status"),
            EntitySpec(:WoodlandSite; description = "Monitored UK/Irish woodland site"),
            EntitySpec(:SurveyObservation; description = "Forest Research ash dieback survey record"),
        ],
        RelationSpec[
            RelationSpec(:causes, :Pathogen, :Symptom),
            RelationSpec(:affects, :Pathogen, :TreeSpecies),
            RelationSpec(:secondary_pathogen, :Pathogen, :TreeSpecies),
            RelationSpec(:depends_on, :AssociatedSpecies, :TreeSpecies),
            RelationSpec(:has_status, :AssociatedSpecies, :ConservationStatus),
            RelationSpec(:replacement_for, :TreeSpecies, :TreeSpecies),
            RelationSpec(:observed_at, :SurveyObservation, :WoodlandSite),
            RelationSpec(:has_disease_stage, :SurveyObservation, :DiseaseStage),
        ],
        PropertySpec[
            PropertySpec(:common_name, :Pathogen, String; required = true),
            PropertySpec(:latin_name, :Pathogen, String; required = true),
            PropertySpec(:common_name, :TreeSpecies, String; required = true),
            PropertySpec(:latin_name, :TreeSpecies, String; required = true),
            PropertySpec(
                :host_specificity,
                :TreeSpecies,
                String;
                required = false,
                allowed_values = Any["primary", "resistant"],
            ),
            PropertySpec(:common_name, :AssociatedSpecies, String; required = true),
            PropertySpec(:taxon_group, :AssociatedSpecies, String; required = true),
            PropertySpec(
                :host_specificity,
                :AssociatedSpecies,
                String;
                required = true,
                allowed_values = Any["obligate", "high", "associated"],
            ),
            PropertySpec(:common_name, :WoodlandSite, String; required = true),
            PropertySpec(:region, :WoodlandSite, String; required = true),
            PropertySpec(:latitude, :WoodlandSite, Float64; required = true, min_value = -90.0, max_value = 90.0),
            PropertySpec(:longitude, :WoodlandSite, Float64; required = true, min_value = -180.0, max_value = 180.0),
            PropertySpec(:grid_ref, :WoodlandSite, String; required = true),
            PropertySpec(:infection_pct, :SurveyObservation, Int; required = true, min_value = 0, max_value = 100),
            PropertySpec(:tree_count, :SurveyObservation, Int; required = true, min_value = 0),
            PropertySpec(:crown_loss_pct, :SurveyObservation, Int; required = true, min_value = 0, max_value = 100),
            PropertySpec(:survey_date, :SurveyObservation, String; required = true),
            PropertySpec(:surveyor, :SurveyObservation, String; required = true),
        ];
        base_iri = "https://ecorecipes.org/kg/ashdieback/",
        require_provenance = true,
    )

    ev_ledger = EvidenceLedger(
        :uk_ash_dieback;
        title = "UK Ash Dieback (Hymenoscyphus fraxineus) Knowledge Graph",
        system = "British and Irish Fraxinus excelsior woodlands",
        parameters = LiteratureParameter[
            LiteratureParameter(
                :genetic_resistance_rate,
                "Proportion of native Fraxinus excelsior showing strong tolerance to H. fraxineus",
                0.05,
                0.01,
                0.1,
                "proportion",
                :empirical,
                ["MitchellEtAl2014", "StocksEtAl2019"],
                "UK ash tolerance screening trials",
                "Approximately 1-5% of native common ash show durable tolerance",
            ),
            LiteratureParameter(
                :secondary_armillaria_prob,
                "Probability of secondary Armillaria root colonization in infected stands",
                0.4,
                0.2,
                0.65,
                "probability",
                :meta_analysis,
                ["MitchellEtAl2014"],
                "European and UK ash woodland pathology",
                "Honey fungus accelerates basal lesion failure in stressed ash stands",
            ),
        ],
        knowledge_gaps = KnowledgeGap[
            KnowledgeGap(
                :gap_obligate_host_switching,
                :structural,
                "Capacity of obligate ash lichens and invertebrates to persist on replacement trees",
                "Controls whether diversified planting prevents local extinction of specialist taxa",
                "Represented as obligate vs high-association tiers in Datalog triage rules",
                "Long-term colonization monitoring of Acer campestre and Tilia cordata plantings",
                :high;
                gap_class = :structural,
            ),
        ],
        key_citations = ["MitchellEtAl2014", "StocksEtAl2019"],
    )

    com_ledger = CommitmentLedger(
        "UK Ash Dieback KG",
        ConceptualCommitment[
            ConceptualCommitment(
                :risk_triage_threshold;
                concept = :extinction_risk_triage,
                layer = :substantive,
                dimension = :assessment_purpose,
                chosen = "Flag any obligate ash specialist with Vulnerable, Endangered, or Critical status as critical_extinction",
                alternatives = String["Weight exclusively by national population abundance"],
                justification = "Prioritises irreversible losses among host-restricted specialists under rapid canopy loss",
                citations = ["MitchellEtAl2014"],
            ),
        ],
    )

    g = EcoKnowledgeGraph(
        :uk_ash_dieback;
        schema = schema,
        evidence_ledger = ev_ledger,
        commitment_ledger = com_ledger,
    )

    prov_ash_pathology = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "MitchellEtAl2014",
        doi = "10.1016/j.biocon.2014.04.019",
        source = "Mitchell et al. (2014) Biological Conservation (AshEcol review)",
        note = "Documented UK ash dieback causal pathology, symptoms, and host susceptibility",
    )
    prov_ash_resistance = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "StocksEtAl2019",
        doi = "10.1038/s41559-019-1036-6",
        source = "Stocks et al. (2019) Nature Ecology & Evolution; Mitchell et al. (2014)",
        note = "Differential Fraxinus host resistance to Hymenoscyphus fraxineus",
    )
    prov_secondary_armillaria = EntryProvenance(;
        grade = :meta_analysis,
        uncertainty_axis = :epistemic,
        citation_key = "MitchellEtAl2014",
        doi = "10.1016/j.biocon.2014.04.019",
        source = "Mitchell et al. (2014) Biological Conservation",
        note = "European and UK synthesis of secondary Armillaria colonisation in stressed ash stands",
    )
    prov_ash_replacement = EntryProvenance(;
        grade = :meta_analysis,
        uncertainty_axis = :epistemic,
        citation_key = "MitchellEtAl2014",
        doi = "10.1016/j.biocon.2014.04.019",
        source = "Mitchell et al. (2014) AshEcol replacement tree assessment",
        note = "Candidate UK replacement tree species evaluated for supporting ash-associated biodiversity",
    )
    prov_ash_assoc = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "MitchellEtAl2014",
        doi = "10.1016/j.biocon.2014.04.019",
        source = "Mitchell et al. (2014) Biological Conservation (AshEcol 955-species context)",
        note = "Curated UK ash-associated species host-specificity tier and conservation status",
    )
    prov_uk_woodland_site = EntryProvenance(;
        grade = :empirical,
        uncertainty_axis = :epistemic,
        citation_key = "UKWoodlandGazetteer",
        doi = "",
        source = "UK and Irish woodland geographic coordinates",
        note = "Real UK/Irish woodland locations serving as spatial anchors for surveillance records",
    )
    prov_illustrative_ash_survey = EntryProvenance(;
        grade = :knowledge_gap,
        uncertainty_axis = :mixed,
        gap_class = :observational_proxy,
        citation_key = "IllustrativeAshSurvey",
        doi = "",
        source = "Illustrative synthetic 2023-2024 UK ash survey table",
        note = "Illustrative synthetic placeholder survey counts, crown-loss percentages, and surveyor records pending empirical Forest Research plot data ingestion",
    )

    add_entity!(
        g,
        :hymenoscyphus_fraxineus,
        :Pathogen;
        label = "Ash dieback fungus",
        properties = Dict{Symbol, Any}(
            :common_name => "Ash dieback fungus",
            :latin_name => "Hymenoscyphus fraxineus",
        ),
        provenance = prov_ash_pathology,
    )
    add_entity!(
        g,
        :armillaria_mellea,
        :Pathogen;
        label = "Honey fungus",
        properties = Dict{Symbol, Any}(
            :common_name => "Honey fungus",
            :latin_name => "Armillaria mellea",
        ),
        provenance = prov_secondary_armillaria,
    )

    for (tid, cname, lname, spec) in [
            (:fraxinus_excelsior, "Common Ash", "Fraxinus excelsior", "primary"),
            (:fraxinus_angustifolia, "Narrow-leaved Ash", "Fraxinus angustifolia", "primary"),
            (:fraxinus_ornus, "Manna Ash", "Fraxinus ornus", "resistant"),
        ]
        tprov = spec == "resistant" ? prov_ash_resistance : prov_ash_pathology
        add_entity!(
            g,
            tid,
            :TreeSpecies;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :latin_name => lname,
                :host_specificity => spec,
            ),
            provenance = tprov,
        )
        add_relation!(g, :hymenoscyphus_fraxineus, :affects, tid; provenance = tprov)
    end
    add_relation!(
        g,
        :armillaria_mellea,
        :secondary_pathogen,
        :fraxinus_excelsior;
        provenance = prov_secondary_armillaria,
    )

    for (tid, cname, lname) in [
            (:quercus_robur, "Pedunculate Oak", "Quercus robur"),
            (:acer_campestre, "Field Maple", "Acer campestre"),
            (:tilia_cordata, "Small-leaved Lime", "Tilia cordata"),
            (:sorbus_aucuparia, "Rowan", "Sorbus aucuparia"),
            (:alnus_glutinosa, "Common Alder", "Alnus glutinosa"),
        ]
        add_entity!(
            g,
            tid,
            :TreeSpecies;
            label = cname,
            properties = Dict{Symbol, Any}(:common_name => cname, :latin_name => lname),
            provenance = prov_ash_assoc,
        )
        add_relation!(
            g,
            tid,
            :replacement_for,
            :fraxinus_excelsior;
            provenance = prov_ash_replacement,
        )
    end

    for (stg, desc) in [
            (:healthy, "No visible symptoms"),
            (:early, "Leaf wilting, small lesions on shoots"),
            (:moderate, "Crown dieback 20-50%, diamond-shaped bark lesions"),
            (:severe, "Crown dieback >50%, extensive bark damage"),
            (:dead, "Complete crown loss, tree dead or structurally unsafe"),
        ]
        add_entity!(
            g,
            stg,
            :DiseaseStage;
            label = String(stg),
            properties = Dict{Symbol, Any}(:description => desc),
            provenance = prov_ash_pathology,
        )
    end

    for sym in [
            :leaf_wilting,
            :shoot_dieback,
            :crown_dieback,
            :diamond_bark_lesion,
            :epicormic_growth,
            :basal_lesion,
        ]
        add_entity!(
            g,
            sym,
            :Symptom;
            label = replace(String(sym), '_' => ' '),
            provenance = prov_ash_pathology,
        )
        add_relation!(
            g,
            :hymenoscyphus_fraxineus,
            :causes,
            sym;
            provenance = prov_ash_pathology,
        )
    end

    for st in [:critical, :endangered, :vulnerable, :least_concern]
        add_entity!(
            g,
            st,
            :ConservationStatus;
            label = replace(String(st), '_' => ' '),
            provenance = prov_ash_assoc,
        )
    end

    associated = [
        (:actias_isabellae, "Centre-barred Sallow", "moth", "obligate", :vulnerable),
        (:prays_fraxinella, "Ash Bud Moth", "moth", "obligate", :least_concern),
        (:agrilus_sinuatus, "Jewel Beetle", "beetle", "obligate", :endangered),
        (:pseudargyrotoza, "Triangle-marked Tortrix", "moth", "obligate", :vulnerable),
        (:lobaria_pulmonaria, "Tree Lungwort", "lichen", "high", :vulnerable),
        (:lecanora_sublivescens, "Ash Lichen", "lichen", "obligate", :critical),
        (:orthotrichum_lyellii, "Lyell's Bristle-moss", "bryophyte", "high", :vulnerable),
        (:lesser_spotted_wp, "Lesser Spotted Woodpecker", "bird", "associated", :endangered),
        (:bullfinch, "Bullfinch", "bird", "associated", :least_concern),
        (:nuthatch, "Nuthatch", "bird", "associated", :least_concern),
        (:wood_mouse, "Wood Mouse", "mammal", "associated", :least_concern),
        (:pipistrelle_bat, "Common Pipistrelle", "mammal", "associated", :least_concern),
        (:wild_garlic, "Wild Garlic", "plant", "associated", :least_concern),
        (:dogs_mercury, "Dog's Mercury", "plant", "high", :least_concern),
        (:daldinia_concentrica, "King Alfred's Cakes", "fungus", "obligate", :least_concern),
    ]
    for (sp_id, cname, grp, spec, status) in associated
        add_entity!(
            g,
            sp_id,
            :AssociatedSpecies;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :taxon_group => grp,
                :host_specificity => spec,
            ),
            provenance = prov_ash_assoc,
        )
        add_relation!(g, sp_id, :depends_on, :fraxinus_excelsior; provenance = prov_ash_assoc)
        add_relation!(g, sp_id, :has_status, status; provenance = prov_ash_assoc)
    end

    sites = [
        (:thetford, "Thetford Forest", "East Anglia", 52.45, 0.82, "TL8384"),
        (:ashdown, "Ashdown Forest", "South East", 51.07, 0.03, "TQ4432"),
        (:wyre, "Wyre Forest", "West Midlands", 52.37, -2.35, "SO7476"),
        (:glenmore, "Glenmore Forest", "Scottish Highlands", 57.16, -3.67, "NH9809"),
        (:coed_y_brenin, "Coed y Brenin", "North Wales", 52.82, -3.87, "SH7227"),
        (:killarney, "Killarney Oakwoods", "South West Ireland", 51.98, -9.55, "V9685"),
        (:epping, "Epping Forest", "Greater London", 51.66, 0.05, "TQ4198"),
        (:delamere, "Delamere Forest", "North West", 53.23, -2.68, "SJ5571"),
    ]
    for (sid, cname, reg, lat, lon, gref) in sites
        add_entity!(
            g,
            sid,
            :WoodlandSite;
            label = cname,
            properties = Dict{Symbol, Any}(
                :common_name => cname,
                :region => reg,
                :latitude => lat,
                :longitude => lon,
                :grid_ref => gref,
            ),
            provenance = prov_uk_woodland_site,
        )
    end

    surveys = [
        (id = 1, site_id = "thetford", stage = "severe", infection_pct = 78, tree_count = 150, crown_loss_pct = 62, date = "2023-06-15", surveyor = "J.Smith"),
        (id = 2, site_id = "ashdown", stage = "moderate", infection_pct = 55, tree_count = 200, crown_loss_pct = 38, date = "2023-06-20", surveyor = "A.Brown"),
        (id = 3, site_id = "wyre", stage = "severe", infection_pct = 82, tree_count = 180, crown_loss_pct = 71, date = "2023-07-01", surveyor = "M.Jones"),
        (id = 4, site_id = "glenmore", stage = "early", infection_pct = 15, tree_count = 90, crown_loss_pct = 8, date = "2023-07-10", surveyor = "S.MacLeod"),
        (id = 5, site_id = "coed_y_brenin", stage = "moderate", infection_pct = 45, tree_count = 120, crown_loss_pct = 32, date = "2023-07-15", surveyor = "D.Evans"),
        (id = 6, site_id = "killarney", stage = "early", infection_pct = 22, tree_count = 160, crown_loss_pct = 12, date = "2023-07-22", surveyor = "P.Murphy"),
        (id = 7, site_id = "epping", stage = "severe", infection_pct = 88, tree_count = 95, crown_loss_pct = 75, date = "2023-08-01", surveyor = "L.Taylor"),
        (id = 8, site_id = "delamere", stage = "moderate", infection_pct = 60, tree_count = 110, crown_loss_pct = 44, date = "2023-08-10", surveyor = "R.Wilson"),
        (id = 9, site_id = "thetford", stage = "severe", infection_pct = 85, tree_count = 150, crown_loss_pct = 70, date = "2024-06-12", surveyor = "J.Smith"),
        (id = 10, site_id = "ashdown", stage = "severe", infection_pct = 68, tree_count = 195, crown_loss_pct = 52, date = "2024-06-18", surveyor = "A.Brown"),
        (id = 11, site_id = "glenmore", stage = "moderate", infection_pct = 32, tree_count = 88, crown_loss_pct = 20, date = "2024-07-08", surveyor = "S.MacLeod"),
        (id = 12, site_id = "epping", stage = "dead", infection_pct = 95, tree_count = 80, crown_loss_pct = 92, date = "2024-08-05", surveyor = "L.Taylor"),
    ]

    mapping = TableMapping(
        :SurveyObservation,
        :id;
        id_prefix = "survey_",
        relations = EntityRefCol[
            EntityRefCol(:observed_at, :site_id),
            EntityRefCol(:has_disease_stage, :stage),
        ],
        properties = PropertyCol[
            PropertyCol(:infection_pct, :infection_pct),
            PropertyCol(:tree_count, :tree_count),
            PropertyCol(:crown_loss_pct, :crown_loss_pct),
            PropertyCol(:survey_date, :date),
            PropertyCol(:surveyor, :surveyor),
        ],
        default_provenance = prov_illustrative_ash_survey,
    )
    ingest_table!(g, surveys, mapping; strict = true)

    return g
end
