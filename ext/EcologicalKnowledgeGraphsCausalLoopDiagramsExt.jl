module EcologicalKnowledgeGraphsCausalLoopDiagramsExt

using CausalLoopDiagrams: CausalLoopDiagram, INDETERMINATE, NEGATIVE, NO_EFFECT, POSITIVE,
    RankedCausalLoopDiagram, RankedLinkSpec, add_factor!, add_link!,
    ranked_causal_loop_diagram, ranked_link
using EcologicalKnowledgeGraphs: BBNetModel, EcoKnowledgeGraph, entities

function _to_causal_loop_diagram(model::BBNetModel)::CausalLoopDiagram
    cld = CausalLoopDiagram()
    for id in model.node_ids
        add_factor!(cld, id)
    end
    n = length(model.node_ids)
    for i in 1:n, j in 1:n
        w = model.interaction_matrix[i, j]
        w === nothing && continue
        pol = w > 0 ? POSITIVE : (w < 0 ? NEGATIVE : NO_EFFECT)
        add_link!(cld, model.node_ids[i], model.node_ids[j], pol)
    end
    return cld
end

function _to_causal_loop_diagram(
        g::EcoKnowledgeGraph;
        positive_relations = (:facilitates,),
        negative_relations = (:suppresses, :feeds_on),
        indeterminate_relations = (:competes_with,),
        kind::Union{Nothing, Symbol} = nothing,
    )::CausalLoopDiagram
    pos_set = Set{Symbol}(Symbol(r) for r in positive_relations)
    neg_set = Set{Symbol}(Symbol(r) for r in negative_relations)
    ind_set = Set{Symbol}(Symbol(r) for r in indeterminate_relations)

    cld = CausalLoopDiagram()
    allowed_nodes = Set{Symbol}()
    for ent in entities(g; kind = kind)
        add_factor!(cld, ent.id)
        push!(allowed_nodes, ent.id)
    end
    for e in g.edges
        (e.subject in allowed_nodes && e.object in allowed_nodes) || continue
        if e.relation in pos_set
            add_link!(cld, e.subject, e.object, POSITIVE)
        elseif e.relation in neg_set
            add_link!(cld, e.subject, e.object, NEGATIVE)
        elseif e.relation in ind_set
            add_link!(cld, e.subject, e.object, INDETERMINATE)
        end
    end
    return cld
end

@inline function _scale_rank_to_3(w::Int)::Int
    w == 0 && return 0
    a = abs(w)
    r = a >= 3 ? 3 : a
    return w > 0 ? r : -r
end

function _to_ranked_causal_loop_diagram(
        model::BBNetModel;
        scale_to_3::Bool = false,
        scope::Symbol = :target,
    )::RankedCausalLoopDiagram
    n = length(model.node_ids)
    links = RankedLinkSpec[]
    for i in 1:n, j in 1:n
        w = model.interaction_matrix[i, j]
        w === nothing && continue
        rk = scale_to_3 ? _scale_rank_to_3(w) : w
        push!(links, ranked_link(model.node_ids[i], model.node_ids[j], rk; scope = scope))
    end
    max_r = scale_to_3 ? 3 : 4
    return ranked_causal_loop_diagram(
        links;
        factors = model.node_ids,
        max_rank = max_r,
        scope = scope,
    )
end

end # module EcologicalKnowledgeGraphsCausalLoopDiagramsExt
