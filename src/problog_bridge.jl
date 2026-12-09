# First-class ProbLog.jl lowering, exact ROBDD cascades, and causal policy comparison.

function _problog_const(s::Symbol)::String
    raw = lowercase(String(s))
    io = IOBuffer()
    for (i, c) in enumerate(raw)
        if ('a' <= c <= 'z') || ('0' <= c <= '9') || c == '_'
            if i == 1 && ('0' <= c <= '9')
                write(io, "e_")
            end
            write(io, c)
        else
            write(io, '_')
        end
    end
    out = String(take!(io))
    return isempty(out) ? "entity" : out
end

function _append_parsed_problog!(dest::ProbLog.ProbLogProgram, src::ProbLog.ProbLogProgram)::Nothing
    append!(dest.clauses, src.clauses)
    append!(dest.disjunctions, src.disjunctions)
    append!(dest.queries, src.queries)
    append!(dest.conditional_queries, src.conditional_queries)
    append!(dest.evidence, src.evidence)
    append!(dest.interventions, src.interventions)
    return nothing
end

"""
    to_problog(g::EcoKnowledgeGraph;
               relation_probs = Dict{Symbol, Float64}(),
               entity_priors = Dict{Symbol, Float64}(),
               include_relations = nothing,
               include_kinds::Bool = false,
               weight_property::Union{Nothing, Symbol} = nothing,
               weight_to_prob = nothing,
               rules::AbstractString = "",
               queries::AbstractVector{<:AbstractString} = String[]) -> ProbLog.ProbLogProgram

Lower an [`EcoKnowledgeGraph`](@ref) into a `ProbLog.ProbLogProgram`:

- Edges of `g` (filtered by `include_relations` when non-`nothing`) become either
  probabilistic facts `p::rel(subj, obj).` (using `weight_to_prob(edge.properties[weight_property])`
  if both `weight_property` and `weight_to_prob` are supplied, or `relation_probs[rel]` if
  present) or deterministic facts `rel(subj, obj).`.
- Entries `entity_id => p` in `entity_priors` emit `p::present(entity_id).`.
- When `include_kinds == true`, emits deterministic `<snake_case_kind>(entity_id).` facts.
- Appends any ProbLog clauses, annotated disjunctions, evidence, or queries parsed from
  `rules`, plus each query string in `queries`.
"""
function to_problog(
        g::EcoKnowledgeGraph;
        relation_probs = Dict{Symbol, Float64}(),
        entity_priors = Dict{Symbol, Float64}(),
        include_relations = nothing,
        include_kinds::Bool = false,
        weight_property::Union{Nothing, Symbol} = nothing,
        weight_to_prob = nothing,
        rules::AbstractString = "",
        queries::AbstractVector{<:AbstractString} = String[],
    )::ProbLog.ProbLogProgram
    prog = ProbLog.ProbLogProgram()
    rel_filter = include_relations === nothing ? nothing :
        Set{Symbol}(Symbol(r) for r in include_relations)

    if include_kinds
        for id in g.entity_order
            ent = g.entities[id]
            kpred = _camel_to_snake(ent.kind)
            ProbLog.add_fact!(prog, ProbLog.ProbAtom(kpred, String[_problog_const(ent.id)]))
        end
    end

    if !isempty(entity_priors)
        ep_keys = sort!(Symbol[Symbol(k) for k in keys(entity_priors)])
        ep_map = Dict{Symbol, Any}(Symbol(k) => v for (k, v) in entity_priors)
        for eid in ep_keys
            p = ep_map[eid]
            ProbLog.add_fact!(prog, p, ProbLog.ProbAtom(:present, String[_problog_const(eid)]))
        end
    end

    rp_map = Dict{Symbol, Any}(Symbol(k) => v for (k, v) in relation_probs)
    for e in g.edges
        rel_filter !== nothing && !(e.relation in rel_filter) && continue
        atom = ProbLog.ProbAtom(
            Symbol(_problog_const(e.relation)),
            String[_problog_const(e.subject), _problog_const(e.object)],
        )
        if weight_property !== nothing && weight_to_prob !== nothing &&
                haskey(e.properties, weight_property)
            p = weight_to_prob(e.properties[weight_property])
            p === nothing && continue
            ProbLog.add_fact!(prog, p, atom)
        elseif haskey(rp_map, e.relation)
            ProbLog.add_fact!(prog, rp_map[e.relation], atom)
        else
            ProbLog.add_fact!(prog, atom)
        end
    end

    stripped = strip(rules)
    if !isempty(stripped)
        _append_parsed_problog!(prog, ProbLog.parse_problog(stripped))
    end

    for q in queries
        ProbLog.add_query!(prog, q)
    end

    return prog
