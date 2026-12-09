# Declarative SHACL-inspired data-contract validation for EcoKnowledgeGraph.

"""
    RelationConstraint(relation::Symbol;
                       min_count::Int = 0,
                       max_count::Union{Nothing, Int} = nothing,
                       target_kind::Union{Nothing, Symbol} = nothing)

Cardinality and target-kind constraint on outgoing relation `relation` for entities
matched by a [`NodeShape`](@ref).
"""
struct RelationConstraint
    relation::Symbol
    min_count::Int
    max_count::Union{Nothing, Int}
    target_kind::Union{Nothing, Symbol}
    function RelationConstraint(
            relation::Symbol;
            min_count::Int = 0,
            max_count::Union{Nothing, Int} = nothing,
            target_kind::Union{Nothing, Symbol} = nothing,
        )
        min_count >= 0 ||
            throw(KGValidationError("RelationConstraint min_count must be >= 0, got $(min_count)"))
        if max_count !== nothing && max_count < min_count
            throw(
                KGValidationError(
                    "RelationConstraint max_count ($(max_count)) < min_count ($(min_count))",
                ),
            )
        end
        return new(relation, min_count, max_count, target_kind)
    end
end

"""
    PropertyConstraint(property::Symbol;
                       min_count::Int = 0,
                       max_count::Int = 1,
                       value_type::Type = Any,
                       min_value::Union{Nothing, Real} = nothing,
                       max_value::Union{Nothing, Real} = nothing,
                       allowed_values = nothing)

Presence, type, numeric-range, and allowed-vocabulary constraint on property `property`
for entities matched by a [`NodeShape`](@ref).
"""
struct PropertyConstraint
    property::Symbol
    min_count::Int
    max_count::Int
    value_type::Type
    min_value::Union{Nothing, Float64}
    max_value::Union{Nothing, Float64}
    allowed_values::Union{Nothing, Vector{Any}}
    function PropertyConstraint(
            property::Symbol;
            min_count::Int = 0,
            max_count::Int = 1,
            value_type::Type = Any,
            min_value::Union{Nothing, Real} = nothing,
            max_value::Union{Nothing, Real} = nothing,
            allowed_values = nothing,
        )
        min_count >= 0 ||
            throw(KGValidationError("PropertyConstraint min_count must be >= 0, got $(min_count)"))
        max_count >= min_count || throw(
            KGValidationError(
                "PropertyConstraint max_count ($(max_count)) < min_count ($(min_count))",
            ),
        )
        lo = min_value === nothing ? nothing : Float64(min_value)
        hi = max_value === nothing ? nothing : Float64(max_value)
        if lo !== nothing && hi !== nothing && lo > hi
            throw(
                KGValidationError(
                    "PropertyConstraint :$(property) min_value ($(lo)) > max_value ($(hi))",
                ),
            )
        end
        allowed = allowed_values === nothing ? nothing : Any[v for v in allowed_values]
        return new(property, min_count, max_count, value_type, lo, hi, allowed)
    end
end

"""
    NodeShape(target_kind::Symbol;
              relations::AbstractVector{RelationConstraint} = RelationConstraint[],
              properties::AbstractVector{PropertyConstraint} = PropertyConstraint[],
              description::AbstractString = "")

SHACL-inspired shape constraining every entity of kind `target_kind` in an
[`EcoKnowledgeGraph`](@ref).
"""
struct NodeShape
    target_kind::Symbol
    relations::Vector{RelationConstraint}
    properties::Vector{PropertyConstraint}
    description::String
    function NodeShape(
            target_kind::Symbol;
            relations::AbstractVector{RelationConstraint} = RelationConstraint[],
            properties::AbstractVector{PropertyConstraint} = PropertyConstraint[],
            description::AbstractString = "",
        )
        return new(
            target_kind,
            RelationConstraint[r for r in relations],
            PropertyConstraint[p for p in properties],
            String(description),
        )
    end
end

"""
    ValidationSchema(shapes::AbstractVector{NodeShape};
                     require_provenance::Bool = false)

Collection of [`NodeShape`](@ref) data contracts evaluated against an
[`EcoKnowledgeGraph`](@ref) by [`validate_graph`](@ref). When `require_provenance == true`,
[`validate_graph`](@ref) additionally requires every entity and every directed edge to
carry a non-`nothing` [`EntryProvenance`](@ref).
"""
struct ValidationSchema
    shapes::Vector{NodeShape}
    require_provenance::Bool
    function ValidationSchema(
            shapes::AbstractVector{NodeShape};
            require_provenance::Bool = false,
        )
        return new(NodeShape[s for s in shapes], require_provenance)
    end
end

