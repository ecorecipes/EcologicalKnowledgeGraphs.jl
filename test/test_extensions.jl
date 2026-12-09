# Live integration tests for all four optional weak-dependency extensions simultaneously.

using BayesianNetworks: BayesianNetworks, BayesModel, do_intervention, is_acyclic, marginal
using CausalLoopDiagrams: CausalLoopDiagrams, CausalLoopDiagram, NEGATIVE, POSITIVE,
    RankedCausalLoopDiagram, loops, nfactors, nlinks, order_polytope_constraints,
    polarity_matrix, rank_matrix, sample_rank_magnitudes, verify_rank_order
using DecisionAnalysis: ChanceGuardrail, DecisionProblem, Experiment, MaxExpectedUtility,
    decide, evpi, evsi, first_choice, guardrail_audit, probabilities
using LogicalEcologicalNetworks: LogicalEcologicalNetworks, BooleanNetwork,
    SignedRankedNetwork, fixed_points, hill_cube, realize_signed_ensemble,
    simulate_realization
using ProbLog: ProbLog

@testset "Weak-dependency ecosystem extensions (all 4 live)" begin
    @testset "DecisionAnalysis extension (kg_decision_problem)" begin
        prog = ProbLog.parse_problog(
            """
            2/5::orca_predation.
            4/5::otters_present :- \\+orca_predation.
            1/5::otters_present :- orca_predation.
            9/10::kelp_healthy :- otters_present.
            1/5::kelp_healthy :- \\+otters_present.
            query(kelp_healthy).
            """,
        )
        actions = [
            :do_nothing => Pair{String, Bool}[],
            :reintroduce_otters => ["otters_present" => true],
        ]
        dp = kg_decision_problem(
            prog,
            actions,
            ["kelp_healthy" => 100];
            exact = true,
            action_costs = [:do_nothing => 0, :reintroduce_otters => 35],
            baseline = :do_nothing,
        )
        @test dp isa DecisionProblem{Rational{BigInt}}
        @test first_choice(decide(dp, MaxExpectedUtility())) === :do_nothing
        @test evpi(dp) == 42 // 5

        exp_ac = Experiment(
            Rational{BigInt}[17 // 20 1 // 10; 3 // 20 9 // 10];
            signals = [:detected, :not_detected],
            states = dp.payoff.states,
        )
        @test 0 // 1 < evsi(dp, exp_ac) < evpi(dp)

        dp_prob = kg_decision_problem(prog, actions, ["kelp_healthy" => 1]; exact = true)
        gr = ChanceGuardrail(:kelp_floor, dp_prob.payoff, 1 // 2, 1 // 1)
        audit = guardrail_audit(dp, [gr])
        @test audit.feasible
        @test audit.pure_action === :reintroduce_otters
        @test audit.shadow_cost_pure == 21 // 5

        # EcoKnowledgeGraph overload
        g = marine_food_web_kg()
        dp_g = kg_decision_problem(
            g,
            actions,
            ["kelp_healthy" => 100];
            include_relations = Symbol[],
            rules = """
            2/5::orca_predation.
            4/5::otters_present :- \\+orca_predation.
            1/5::otters_present :- orca_predation.
            9/10::kelp_healthy :- otters_present.
            1/5::kelp_healthy :- \\+otters_present.
            """,
            exact = true,
            action_costs = [:do_nothing => 0, :reintroduce_otters => 35],
        )
        @test evpi(dp_g) == 42 // 5
    end

    @testset "CausalLoopDiagrams extension" begin
        rs = rocky_shore_bbnet()
        cld = to_causal_loop_diagram(rs)
        @test cld isa CausalLoopDiagram
        @test nfactors(cld) == 9
        @test nlinks(cld) == 19
        @test polarity_matrix(cld)[1, 5] == NEGATIVE # dogwhelk -> barnacle
        @test !isempty(loops(cld)) # grazer mutual competition loops

        rcld4 = to_ranked_causal_loop_diagram(rs; scale_to_3 = false)
        @test rcld4 isa RankedCausalLoopDiagram
        @test rcld4.max_rank == 4
        @test rank_matrix(rcld4)[3, 6] == -4 # limpet -> green_algae

        rcld3 = to_ranked_causal_loop_diagram(rs; scale_to_3 = true)
        @test rcld3.max_rank == 3
        @test rank_matrix(rcld3)[3, 6] == -3
        @test !isempty(order_polytope_constraints(rcld3))
        samples = sample_rank_magnitudes(rcld3; n_samples = 5)
        @test length(samples) == 5
        @test all(W -> verify_rank_order(rcld3, W), samples)

        mpa = mpa_bbnet()
        mpa_cld = to_causal_loop_diagram(mpa)
        @test polarity_matrix(mpa_cld)[1, 11] == POSITIVE # lobster_fishery -> revenue
        @test polarity_matrix(mpa_cld)[1, 8] == NEGATIVE  # lobster_fishery -> lobster

        g = marine_food_web_kg()
        g_cld = to_causal_loop_diagram(g; kind = :Species)
        @test nfactors(g_cld) == 14
    end

    @testset "LogicalEcologicalNetworks extension" begin
        rs = rocky_shore_bbnet()
        bn = to_boolean_network(rs)
        @test bn isa BooleanNetwork
        @test length(bn.variables) == 9
        fps = fixed_points(bn)
        @test !isempty(fps)

        hc = hill_cube(bn; n = 4.0, k = 0.5)
        traj = simulate_realization(hc, fill(0.5, 9), (0.0, 10.0))
        @test size(traj.u, 2) == 9
        @test all(x -> 0.0 <= x <= 1.0, traj.u)

        srn = to_signed_ranked_network(rs)
        @test srn isa SignedRankedNetwork
        ens = realize_signed_ensemble(srn; family = :sigmoid_additive, n_samples = 5)
        @test length(ens.realizations) == 5

        g = marine_food_web_kg()
        g_bn = to_boolean_network(g, :feeds_on; kind = :Species, polarity = :positive)
        @test length(g_bn.variables) == 14
    end

    @testset "BayesianNetworks extension" begin
        rs = rocky_shore_bbnet()
        # Rejects cyclic model unless break_cycles = true or drop_edges is provided
        @test_throws KGValidationError to_bayesian_network(rs)

        bm = to_bayesian_network(rs; break_cycles = true)
        @test bm isa BayesModel
        @test is_acyclic(bm.syntax)

        # Under neutral priors (0.5), odd log-odds symmetry gives EXACT 0.5 marginal for every node!
        for node in rs.node_ids
            m = marginal(bm, node)
            @test m.table[2] ≈ 0.5 atol = 1.0e-12
        end

        # Single-parent edge dogwhelk -> barnacle (weight -3 => bbnet_scale_to_prob(-3) = 0.2):
        # Under do(dogwhelk = :high), P(barnacle = :high) == 0.2;
        # Under do(dogwhelk = :low),  P(barnacle = :high) == 0.8!
        bm_dw_low = do_intervention(bm, :dogwhelk => :low)
        bm_dw_high = do_intervention(bm, :dogwhelk => :high)
        @test marginal(bm_dw_low, :barnacle).table[2] ≈ 0.8 atol = 1.0e-12
        @test marginal(bm_dw_high, :barnacle).table[2] ≈ 0.2 atol = 1.0e-12
        # Dogwhelk removal raises grazers and suppresses green algae!
        @test marginal(bm_dw_low, :limpet).table[2] > 0.5
        @test marginal(bm_dw_low, :green_algae).table[2] < 0.5

        if Base.find_package("BayesianNetworkInference") !== nothing
            @eval using BayesianNetworkInference: posterior
            post = Base.invokelatest(posterior, bm_dw_low, :green_algae)
            @test post[:high] ≈ marginal(bm_dw_low, :green_algae).table[2] atol = 1.0e-12
        end
    end

    @testset "TA1 extensions: FLOR-ID LogicalEcologicalNetworks & TA1 DecisionAnalysis VOI/guardrails" begin
        # 1. Compile FLOR-ID flowering network into BooleanNetwork, HillCube, CLD, and BayesModel
        fl_bb = flowering_regulatory_bbnet()
        fl_bn = to_boolean_network(fl_bb)
        @test fl_bn isa BooleanNetwork
        @test length(fl_bn.variables) == 9
        fl_fps = fixed_points(fl_bn)
        @test length(fl_fps) >= 2
        fl_hc = hill_cube(fl_bn; n = 4.0, k = 0.5)
        u0_floral = Float64[id === :co ? 0.95 : (id in (:fri, :flc, :svp) ? 0.05 : 0.5) for id in fl_bb.node_ids]
        traj_fl = simulate_realization(fl_hc, u0_floral, (0.0, 12.0))
        @test size(traj_fl.u, 2) == 9
        @test traj_fl.u[end, findfirst(==(:ap1), fl_bb.node_ids)] > 0.7

        fl_cld = to_causal_loop_diagram(fl_bb)
        @test nfactors(fl_cld) == 9
        @test !isempty(loops(fl_cld))
        fl_bm = to_bayesian_network(fl_bb; break_cycles = true)
        @test is_acyclic(fl_bm.syntax)

        # 2. DecisionAnalysis VOI & ChanceGuardrail on SHIELD probiotic ProbLog
        sh_prog = shield_holobiont_problog()
        sh_actions = [
            :no_action => ["probiotic_bioaugmentation" => false, "thermal_refugia" => false],
            :probiotic => ["probiotic_bioaugmentation" => true, "thermal_refugia" => false],
            :combined => ["probiotic_bioaugmentation" => true, "thermal_refugia" => true],
        ]
        dp_sh = kg_decision_problem(
            sh_prog,
            sh_actions,
            ["population_persistence" => 100];
            exact = true,
            states = ["cool_wet_season"],
            action_costs = [:no_action => 0, :probiotic => 24, :combined => 36],
            baseline = :no_action,
        )
        @test dp_sh isa DecisionProblem{Rational{BigInt}}
        @test evpi(dp_sh) > 0 // 1
        dp_sh_prob = kg_decision_problem(
            sh_prog,
            sh_actions,
            ["population_persistence" => 1];
            exact = true,
            states = ["cool_wet_season"],
        )
        gr_sh = ChanceGuardrail(:persistence_floor, dp_sh_prob.payoff, 7 // 10, 1 // 1)
        aud_sh = guardrail_audit(dp_sh, [gr_sh])
        @test aud_sh.feasible
        @test aud_sh.pure_action === :combined

        # 3. DecisionAnalysis TA5 invasion-risk guardrail on Marram Grass ProbLog
        mr_prog = marram_dune_problog()
        mr_actions = [
            :unmanaged => ["burial_adapted_marram" => false, "ta5_containment_guardrail" => true],
            :adapted_uncontained => ["burial_adapted_marram" => true, "ta5_containment_guardrail" => false],
            :adapted_contained => ["burial_adapted_marram" => true, "ta5_containment_guardrail" => true],
        ]
        dp_mr = kg_decision_problem(
            mr_prog,
            mr_actions,
            ["coastal_flood_protection" => 100];
            exact = true,
            states = ["extreme_storm_surge"],
            action_costs = [:unmanaged => 0, :adapted_uncontained => 12, :adapted_contained => 18],
            baseline = :unmanaged,
        )
        dp_mr_safe = kg_decision_problem(
            mr_prog,
            mr_actions,
            ["off_range_invasion_risk" => -1];
            exact = true,
            states = ["extreme_storm_surge"],
        )
        # Require -P(off_range_invasion_risk) >= -1/20, i.e., P(off_range_invasion_risk) <= 5%
        gr_ta5 = ChanceGuardrail(:ta5_invasion_cap, dp_mr_safe.payoff, -1 // 20, 1 // 1)
        aud_mr = guardrail_audit(dp_mr, [gr_ta5])
        @test aud_mr.feasible
        @test aud_mr.pure_action === :adapted_contained
    end
end
