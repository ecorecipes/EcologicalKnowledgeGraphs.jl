# Verify every weak-dependency extension stub throws MissingKGExtensionError
# before any companion package is loaded.

@testset "Weak-dependency extension stubs (unloaded)" begin
    rs = rocky_shore_bbnet()
    prog = bbnet_to_problog(rs)

    err_da = try
        kg_decision_problem(prog, [:baseline => nothing], ["suppresses(dogwhelk,barnacle)" => 1])
        nothing
    catch e
        e
    end
    @test err_da isa MissingKGExtensionError
    @test err_da.fn === :kg_decision_problem
    @test err_da.pkg === :DecisionAnalysis
    @test occursin("DecisionAnalysis", sprint(showerror, err_da))

    @test_throws MissingKGExtensionError to_causal_loop_diagram(rs)
    @test_throws MissingKGExtensionError to_ranked_causal_loop_diagram(rs)
    @test_throws MissingKGExtensionError to_boolean_network(rs)
    @test_throws MissingKGExtensionError to_signed_ranked_network(rs)
    @test_throws MissingKGExtensionError to_bayesian_network(rs)
end
