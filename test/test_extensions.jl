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
end
