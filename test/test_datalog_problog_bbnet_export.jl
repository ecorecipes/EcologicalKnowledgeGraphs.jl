using Datalog: Datalog
using EcologicalInterfaces: EcologicalInterfaces, apply_action, no_intervention, outcome,
    simulate, with_parameters
using ProbLog: ProbLog

@testset "Flagship datasets, Datalog, ProbLog, bbnet, and semantic/PROV-O export" begin
    @testset "NE Atlantic Marine Food Web KG" begin
        g = marine_food_web_kg()
        sm = graph_summary(g)
        @test sm.entity_counts[:Species] == 14
        @test sm.entity_counts[:Habitat] == 5
        @test sm.entity_counts[:TrophicLevel] == 5
        @test sm.entity_counts[:Observation] == 20
        @test sm.relation_counts[:feeds_on] == 18
        @test sm.relation_counts[:competes_with] == 4 # 2 symmetric pairs
        @test sm.has_schema
        @test sm.has_evidence_ledger
        @test sm.has_commitment_ledger

        # Schema & explicit SHACL validation pass cleanly
        @test validate_graph(g).conforms
        obs_shape = ValidationSchema(
            [
                NodeShape(
                    :Observation;
                    relations = [RelationConstraint(:observed_species; min_count = 1, max_count = 1, target_kind = :Species)],
                    properties = [
                        PropertyConstraint(:count; min_count = 1, value_type = Int, min_value = 0),
                        PropertyConstraint(:date; min_count = 1, value_type = String),
                    ],
                ),
            ]
        )
        @test validate_graph(g, obs_shape).conforms

        # Incomplete observation is caught cleanly
        g_bad = copy(g)
        add_entity!(g_bad, :obs_incomplete, :Observation; properties = (site = "Unknown Site",))
        rep_bad = validate_graph(g_bad, obs_shape)
        @test !rep_bad.conforms
        @test length(rep_bad.violations) == 3

        # Multi-hop feeds_on+ path queries
        orca_chain = path_query(g, :orca, one_or_more(:feeds_on))
        @test :grey_seal in orca_chain
        @test :atlantic_cod in orca_chain
        @test :phytoplankton in orca_chain
        @test :coralline_algae in orca_chain
        @test !(:kelp in orca_chain) # kelp is only grazed by sea_urchin -> common_starfish

        kelp_consumers = path_query(g, :kelp, one_or_more(inv_step(:feeds_on)))
        @test kelp_consumers == [:common_starfish, :sea_urchin]

        # Aggregations by site and by observed_species relation
        by_site = aggregate_by(g, :Observation, :site, :count; agg = sum)
        @test by_site["Bell Rock"] == 250 + 18 + 3 + 1500 + 800
        by_sp = aggregate_by(g, :Observation, :observed_species, :count; agg = sum)
        @test by_sp[:barnacle] == 891 + 1204 + 756

        # Datalog reasoning + proof trees + materialization
        dl_rules = """
        depends_on(X, Y) :- feeds_on(X, Y).
        depends_on(X, Z) :- depends_on(X, Y), depends_on(Y, Z).
        shares_prey(X, Y) :- feeds_on(X, Z), feeds_on(Y, Z), X != Y.
        """
        dl_res = reason_datalog(g, dl_rules; track_provenance = true)
        @test Datalog.has_fact(dl_res, :depends_on, :orca, :phytoplankton)
        @test Datalog.has_fact(dl_res, :shares_prey, :blue_mussel, :barnacle)

        tree = explain_derivation(dl_res, :depends_on, :orca, :phytoplankton)
        @test tree !== nothing
        @test Datalog.proof_depth(tree) >= 3
        @test !isempty(Datalog.edb_leaves(tree))

        g_mat = copy(g)
        n_added = materialize_datalog!(g_mat, dl_res, :depends_on)
        @test n_added > 18
        @test has_relation(g_mat, :orca, :depends_on, :phytoplankton)

        # Exact Rational{BigInt} ProbLog otter-urchin-kelp cascade
        cascade_prog = ProbLog.parse_problog(
            """
            3/10::otters_present.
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
        base_res = evaluate_cascade(cascade_prog; exact = true)
        # P(urchin_barren) = (17/20) * (7/10) = 119/200
        @test base_res["urchin_barren"] == 119 // 200
        # P(kelp_forest) = (9/10) * (1 - 119/200) = (9/10) * (81/200) = 729/2000
        @test base_res["kelp_forest"] == 729 // 2000

        cmp = compare_policy_scenarios(
            cascade_prog,
            [
                :baseline => nothing,
                :do_reintroduce_otters => ["otters_present" => true],
                :do_remove_otters => ["otters_present" => false],
                :obs_otters_seen => (evidence = ["otters_present" => true],),
            ];
            exact = true,
        )
        @test cmp[:do_reintroduce_otters, "urchin_barren"] == 0 // 1
        @test cmp[:do_reintroduce_otters, "kelp_forest"] == 9 // 10
        @test cmp[:do_remove_otters, "urchin_barren"] == 17 // 20
        @test cmp[:do_remove_otters, "kelp_forest"] == 27 // 200
    end

    @testset "UK Ash Dieback KG" begin
        g = ash_dieback_kg()
        sm = graph_summary(g)
        @test sm.entity_counts[:Pathogen] == 2
        @test sm.entity_counts[:TreeSpecies] == 8 # 3 ash + 5 replacement trees
        @test sm.entity_counts[:AssociatedSpecies] == 15
        @test sm.entity_counts[:WoodlandSite] == 8
        @test sm.entity_counts[:SurveyObservation] == 12
        @test validate_graph(g).conforms

        # Path query: hymenoscyphus_fraxineus --affects/^depends_on--> threatened species
        threatened = path_query(
            g,
            :hymenoscyphus_fraxineus,
            path_seq(EdgeStep(:affects), inv_step(:depends_on)),
        )
        @test length(threatened) == 15
        @test :lecanora_sublivescens in threatened
        @test :actias_isabellae in threatened

        # Datalog critical-extinction triage + proof trees
        ash_rules = """
        threatened_status(critical).
        threatened_status(endangered).
        threatened_status(vulnerable).
        faces_risk(Sp, ash_dieback_extinction) :-
            associated_species(Sp),
            host_specificity(Sp, "obligate").
        faces_risk(Sp, critical_extinction) :-
            faces_risk(Sp, ash_dieback_extinction),
            has_status(Sp, St),
            threatened_status(St).
        faces_risk(Sp, population_decline) :-
            associated_species(Sp),
            host_specificity(Sp, "high").
        critical_site(Site) :-
            observed_at(Obs, Site),
            infection_pct(Obs, Pct),
            Pct > 70.
        """
        dl_res = reason_datalog(g, ash_rules; track_provenance = true)
        crit_species = sort(Symbol[t[1] for t in Datalog.facts(dl_res, :faces_risk) if t[2] === :critical_extinction])
        @test crit_species == [:actias_isabellae, :agrilus_sinuatus, :lecanora_sublivescens, :pseudargyrotoza]

        crit_sites = sort(Symbol[t[1] for t in Datalog.facts(dl_res, :critical_site)])
        @test crit_sites == [:epping, :thetford, :wyre]

        proof = explain_derivation(dl_res, :faces_risk, :lecanora_sublivescens, :critical_extinction)
        @test proof !== nothing
        @test Datalog.proof_depth(proof) >= 2
    end

    @testset "Stafford et al. (2015) bbnet Rocky Shore & MPA + Sign-Fixed ProbLog" begin
        rs = rocky_shore_bbnet()
        @test length(rs.node_ids) == 9
        @test count(!isnothing, rs.interaction_matrix) == 19

        # Invalid weight rejected by BBNetModel constructor
        bad_mat = Matrix{Union{Nothing, Int}}(nothing, 2, 2)
        bad_mat[1, 2] = 5
        @test_throws KGValidationError BBNetModel(:bad, [:a, :b], ["A", "B"], [:N, :N], bad_mat)
        @test_throws KGValidationError bbnet_scale_to_prob(-5)
        @test_throws KGValidationError bbnet_prob_to_scale(1.2)

        # Verify exact match with Stafford et al. (2015) / Vignette 20 Rocky Shore scenarios
        scens = Dict(rocky_shore_scenarios())
        res_dw = bbnet_propagate(rs, scens[:dogwhelk_removal]; iterations = 4)
        @test res_dw[:dogwhelk] ≈ 0.1 atol = 1.0e-12
        @test res_dw[:barnacle] ≈ 0.74 atol = 1.0e-3
        @test res_dw[:limpet] > 0.5
        @test res_dw[:green_algae] < 0.5

        res_pw = bbnet_propagate(rs, scens[:periwinkle_increase]; iterations = 4)
        @test res_pw[:periwinkle] ≈ 0.8 atol = 1.0e-12
        @test res_pw[:topshell] ≈ 0.44 atol = 1.0e-3
        @test res_pw[:limpet] ≈ 0.44 atol = 1.0e-3
        @test res_pw[:green_algae] ≈ 0.32 atol = 1.0e-3
        @test res_pw[:coralline_algae] ≈ 0.608 atol = 1.0e-3
        @test res_pw[:fucoid_algae] ≈ 0.536 atol = 1.0e-3

        res_comb = bbnet_propagate(rs, scens[:combined]; iterations = 4)
        @test res_comb[:barnacle] ≈ 0.74 atol = 1.0e-3
        @test res_comb[:green_algae] ≈ 0.275 atol = 1.0e-3
        @test res_comb[:coralline_algae] ≈ 0.635 atol = 1.0e-3

        # MPA network (11 nodes, 28 interactions) exact Stafford et al. (2015) verification
        mpa = mpa_bbnet()
        @test length(mpa.node_ids) == 11
        @test count(!isnothing, mpa.interaction_matrix) == 28
        mpa_sc = Dict(mpa_scenarios())
        res_np = bbnet_propagate(mpa, mpa_sc[:no_potting]; iterations = 4)
        @test res_np[:lobster_fishery] ≈ 0.1 atol = 1.0e-12
        @test res_np[:lobster] ≈ 0.82 atol = 1.0e-3
        @test res_np[:spiny_lobster] ≈ 0.74 atol = 1.0e-3
        @test res_np[:divers] ≈ 0.736 atol = 1.0e-3
        @test res_np[:snails] ≈ 0.264 atol = 1.0e-3
        @test res_np[:algae] ≈ 0.595 atol = 1.0e-3
        @test res_np[:revenue] ≈ 0.18 atol = 1.0e-3

        # EcologicalInterfaces verbs on BBNetProblem
        prob0 = BBNetProblem(rs)
        @test apply_action(prob0, no_intervention) === prob0
        prob_dw = apply_action(prob0, [:dogwhelk => -4])
        prob_it = with_parameters(prob_dw, (iterations = 4,))
        sol = simulate(prob_it)
        out = outcome(prob_it, sol)
        @test out.barnacle ≈ 0.74 atol = 1.0e-3

        # bbnet_to_kg + validation
        rs_kg = bbnet_to_kg(rs)
        @test validate_graph(rs_kg).conforms
        @test length(entities(rs_kg; kind = :Interaction)) == 19
        set_property!(rs_kg, :interaction_1, :weight, -9)
        @test !validate_graph(rs_kg).conforms

        # SIGN-INVERSION BUG FIX VERIFICATION in bbnet_to_problog!
        prog_rs = bbnet_to_problog(
            rs;
            queries = [
                "suppresses(limpet, green_algae)",
                "suppresses(dogwhelk, topshell)",
                "indirect_facilitation(dogwhelk, green_algae)",
                "three_step_suppression(dogwhelk, coralline_algae)",
            ],
        )
        res_rs_pl = evaluate_cascade(prog_rs; exact = true)
        # Limpet -> Green Algae has weight -4 (strongest suppression) => P = 4//5 = 0.8 (NOT inverted 0.1!)
        @test res_rs_pl["suppresses(limpet,green_algae)"] == 4 // 5
        # Dogwhelk -> Topshell has weight -1 (weakest suppression) => P = 1//5 = 0.2 (NOT inverted 0.4!)
        @test res_rs_pl["suppresses(dogwhelk,topshell)"] == 1 // 5
        @test res_rs_pl["suppresses(limpet,green_algae)"] > res_rs_pl["suppresses(dogwhelk,topshell)"]
        # Exact indirect facilitation dogwhelk -> green_algae via {topshell, limpet, periwinkle}:
        # 1 - (1 - 1/5 * 3/5) * (1 - 2/5 * 4/5) * (1 - 2/5 * 3/5)
        expected_ind = 1 // 1 - (1 // 1 - 3 // 25) * (1 // 1 - 8 // 25) * (1 // 1 - 6 // 25)
        @test res_rs_pl["indirect_facilitation(dogwhelk,green_algae)"] == expected_ind
        @test res_rs_pl["three_step_suppression(dogwhelk,coralline_algae)"] == expected_ind * (3 // 5)

        # MPA has BOTH positive facilitation and negative suppression!
        prog_mpa = bbnet_to_problog(
            mpa;
            queries = [
                "facilitates(lobster_fishery, revenue)",
                "suppresses(lobster_fishery, lobster)",
                "indirect_suppression(lobster_fishery, divers)",
                "indirect_facilitation(lobster_fishery, snails)",
            ],
        )
        res_mpa_pl = evaluate_cascade(prog_mpa; exact = true)
        @test res_mpa_pl["facilitates(lobster_fishery,revenue)"] == 4 // 5
        @test res_mpa_pl["suppresses(lobster_fishery,lobster)"] == 4 // 5
        @test res_mpa_pl["indirect_suppression(lobster_fishery,divers)"] > 0 // 1
        @test res_mpa_pl["indirect_facilitation(lobster_fishery,snails)"] > 0 // 1

        # Acyclic helper breaks Rocky Shore grazer 2-cycles cleanly
        rs_dag, dropped = acyclic_bbnet(rs)
        @test length(dropped) == 3
        @test isempty(EcologicalKnowledgeGraphs._find_cycle_edges(rs_dag.interaction_matrix))
    end

    @testset "Zero-dep Turtle, N-Triples, JSON-LD, PROV-O, and DOT exports" begin
        g = marine_food_web_kg()
        ttl = export_turtle(g)
        @test occursin("@prefix ekg:", ttl)
        @test occursin("ekg:orca rdf:type ekg:Species", ttl)
        @test occursin("ekg:feeds_on ekg:grey_seal", ttl)

        nt = export_ntriples(g)
        @test occursin("<https://ecorecipes.org/kg/marine/orca>", nt)
        @test occursin("^^<http://www.w3.org/2001/XMLSchema#integer>", nt)

        jld = export_jsonld(g)
        @test occursin("\"@context\"", jld)
        @test occursin("\"@graph\"", jld)
        @test occursin("\"ekg:orca\"", jld)

        prov = export_prov_o(g)
        @test occursin("@prefix prov: <http://www.w3.org/ns/prov#> .", prov)
        @test occursin("ekg:LiteratureParameter", prov)
        @test occursin("ekg:KnowledgeGap", prov)
        @test occursin("ekg:ConceptualCommitment", prov)
        @test occursin("EstesPalmisano1974", prov)

        dot = to_dot(g; relations = [:feeds_on], title = "NE Atlantic Food Web")
        @test occursin("digraph marine_food_web", dot)
        @test occursin("\"orca\" -> \"grey_seal\"", dot)
    end
end