end

function _apply_ev_and_iv(
        prog::ProbLog.ProbLogProgram,
        evidence,
        interventions,
    )::ProbLog.ProbLogProgram
    p = copy(prog)
    if interventions !== nothing
        if interventions isa Pair
            p = ProbLog.intervene(p, interventions)
        elseif !(interventions isa AbstractVector && isempty(interventions)) &&
                !(interventions isa AbstractDict && isempty(interventions))
            p = ProbLog.intervene(p, interventions)
        end
    end
    if evidence !== nothing
        if evidence isa Pair
            p = ProbLog.with_evidence(p, evidence)
        elseif !(evidence isa AbstractVector && isempty(evidence)) &&
                !(evidence isa AbstractDict && isempty(evidence))
            p = ProbLog.with_evidence(p, evidence)
        end
    end
    return p
end

"""
    evaluate_cascade(prog::ProbLog.ProbLogProgram;
                     exact::Bool = false,
                     evidence = nothing,
                     interventions = nothing,
                     max_iterations::Int = 1000,
                     max_bdd_nodes::Int = 500_000,
                     max_ground_clauses::Int = 100_000) -> ProbLog.ProbLogResult
    evaluate_cascade(source::AbstractString; kwargs...) -> ProbLog.ProbLogResult

Evaluate a probabilistic ecological cascade using exact stratified ROBDD weighted model
counting in `ProbLog.jl`.

Causal `do`-`interventions` (graph surgery via `ProbLog.intervene`) are applied strictly
prior to observational `evidence` conditioning (`ProbLog.with_evidence`). Set `exact = true`
for zero-rounding `Rational{BigInt}` arithmetic.
"""
function evaluate_cascade(
        prog::ProbLog.ProbLogProgram;
        exact::Bool = false,
        evidence = nothing,
        interventions = nothing,
        max_iterations::Int = 1000,
        max_bdd_nodes::Int = 500_000,
        max_ground_clauses::Int = 100_000,
    )
    p = _apply_ev_and_iv(prog, evidence, interventions)
    return ProbLog.infer(
        p;
        exact = exact,
        max_iterations = max_iterations,
        max_bdd_nodes = max_bdd_nodes,
        max_ground_clauses = max_ground_clauses,
    )
end

function evaluate_cascade(
        source::AbstractString;
        exact::Bool = false,
        evidence = nothing,
        interventions = nothing,
        max_iterations::Int = 1000,
        max_bdd_nodes::Int = 500_000,
        max_ground_clauses::Int = 100_000,
    )
    return evaluate_cascade(
        ProbLog.parse_problog(source);
        exact = exact,
        evidence = evidence,
        interventions = interventions,
        max_iterations = max_iterations,
        max_bdd_nodes = max_bdd_nodes,
        max_ground_clauses = max_ground_clauses,
    )
end

function _normalize_policy_scenarios(scenarios)::Vector{Tuple{Symbol, Any}}
    out = Tuple{Symbol, Any}[]
    if scenarios isa NamedTuple
        for k in keys(scenarios)
            push!(out, (Symbol(k), getproperty(scenarios, k)))
        end
    elseif scenarios isa AbstractDict
        for (k, v) in scenarios
            push!(out, (Symbol(k), v))
        end
    elseif scenarios isa AbstractVector{<:Pair}
        for p in scenarios
            push!(out, (Symbol(first(p)), last(p)))
        end
    else
        throw(
            KGValidationError(
                "scenarios must be a Vector{Pair}, NamedTuple, or AbstractDict; got $(typeof(scenarios))",
            ),
        )
    end
    isempty(out) && throw(KGValidationError("scenarios must be non-empty"))
    allunique(first.(out)) || throw(KGValidationError("scenario names must be distinct"))
    return out