"""
    validation_schema(schema::EcoSchema;
                      require_provenance::Bool = schema.require_provenance)
        -> ValidationSchema

Automatically derive a [`ValidationSchema`](@ref) from an [`EcoSchema`](@ref):
- Every [`PropertySpec`](@ref) becomes a [`PropertyConstraint`](@ref) enforcing
  `required`, `value_type`, `min_value`, `max_value`, and `allowed_values`.
- Every [`RelationSpec`](@ref) with a concrete `domain` and `range` becomes a
  [`RelationConstraint`](@ref) enforcing `target_kind = range`.
- Inherits `require_provenance` from `schema.require_provenance` unless overridden.
"""
function validation_schema(
        schema::EcoSchema;
        require_provenance::Bool = schema.require_provenance,
    )::ValidationSchema
    rels_by_kind = Dict{Symbol, Vector{RelationConstraint}}()
    props_by_kind = Dict{Symbol, Vector{PropertyConstraint}}()

    for r in schema.relations
        r.domain === :Any && continue
        rc = RelationConstraint(
            r.name;
            min_count = 0,
            max_count = nothing,
            target_kind = r.range === :Any ? nothing : r.range,
        )
        push!(get!(Vector{RelationConstraint}, rels_by_kind, r.domain), rc)
    end

    for p in schema.properties
        p.domain === :Any && continue
        pc = PropertyConstraint(
            p.name;
            min_count = p.required ? 1 : 0,
            max_count = 1,
            value_type = p.value_type,
            min_value = p.min_value,
            max_value = p.max_value,
            allowed_values = p.allowed_values,
        )
        push!(get!(Vector{PropertyConstraint}, props_by_kind, p.domain), pc)
    end

    shapes = NodeShape[]
    for espec in schema.entities
        rc_list = get(rels_by_kind, espec.kind, RelationConstraint[])
        pc_list = get(props_by_kind, espec.kind, PropertyConstraint[])
        if !isempty(rc_list) || !isempty(pc_list)
            push!(
                shapes,
                NodeShape(
                    espec.kind;
                    relations = rc_list,
                    properties = pc_list,
                    description = espec.description,
                ),
            )
        end
    end
    return ValidationSchema(shapes; require_provenance = require_provenance)
end

"""
    ValidationViolation(entity_id::Symbol, shape_kind::Symbol,
                        constraint_name::Symbol, message::String)

Single SHACL-style data-contract violation produced by [`validate_graph`](@ref).
"""
struct ValidationViolation
    entity_id::Symbol
    shape_kind::Symbol
    constraint_name::Symbol
    message::String
end

function Base.show(io::IO, v::ValidationViolation)
    print(
        io,
        "ValidationViolation(:",
        v.entity_id,
        " [:",
        v.shape_kind,
        ".",
        v.constraint_name,
        "]: ",
        v.message,
        ")",
    )
    return nothing
end

"""
    ValidationReport(conforms::Bool, violations::Vector{ValidationViolation},
                     checked_entities::Int)

Summary report returned by [`validate_graph`](@ref). `conforms` is `true` if and only if
`isempty(violations)`.
"""
struct ValidationReport
    conforms::Bool
    violations::Vector{ValidationViolation}
    checked_entities::Int
end

function Base.show(io::IO, r::ValidationReport)
    print(
        io,
        "ValidationReport(conforms=",
        r.conforms,
        ", violations=",
        length(r.violations),
        ", checked_entities=",
        r.checked_entities,
        ")",
    )
    return nothing
end

function _check_property_value!(
        violations::Vector{ValidationViolation},
        ent::EcoEntity,
        shape_kind::Symbol,
        pc::PropertyConstraint,
        val,
    )::Nothing
    if !(val isa pc.value_type)
        push!(
            violations,
            ValidationViolation(
                ent.id,
                shape_kind,
                pc.property,
                "Property :$(pc.property) on :$(ent.id) has value $(repr(val)) of type $(typeof(val)), expected $(pc.value_type)",
            ),
        )
        return nothing
    end
    if pc.min_value !== nothing || pc.max_value !== nothing
        if !(val isa Real) || val isa Bool
            push!(
                violations,
                ValidationViolation(
                    ent.id,
                    shape_kind,
                    pc.property,
                    "Property :$(pc.property) on :$(ent.id) has non-numeric value $(repr(val)) for range check",
                ),
            )
        else
            vf = Float64(val)
            if pc.min_value !== nothing && vf < pc.min_value
                push!(
                    violations,
                    ValidationViolation(
                        ent.id,
                        shape_kind,
                        pc.property,
                        "Property :$(pc.property) on :$(ent.id) = $(val) is below min_value $(pc.min_value)",
                    ),
                )
            end
            if pc.max_value !== nothing && vf > pc.max_value
                push!(
                    violations,
                    ValidationViolation(
                        ent.id,
                        shape_kind,
                        pc.property,
                        "Property :$(pc.property) on :$(ent.id) = $(val) exceeds max_value $(pc.max_value)",
                    ),
                )
            end
        end
    end
    if pc.allowed_values !== nothing && !(val in pc.allowed_values)
        push!(
            violations,
            ValidationViolation(
                ent.id,
                shape_kind,
                pc.property,
                "Property :$(pc.property) on :$(ent.id) = $(repr(val)) not in allowed_values $(pc.allowed_values)",
            ),
        )
    end
    return nothing
