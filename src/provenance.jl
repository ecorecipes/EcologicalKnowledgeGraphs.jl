# Structured, auditable per-entry provenance grounded directly in ModelProvenance's typology.

"""
    EntryProvenance(; grade::Symbol,
                    citation_key::AbstractString = "",
                    doi::AbstractString = "",
                    source::AbstractString = "",
                    uncertainty_axis::Symbol = :epistemic,
                    gap_class::Union{Nothing, Symbol} = nothing,
                    note::AbstractString = "")
    EntryProvenance(grade::Symbol; kwargs...)

Immutable per-entry provenance annotation attached to individual [`EcoEntity`](@ref) nodes
and [`EcoEdge`](@ref) relations in an [`EcoKnowledgeGraph`](@ref), validated directly
against `ModelProvenance`'s scientific evidence typology:

- `grade::Symbol`: must belong to `ModelProvenance.VALID_EVIDENCE_GRADES`
  (`:empirical`, `:meta_analysis`, `:proxy_taxon`, `:expert_elicitation`,
  `:knowledge_gap`).
- `uncertainty_axis::Symbol`: must belong to `ModelProvenance.VALID_UNCERTAINTY_AXES`
  (`:aleatory`, `:epistemic`, `:mixed`); defaults to `:epistemic`.
- `gap_class::Union{Nothing, Symbol}`: when non-`nothing`, must belong to
  `ModelProvenance.VALID_GAP_CLASSES` (`:parametric`, `:structural`,
  `:observational_proxy`, `:governance_value_frame`). When `grade === :knowledge_gap` and
  `gap_class === nothing`, defaults cleanly to `:parametric`.
- `citation_key::String`: BibTeX or short registry citation key (for example
  `"MitchellEtAl2019OakEcol"`, `"WoodhamsEtAl2015"`, `"IllustrativeScenario"`).
- `doi::String`: verified primary DOI or `""` for illustrative/unpublished placeholders.
- `source::String`: human-readable source dataset, study, or derivation rule.
- `note::String`: concise factual note describing empirical scope, cross-taxon proxy
  transfer, expert elicitation basis, or illustrative placeholder status.

Throws [`KGSchemaError`](@ref) if `grade`, `uncertainty_axis`, or `gap_class` falls
outside `ModelProvenance`'s controlled vocabularies.
"""
struct EntryProvenance
    grade::Symbol
    uncertainty_axis::Symbol
    gap_class::Union{Nothing, Symbol}
    citation_key::String
    doi::String
    source::String
    note::String

    function EntryProvenance(
            grade::Symbol,
            uncertainty_axis::Symbol,
            gap_class::Union{Nothing, Symbol},
            citation_key::AbstractString,
            doi::AbstractString,
            source::AbstractString,
            note::AbstractString,
        )
        grade in VALID_EVIDENCE_GRADES || throw(
            KGSchemaError(
                "Invalid EntryProvenance grade :$(grade); must be one of $(VALID_EVIDENCE_GRADES)",
            ),
        )
        uncertainty_axis in VALID_UNCERTAINTY_AXES || throw(
            KGSchemaError(
                "Invalid EntryProvenance uncertainty_axis :$(uncertainty_axis); must be one of $(VALID_UNCERTAINTY_AXES)",
            ),
        )
        resolved_gap = if gap_class === nothing
            grade === :knowledge_gap ? :parametric : nothing
        else
            gap_class in VALID_GAP_CLASSES || throw(
                KGSchemaError(
                    "Invalid EntryProvenance gap_class :$(gap_class); must be one of $(VALID_GAP_CLASSES)",
                ),
            )
            gap_class
        end
        return new(
            grade,
            uncertainty_axis,
            resolved_gap,
            String(citation_key),
            String(doi),
            String(source),
            String(note),
        )
    end
end

function EntryProvenance(;
        grade::Symbol,
        citation_key::AbstractString = "",
        doi::AbstractString = "",
        source::AbstractString = "",
        uncertainty_axis::Symbol = :epistemic,
        gap_class::Union{Nothing, Symbol} = nothing,
        note::AbstractString = "",
    )
    return EntryProvenance(
        grade,
        uncertainty_axis,
        gap_class,
        citation_key,
        doi,
        source,
        note,
    )
end

