# First-class Datalog.jl lowering, stratified reasoning, materialization, and explanations.

function _camel_to_snake(s::Symbol)::Symbol
    str = String(s)
    io = IOBuffer()
    chars = collect(str)
    for (i, c) in enumerate(chars)
        if isuppercase(c)
            if i > 1 && (islowercase(chars[i - 1]) || (i < length(chars) && islowercase(chars[i + 1])))
                write(io, '_')
            end
            write(io, lowercase(c))
        elseif isletter(c) || isdigit(c) || c == '_'
            write(io, lowercase(c))
        else
            write(io, '_')
        end
    end
    res = String(take!(io))
    return isempty(res) ? :entity : Symbol(res)
end

function _to_datalog_scalar(val)::Datalog.DatalogValue
    if val isa Symbol || val isa String || val isa Int || val isa Float64 || val isa Bool
        return val
    elseif val isa AbstractString
        return String(val)
    elseif val isa Integer
        return Int(val)
    elseif val isa AbstractFloat
        return Float64(val)
    else
        return string(val)
    end
end

"""
    to_datalog(g::EcoKnowledgeGraph;
               rules::Union{AbstractString, AbstractVector{Datalog.Rule}} = "",
               include_properties::Bool = true,
               include_kinds::Bool = true,
               include_edge_properties::Bool = true) -> Datalog.DatalogProgram

Lower an [`EcoKnowledgeGraph`](@ref) into a `Datalog.DatalogProgram`:

- When `include_kinds == true`, emits `entity_kind(id, kind)` and `<snake_case_kind>(id)`
  (for example `species(orca)`, `associated_species(actias_isabellae)`).
- For every edge `subject --relation--> object`, emits `relation(subject, object)` and,
  when `include_edge_properties == true`, emits `<relation>_<prop>(subject, object, val)`
  for each edge property (for example `interacts_with_weight(dogwhelk, barnacle, -3)`).
- When `include_properties == true`, emits `prop(id, val)` for every entity property.
- Appends any Datalog rules (and optional extra facts) provided in `rules` (either a
  Datalog source string parsed with `Datalog.parse_datalog` or a vector of `Datalog.Rule`).
"""
function to_datalog(
        g::EcoKnowledgeGraph;
        rules::Union{AbstractString, AbstractVector{Datalog.Rule}} = "",
        include_properties::Bool = true,
        include_kinds::Bool = true,
        include_edge_properties::Bool = true,
    )::Datalog.DatalogProgram
    prog = Datalog.DatalogProgram()

    for id in g.entity_order
        ent = g.entities[id]
        if include_kinds
            Datalog.add_fact!(prog, :entity_kind, ent.id, ent.kind)
            Datalog.add_fact!(prog, _camel_to_snake(ent.kind), ent.id)
        end
        if include_properties
            for prop in sort!(collect(keys(ent.properties)))
                val = _to_datalog_scalar(ent.properties[prop])
                Datalog.add_fact!(prog, prop, ent.id, val)
            end
        end
    end

    for e in g.edges
        Datalog.add_fact!(prog, e.relation, e.subject, e.object)
        if include_edge_properties && !isempty(e.properties)
            for prop in sort!(collect(keys(e.properties)))
                val = _to_datalog_scalar(e.properties[prop])
                pred = Symbol(e.relation, :_, prop)
                Datalog.add_fact!(prog, pred, e.subject, e.object, val)
            end
        end
    end

    if rules isa AbstractString
        stripped = strip(rules)
        if !isempty(stripped)
            parsed = Datalog.parse_datalog(stripped)
            for f in Datalog.edb_facts(parsed)
                Datalog.add_fact!(prog, f)
            end
            Datalog.add_rules!(prog, parsed.rules)
        end
    else
        Datalog.add_rules!(prog, rules)
    end

    return prog
end

"""
    reason_datalog(g::EcoKnowledgeGraph,
                   rules::Union{AbstractString, AbstractVector{Datalog.Rule}} = "";
                   track_provenance::Bool = true,
                   max_iterations::Int = 1000,
                   include_properties::Bool = true,
                   include_kinds::Bool = true,
                   include_edge_properties::Bool = true) -> Datalog.DatalogResult

Lower `g` together with `rules` into `Datalog.jl` and run stratified semi-naive fixpoint
evaluation with optional minimal-depth derivation provenance (`track_provenance = true`).
"""
function reason_datalog(
        g::EcoKnowledgeGraph,
        rules::Union{AbstractString, AbstractVector{Datalog.Rule}} = "";
        track_provenance::Bool = true,
        max_iterations::Int = 1000,
        include_properties::Bool = true,
        include_kinds::Bool = true,
        include_edge_properties::Bool = true,
    )::Datalog.DatalogResult
    prog = to_datalog(
        g;
        rules = rules,
        include_properties = include_properties,
        include_kinds = include_kinds,
        include_edge_properties = include_edge_properties,
    )
    return Datalog.evaluate(
        prog;
        track_provenance = track_provenance,
        max_iterations = max_iterations,
    )
end

"""
    materialize_datalog!(g::EcoKnowledgeGraph,
                         result::Datalog.DatalogResult,
                         predicate::Symbol;
                         relation_name::Symbol = predicate,
                         only_derived::Bool = true) -> Int

Write binary tuples `(subject, object)` derived under `predicate` in `result` back into
`g` as edges `subject --relation_name--> object` (for pairs where both endpoints exist as
`Symbol` entity IDs in `g`). Returns the number of newly added edges.
"""
function materialize_datalog!(
        g::EcoKnowledgeGraph,
        result::Datalog.DatalogResult,
        predicate::Symbol;
        relation_name::Symbol = predicate,
        only_derived::Bool = true,
    )::Int
    tuples = only_derived ?
        Datalog.derived_facts(result, predicate; arity = 2) :
        Datalog.facts(result, predicate; arity = 2)
    added = 0
    for tup in tuples
        length(tup) == 2 || continue
        s, o = tup[1], tup[2]
        if s isa Symbol && o isa Symbol && has_entity(g, s) && has_entity(g, o)
            if !has_relation(g, s, relation_name, o)
                add_relation!(g, s, relation_name, o)
                added += 1
            end
        end
    end
    return added
end

"""
    explain_derivation(result::Datalog.DatalogResult,
                       predicate::Symbol, args...) -> Union{Datalog.DerivationNode, Nothing}
    explain_derivation(result::Datalog.DatalogResult,
                       f::Datalog.Fact) -> Union{Datalog.DerivationNode, Nothing}

Return the minimal-depth `Datalog.DerivationNode` proof tree tracing `predicate(args...)`
(or `f`) back to base EDB facts from the knowledge graph, or `nothing` if the fact does
not hold in `result`. Requires `reason_datalog(...; track_provenance = true)`.
"""
function explain_derivation(
        result::Datalog.DatalogResult,
        predicate::Symbol,
        args...,
    )::Union{Datalog.DerivationNode, Nothing}
    return Datalog.explain(result, predicate, args...)
end

function explain_derivation(
        result::Datalog.DatalogResult,
        f::Datalog.Fact,
    )::Union{Datalog.DerivationNode, Nothing}
    return Datalog.explain(result, f)
end
