# Typed exception hierarchy for EcologicalKnowledgeGraphs.jl.

"""
    KGError <: Exception

Abstract root exception type for all errors raised by `EcologicalKnowledgeGraphs.jl`.
"""
abstract type KGError <: Exception end

"""
    KGSchemaError(message::String) <: KGError

Thrown when a schema definition, provenance grade, entity lookup, or relation insertion
violates schema or structural integrity (for example, duplicate schema declarations,
invalid evidence grade, unknown entity reference, or conflicting entity kind).
"""
struct KGSchemaError <: KGError
    message::String
end

Base.showerror(io::IO, e::KGSchemaError) = print(io, "KGSchemaError: ", e.message)

"""
    KGValidationError(message::String) <: KGError

Thrown when an ecological knowledge graph, provenance audit, `BBNetModel`, or conversion
constraint fails strict structural or domain validation (for example, missing entry
provenance under `assert_complete_provenance`, interaction weights outside `-4:4`, or
cyclic graphs passed to an acyclic-only compiler).
"""
struct KGValidationError <: KGError
    message::String
end

Base.showerror(io::IO, e::KGValidationError) = print(io, "KGValidationError: ", e.message)

"""
    MissingKGExtensionError(fn::Symbol, pkg::Symbol) <: KGError

Thrown when an optional weak-dependency extension entry point `fn` is called before the
corresponding companion package `pkg` has been loaded with `using`.
"""
struct MissingKGExtensionError <: KGError
    fn::Symbol
    pkg::Symbol
end

function Base.showerror(io::IO, e::MissingKGExtensionError)
    print(
        io,
        "MissingKGExtensionError: `",
        e.fn,
        "` requires the optional extension for `",
        e.pkg,
        "`. Load it first with `using ",
        e.pkg,
        "`.",
    )
    return nothing
end