function EntryProvenance(
        grade::Symbol;
        citation_key::AbstractString = "",
        doi::AbstractString = "",
        source::AbstractString = "",
        uncertainty_axis::Symbol = :epistemic,
        gap_class::Union{Nothing, Symbol} = nothing,
        note::AbstractString = "",
    )
    return EntryProvenance(
        grade,
        uncertainty_axis,
        gap_class,
        citation_key,
        doi,
        source,
        note,
    )
end

function Base.:(==)(a::EntryProvenance, b::EntryProvenance)
    return a.grade === b.grade &&
        a.uncertainty_axis === b.uncertainty_axis &&
        a.gap_class === b.gap_class &&
        a.citation_key == b.citation_key &&
        a.doi == b.doi &&
        a.source == b.source &&
        a.note == b.note
end

function Base.hash(p::EntryProvenance, h::UInt)
    h = hash(:EntryProvenance, h)
    h = hash(p.grade, h)
    h = hash(p.uncertainty_axis, h)
    h = hash(p.gap_class, h)
    h = hash(p.citation_key, h)
    h = hash(p.doi, h)
    h = hash(p.source, h)
    return hash(p.note, h)
end

function Base.show(io::IO, p::EntryProvenance)
    print(io, "EntryProvenance(:", p.grade)
    if p.gap_class !== nothing
        print(io, ", gap_class=:", p.gap_class)
    end
    if !isempty(p.citation_key)
        print(io, ", citation_key=", repr(p.citation_key))
    end
    if !isempty(p.doi)
        print(io, ", doi=", repr(p.doi))
    end
    print(io, ")")
    return nothing
end

@inline function _evidence_grade_rank(grade::Symbol)::Int
    grade === :empirical && return 1
    grade === :meta_analysis && return 2
    grade === :proxy_taxon && return 3
    grade === :expert_elicitation && return 4
    return 5
end

function _combine_premise_provenance(
        premises::Vector{EntryProvenance},
        predicate::Symbol,
    )::EntryProvenance
    if isempty(premises)
        return EntryProvenance(;
            grade = :expert_elicitation,
            uncertainty_axis = :epistemic,
            citation_key = "DatalogDerivation",
            source = "Datalog derivation",
            note = "Derived via stratified Datalog rule :$(predicate)",
        )
    end

    worst_grade = premises[1].grade
    worst_rank = _evidence_grade_rank(worst_grade)
    has_aleatory = false
    has_epistemic = false
    has_mixed = false
    chosen_gap::Union{Nothing, Symbol} = nothing
    cites = String[]
    seen_cites = Set{String}()
    dois = String[]
    seen_dois = Set{String}()

    for p in premises
        r = _evidence_grade_rank(p.grade)
        if r > worst_rank
            worst_rank = r
            worst_grade = p.grade
        end
        if p.uncertainty_axis === :mixed
            has_mixed = true
        elseif p.uncertainty_axis === :aleatory
            has_aleatory = true
        else
            has_epistemic = true
        end
        if p.gap_class !== nothing && chosen_gap === nothing
            chosen_gap = p.gap_class
        end
        if !isempty(p.citation_key) && !(p.citation_key in seen_cites)
            push!(seen_cites, p.citation_key)
            push!(cites, p.citation_key)
        end
        if !isempty(p.doi) && !(p.doi in seen_dois)
            push!(seen_dois, p.doi)
            push!(dois, p.doi)
        end
    end

    axis = if has_mixed || (has_aleatory && has_epistemic)
        :mixed
    elseif has_aleatory
        :aleatory
    else
        :epistemic
    end

    resolved_gap = worst_grade === :knowledge_gap ?
        (chosen_gap === nothing ? :structural : chosen_gap) :
        chosen_gap

    cite_str = isempty(cites) ? "DatalogDerivation" :
        join(cites[1:min(length(cites), 3)], ";")
    doi_str = isempty(dois) ? "" : dois[1]

    return EntryProvenance(;
        grade = worst_grade,
        uncertainty_axis = axis,
        gap_class = resolved_gap,
        citation_key = cite_str,
        doi = doi_str,
        source = "Datalog derivation",
        note = "Derived via stratified Datalog rule :$(predicate) (conservative weakest-premise grade across $(length(premises)) premise(s))",
    )
end