end

function _compare_mixed_scenarios(
        ::Type{T},
        prog::ProbLog.ProbLogProgram,
        norm::Vector{Tuple{Symbol, Any}},
        base_evidence,
        max_iterations::Int,
        max_bdd_nodes::Int,
        max_ground_clauses::Int,
    )::ProbLog.InterventionComparison{T} where {T <: Real}
    base_p = _apply_ev_and_iv(prog, base_evidence, nothing)
    n_scen = length(norm)
    results = Vector{ProbLog.ProbLogResult{T}}(undef, n_scen)
    all_queries = ProbLog.ProbAtom[]
    seen_q = Set{ProbLog.ProbAtom}()

    for (i, (_, spec)) in enumerate(norm)
        iv = nothing
        ev = nothing
        if spec isa NamedTuple
            iv = haskey(spec, :interventions) ? spec.interventions : nothing
            ev = haskey(spec, :evidence) ? spec.evidence : nothing
        else
            iv = spec
        end
        p_s = _apply_ev_and_iv(base_p, ev, iv)
        res = ProbLog.infer(
            p_s;
            exact = (T === Rational{BigInt}),
            max_iterations = max_iterations,
            max_bdd_nodes = max_bdd_nodes,
            max_ground_clauses = max_ground_clauses,
        )
        results[i] = res
        qs = sort!(collect(keys(res.probabilities)); by = string)
        for q in qs
            if q ∉ seen_q
                push!(seen_q, q)
                push!(all_queries, q)
            end
        end
    end

    n_q = length(all_queries)
    mat = Matrix{T}(undef, n_scen, n_q)
    ev_probs = Vector{T}(undef, n_scen)
    for i in 1:n_scen
        ev_probs[i] = results[i].evidence_prob
        for j in 1:n_q
            mat[i, j] = get(results[i].probabilities, all_queries[j], zero(T))
        end
    end
    return ProbLog.InterventionComparison{T}(
        Symbol[first(s) for s in norm],
        all_queries,
        mat,
        ev_probs,
        T === Rational{BigInt},
    )
end

"""
    compare_policy_scenarios(prog::ProbLog.ProbLogProgram, scenarios;
                             exact::Bool = false,
                             evidence = nothing,
                             max_iterations::Int = 1000,
                             max_bdd_nodes::Int = 500_000,
                             max_ground_clauses::Int = 100_000) -> ProbLog.InterventionComparison

Compare `prog` across named ecological policy scenarios, supporting both pure causal
`do`-interventions and mixed causal/observational specifications.

Each scenario in `scenarios` (`Vector{Pair}`, `NamedTuple`, or `AbstractDict`) maps a
scenario name to either:
- `nothing` / `Pair[]` (baseline),
- a causal `do`-intervention (`atom => Bool` or vector/dict of `atom => Bool` pairs), or
- a `NamedTuple` specifying `(; interventions = ..., evidence = ...)` so observational
  conditioning and causal interventions can be contrasted cleanly side by side.
"""
function compare_policy_scenarios(
        prog::ProbLog.ProbLogProgram,
        scenarios;
        exact::Bool = false,
        evidence = nothing,
        max_iterations::Int = 1000,
        max_bdd_nodes::Int = 500_000,
        max_ground_clauses::Int = 100_000,
    )
    norm = _normalize_policy_scenarios(scenarios)
    has_mixed = any(s -> s[2] isa NamedTuple, norm)
    if !has_mixed
        return ProbLog.compare_interventions(
            prog,
            Pair{Symbol, Any}[s[1] => s[2] for s in norm];
            exact = exact,
            evidence = evidence,
            max_iterations = max_iterations,
            max_bdd_nodes = max_bdd_nodes,
            max_ground_clauses = max_ground_clauses,
        )
    end
    return exact ?
        _compare_mixed_scenarios(
            Rational{BigInt},
            prog,
            norm,
            evidence,
            max_iterations,
            max_bdd_nodes,
            max_ground_clauses,
        ) :
        _compare_mixed_scenarios(
            Float64,
            prog,
            norm,
            evidence,
            max_iterations,
            max_bdd_nodes,
            max_ground_clauses,
        )
end
