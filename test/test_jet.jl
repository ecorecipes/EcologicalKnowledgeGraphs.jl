using JET: JET

@testset "JET static analysis" begin
    JET.test_package(
        EcologicalKnowledgeGraphs;
        target_modules = (EcologicalKnowledgeGraphs,),
        toplevel_logger = nothing,
    )
end