end

"""
    validate_graph(g::EcoKnowledgeGraph, vschema::ValidationSchema) -> ValidationReport
    validate_graph(g::EcoKnowledgeGraph) -> ValidationReport

Validate `g` against every [`NodeShape`](@ref) in `vschema` (or against
[`validation_schema`](@ref)`(g.schema)` when `vschema` is omitted).

Checks missing required links, cardinality limits, target entity kinds, missing required
properties, value types, inclusive numeric ranges, and allowed vocabularies.
"""
function validate_graph(
        g::EcoKnowledgeGraph,
        vschema::ValidationSchema,
    )::ValidationReport
    violations = ValidationViolation[]
    checked = 0

    for shape in vschema.shapes
        targets = shape.target_kind === :Any ? entities(g) :
            entities(g; kind = shape.target_kind)
        for ent in targets
            checked += 1
            for rc in shape.relations
                tgts = neighbors(g, ent.id, rc.relation)
                cnt = length(tgts)
                if cnt < rc.min_count
                    push!(
                        violations,
                        ValidationViolation(
                            ent.id,
                            shape.target_kind,
                            rc.relation,
                            "Entity :$(ent.id) has $(cnt) :$(rc.relation) link(s), fewer than min_count = $(rc.min_count)",
                        ),
                    )
                end
                if rc.max_count !== nothing && cnt > rc.max_count
                    push!(
                        violations,
                        ValidationViolation(
                            ent.id,
                            shape.target_kind,
                            rc.relation,
                            "Entity :$(ent.id) has $(cnt) :$(rc.relation) link(s), exceeding max_count = $(rc.max_count)",
                        ),
                    )
                end
                if rc.target_kind !== nothing
                    for dst_id in tgts
                        dst_ent = g.entities[dst_id]
                        if dst_ent.kind !== rc.target_kind
                            push!(
                                violations,
                                ValidationViolation(
                                    ent.id,
                                    shape.target_kind,
                                    rc.relation,
                                    "Entity :$(ent.id) links via :$(rc.relation) to :$(dst_id) of kind :$(dst_ent.kind), expected :$(rc.target_kind)",
                                ),
                            )
                        end
                    end
                end
            end

            for pc in shape.properties
                has_p = haskey(ent.properties, pc.property)
                cnt = has_p ? 1 : 0
                if cnt < pc.min_count
                    push!(
                        violations,
                        ValidationViolation(
                            ent.id,
                            shape.target_kind,
                            pc.property,
                            "Entity :$(ent.id) is missing required property :$(pc.property)",
                        ),
                    )
                elseif cnt > pc.max_count
                    push!(
                        violations,
                        ValidationViolation(
                            ent.id,
                            shape.target_kind,
                            pc.property,
                            "Entity :$(ent.id) has property :$(pc.property), exceeding max_count = $(pc.max_count)",
                        ),
                    )
                elseif has_p
                    _check_property_value!(
                        violations,
                        ent,
                        shape.target_kind,
                        pc,
                        ent.properties[pc.property],
                    )
                end
            end
        end
    end

    if vschema.require_provenance
        for id in g.entity_order
            ent = g.entities[id]
            if ent.provenance === nothing
                push!(
                    violations,
                    ValidationViolation(
                        ent.id,
                        ent.kind,
                        :provenance,
                        "Entity :$(ent.id) is missing required EntryProvenance",
                    ),
                )
            end
        end
        for e in g.edges
            if e.provenance === nothing
                s_kind = g.entities[e.subject].kind
                push!(
                    violations,
                    ValidationViolation(
                        e.subject,
                        s_kind,
                        :provenance,
                        "Edge (:$(e.subject) --:$(e.relation)--> :$(e.object)) is missing required EntryProvenance",
                    ),
                )
            end
        end
    end

    return ValidationReport(isempty(violations), violations, checked)
end

function validate_graph(g::EcoKnowledgeGraph)::ValidationReport
    s = g.schema
    s === nothing &&
        throw(KGSchemaError("Graph :$(g.name) has no attached EcoSchema; pass a ValidationSchema explicitly"))
    return validate_graph(g, validation_schema(s))
end
