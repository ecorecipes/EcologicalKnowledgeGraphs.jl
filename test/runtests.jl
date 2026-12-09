using EcologicalKnowledgeGraphs
using Test

@testset "EcologicalKnowledgeGraphs.jl" begin
    # Must execute BEFORE loading weak-dependency companion packages so
    # MissingKGExtensionError stubs are genuinely exercised.
    include("test_extension_stubs.jl")

    include("test_core_graph_tabular_validation_queries.jl")
    include("test_provenance.jl")
    include("test_datalog_problog_bbnet_export.jl")
    include("test_importers.jl")
    include("test_ta1_datasets.jl")
    include("test_docstrings.jl")
    include("test_aqua.jl")
    include("test_jet.jl")

    if Base.find_package("DecisionAnalysis") !== nothing &&
            Base.find_package("CausalLoopDiagrams") !== nothing &&
            Base.find_package("LogicalEcologicalNetworks") !== nothing &&
            Base.find_package("BayesianNetworks") !== nothing
        include("test_extensions.jl")
    end
end
