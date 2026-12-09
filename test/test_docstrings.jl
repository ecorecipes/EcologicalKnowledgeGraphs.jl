# Every exported name owned by EcologicalKnowledgeGraphs has a docstring, no ADR 0009
# reserved names are defined, and no method introduces a `Core.Box` captured-variable closure.

function owned_undocumented(M; allow = Symbol[])
    return filter(
        n -> Base.which(M, n) === M && n ∉ allow,
        Base.Docs.undocumented_names(M),
    )
end

@testset "Docstrings on every exported name and ADR 0009 name hygiene" begin
    undoc = owned_undocumented(EcologicalKnowledgeGraphs)
    isempty(undoc) || println("Undocumented exports: ", undoc)
    @test isempty(undoc)
    for reserved in (
            :regret, :regrets, :compose, :otimes, :id, :mcopy, :delete, :braid,
            :dom, :codom, :ConvergenceError,
        )
        @test reserved ∉ names(EcologicalKnowledgeGraphs)
        @test !isdefined(EcologicalKnowledgeGraphs, reserved)
    end
end

@testset "No closure writes to a captured variable (zero Core.Box)" begin
    boxed = String[]
    for name in names(EcologicalKnowledgeGraphs; all = true)
        isdefined(EcologicalKnowledgeGraphs, name) || continue
        f = getfield(EcologicalKnowledgeGraphs, name)
        f isa Function || continue
        for method in methods(f)
            method.module === EcologicalKnowledgeGraphs || continue
            code = try
                Base.uncompressed_ir(method)
            catch
                continue
            end
            for statement in code.code
                statement isa Expr && statement.head === :(=) || continue
                target = statement.args[1]
                target isa Core.SlotNumber || continue
                occursin("Core.Box", string(statement.args[2])) || continue
                push!(
                    boxed,
                    string(
                        method.name,
                        " (",
                        basename(string(method.file)),
                        ":",
                        method.line,
                        "): ",
                        code.slotnames[target.id],
                    ),
                )
            end
        end
    end
    @test isempty(unique(boxed))
    isempty(boxed) || foreach(println, sort(unique(boxed)))
end
