# Per-entry provenance accessors, mutators, completeness auditing, and Tables.jl summaries.

"""
    entity_provenance(g::EcoKnowledgeGraph, id::Symbol) -> Union{Nothing, EntryProvenance}

Return the [`EntryProvenance`](@ref) attached to entity `id` in `g`, or `nothing` if
unattributed. Throws [`KGSchemaError`](@ref) if `id` does not exist in `g`.
"""
function entity_provenance(
        g::EcoKnowledgeGraph,
        id::Symbol,
    )::Union{Nothing, EntryProvenance}
    return entity(g, id).provenance
end

"""
    edge_provenance(g::EcoKnowledgeGraph, edge::EcoEdge) -> Union{Nothing, EntryProvenance}
    edge_provenance(g::EcoKnowledgeGraph, subject::Symbol, relation::Symbol,
                    object::Symbol) -> Union{Nothing, EntryProvenance}

Return the live [`EntryProvenance`](@ref) attached to `edge` (or `(subject, relation,
object)`) in `g`, or `nothing` if unattributed. Throws [`KGSchemaError`](@ref) if the
directed relation does not exist in `g`.
"""
function edge_provenance(
        g::EcoKnowledgeGraph,
        subject::Symbol,
        relation::Symbol,
        object::Symbol,
    )::Union{Nothing, EntryProvenance}
    idx = get(g.edge_index, (subject, relation, object), 0)
    idx == 0 && throw(
        KGSchemaError(
            "Unknown relation (:$(subject) --:$(relation)--> :$(object)) in graph :$(g.name)",
        ),
    )
    return g.edges[idx].provenance
end

function edge_provenance(
        g::EcoKnowledgeGraph,
        edge::EcoEdge,
    )::Union{Nothing, EntryProvenance}
    return edge_provenance(g, edge.subject, edge.relation, edge.object)
end

"""
    set_entity_provenance!(g::EcoKnowledgeGraph, id::Symbol,
                           prov::EntryProvenance) -> EcoEntity

Attach or replace [`EntryProvenance`](@ref) `prov` on entity `id` in `g` and return the
updated [`EcoEntity`](@ref). Throws [`KGSchemaError`](@ref) if `id` does not exist in `g`.
"""
function set_entity_provenance!(
        g::EcoKnowledgeGraph,
        id::Symbol,
        prov::EntryProvenance,
    )::EcoEntity
    ent = entity(g, id)
    updated = EcoEntity(ent.id, ent.kind, ent.label, ent.properties, prov)
    g.entities[id] = updated
    return updated
end

"""
    set_edge_provenance!(g::EcoKnowledgeGraph, subject::Symbol, relation::Symbol,
                         object::Symbol, prov::EntryProvenance) -> EcoEdge

Attach or replace [`EntryProvenance`](@ref) `prov` on directed edge
`subject --relation--> object` in `g` and return the updated [`EcoEdge`](@ref). Throws
[`KGSchemaError`](@ref) if the directed edge does not exist in `g`.
"""
function set_edge_provenance!(
        g::EcoKnowledgeGraph,
        subject::Symbol,
        relation::Symbol,
        object::Symbol,
        prov::EntryProvenance,
    )::EcoEdge
    idx = get(g.edge_index, (subject, relation, object), 0)
    idx == 0 && throw(
        KGSchemaError(
            "Unknown relation (:$(subject) --:$(relation)--> :$(object)) in graph :$(g.name)",
        ),
    )
    old = g.edges[idx]
    updated = EcoEdge(old.subject, old.relation, old.object, old.properties, prov)
    g.edges[idx] = updated
    return updated
end

"""
    ProvenanceAudit

Completeness and evidence-grade breakdown produced by [`provenance_audit`](@ref) for an
[`EcoKnowledgeGraph`](@ref).

# Fields
- `graph_name::Symbol`: name of the audited graph.
- `total_entities::Int`: total number of entities in the graph.
- `attributed_entities::Int`: count of entities with non-`nothing` [`EntryProvenance`](@ref).
- `unattributed_entities::Vector{Symbol}`: entity IDs lacking [`EntryProvenance`](@ref).
- `total_edges::Int`: total number of directed edges in the graph.
- `attributed_edges::Int`: count of edges with non-`nothing` [`EntryProvenance`](@ref).
- `unattributed_edges::Vector{Tuple{Symbol, Symbol, Symbol}}`: `(subject, relation, object)`
  triples lacking [`EntryProvenance`](@ref).
- `entity_grade_counts::Dict{Symbol, Int}`: entity counts keyed by all five
  `ModelProvenance.VALID_EVIDENCE_GRADES`.
- `edge_grade_counts::Dict{Symbol, Int}`: edge counts keyed by all five
  `ModelProvenance.VALID_EVIDENCE_GRADES`.
- `gap_class_counts::Dict{Symbol, Int}`: combined entity + edge counts keyed by all four
  `ModelProvenance.VALID_GAP_CLASSES`.
- `complete::Bool`: `true` if and only if every entity and every edge carries
  [`EntryProvenance`](@ref).
"""
struct ProvenanceAudit
    graph_name::Symbol
    total_entities::Int
    attributed_entities::Int
    unattributed_entities::Vector{Symbol}
    total_edges::Int
    attributed_edges::Int
    unattributed_edges::Vector{Tuple{Symbol, Symbol, Symbol}}
    entity_grade_counts::Dict{Symbol, Int}
    edge_grade_counts::Dict{Symbol, Int}
    gap_class_counts::Dict{Symbol, Int}
    complete::Bool
end

function Base.show(io::IO, a::ProvenanceAudit)
    print(
        io,
        "ProvenanceAudit(:",
        a.graph_name,
        ", entities=",
        a.attributed_entities,
        "/",
        a.total_entities,
        ", edges=",
        a.attributed_edges,
        "/",
        a.total_edges,
        ", complete=",
        a.complete,
        ")",
    )
    return nothing
end

"""
    provenance_audit(g::EcoKnowledgeGraph) -> ProvenanceAudit

Audit per-entry [`EntryProvenance`](@ref) coverage across every entity and every directed
edge in `g`, tallying counts for all five `ModelProvenance.VALID_EVIDENCE_GRADES` and all
four `ModelProvenance.VALID_GAP_CLASSES`, and listing any unattributed entries.
"""
function provenance_audit(g::EcoKnowledgeGraph)::ProvenanceAudit
    ent_counts = Dict{Symbol, Int}(gr => 0 for gr in VALID_EVIDENCE_GRADES)
    edge_counts = Dict{Symbol, Int}(gr => 0 for gr in VALID_EVIDENCE_GRADES)
    gap_counts = Dict{Symbol, Int}(gc => 0 for gc in VALID_GAP_CLASSES)

    unattr_ents = Symbol[]
    attr_ents = 0
    for id in g.entity_order
        ent = g.entities[id]
        p = ent.provenance
        if p === nothing
            push!(unattr_ents, id)
        else
            attr_ents += 1
            ent_counts[p.grade] = ent_counts[p.grade] + 1
            if p.gap_class !== nothing
                gap_counts[p.gap_class] = gap_counts[p.gap_class] + 1
            end
        end
    end

    unattr_edges = Tuple{Symbol, Symbol, Symbol}[]
    attr_edges = 0
    for e in g.edges
        p = e.provenance
        if p === nothing
            push!(unattr_edges, (e.subject, e.relation, e.object))
        else
            attr_edges += 1
            edge_counts[p.grade] = edge_counts[p.grade] + 1
            if p.gap_class !== nothing
                gap_counts[p.gap_class] = gap_counts[p.gap_class] + 1
            end
        end
    end

    total_ents = length(g.entity_order)
    total_edges = length(g.edges)
    complete = (attr_ents == total_ents) && (attr_edges == total_edges)

    return ProvenanceAudit(
        g.name,
        total_ents,
        attr_ents,
        unattr_ents,
        total_edges,
        attr_edges,
        unattr_edges,
        ent_counts,
        edge_counts,
        gap_counts,
        complete,
    )
end

"""
    assert_complete_provenance(g::EcoKnowledgeGraph) -> ProvenanceAudit

Verify that every entity and every edge in `g` carries a non-`nothing`
[`EntryProvenance`](@ref). Returns the [`ProvenanceAudit`](@ref) if complete, or throws
[`KGValidationError`](@ref) listing the first offending unattributed entities and edges.
"""
function assert_complete_provenance(g::EcoKnowledgeGraph)::ProvenanceAudit
    audit = provenance_audit(g)
    if !audit.complete
        parts = String[]
        if !isempty(audit.unattributed_entities)
            sample = audit.unattributed_entities[1:min(length(audit.unattributed_entities), 5)]
            push!(
                parts,
                "$(length(audit.unattributed_entities)) unattributed entity/entities (first: $(join(string.(sample), ", ")))",
            )
        end
        if !isempty(audit.unattributed_edges)
            sample = audit.unattributed_edges[1:min(length(audit.unattributed_edges), 5)]
            fmt = String["(:$(s) --:$(r)--> :$(o))" for (s, r, o) in sample]
            push!(
                parts,
                "$(length(audit.unattributed_edges)) unattributed edge(s) (first: $(join(fmt, ", ")))",
            )
        end
        throw(
            KGValidationError(
                "Incomplete per-entry provenance in graph :$(g.name): " *
                    join(parts, "; "),
            ),
        )
    end
    return audit
end

const _PROVENANCE_SUMMARY_ROW = NamedTuple{
    (:grade, :entity_count, :entity_pct, :edge_count, :edge_pct, :total_count, :total_pct),
    Tuple{Symbol, Int, Float64, Int, Float64, Int, Float64},
}

"""
    provenance_summary_table(g::EcoKnowledgeGraph) -> Vector{NamedTuple}

Return a `Tables.jl`-compatible `Vector{NamedTuple}` summarising entity counts, entity
percentages, edge counts, edge percentages, total counts, and total percentages across all
five `ModelProvenance.VALID_EVIDENCE_GRADES`.
"""
function provenance_summary_table(g::EcoKnowledgeGraph)::Vector{_PROVENANCE_SUMMARY_ROW}
    audit = provenance_audit(g)
    n_ent = audit.total_entities
    n_edge = audit.total_edges
    n_tot = n_ent + n_edge

    rows = Vector{_PROVENANCE_SUMMARY_ROW}(undef, length(VALID_EVIDENCE_GRADES))
    for (i, gr) in enumerate(VALID_EVIDENCE_GRADES)
        ec = audit.entity_grade_counts[gr]
        rc = audit.edge_grade_counts[gr]
        tc = ec + rc
        epct = n_ent == 0 ? 0.0 : round(100.0 * ec / n_ent; digits = 2)
        rpct = n_edge == 0 ? 0.0 : round(100.0 * rc / n_edge; digits = 2)
        tpct = n_tot == 0 ? 0.0 : round(100.0 * tc / n_tot; digits = 2)
        rows[i] = (
            grade = gr,
            entity_count = ec,
            entity_pct = epct,
            edge_count = rc,
            edge_pct = rpct,
            total_count = tc,
            total_pct = tpct,
        )
    end
    return rows
end
