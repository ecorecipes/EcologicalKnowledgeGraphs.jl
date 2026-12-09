using Tables: Tables

@testset "Core graph, schema, tabular, SHACL validation, and path queries" begin
    @testset "EcoSchema construction and error checks" begin
        s = EcoSchema(
            :test_schema,
            [EntitySpec(:Species; description = "Taxon"), EntitySpec(:Habitat)],
            [
                RelationSpec(:feeds_on, :Species, :Species),
                RelationSpec(:competes_with, :Species, :Species; symmetric = true),
                RelationSpec(:inhabits, :Species, :Habitat),
            ],
            [
                PropertySpec(:size_cm, :Species, Float64; required = true, min_value = 0.0, max_value = 1000.0),
                PropertySpec(:status, :Species, String; allowed_values = ["LC", "VU", "EN"]),
            ];
            base_iri = "https://ecorecipes.org/test/",
        )
        @test s.name === :test_schema
        @test length(s.entities) == 2
        @test length(s.relations) == 3
        @test length(s.properties) == 2
        @test occursin("EcoSchema(:test_schema", string(s))

        @test_throws KGSchemaError EcoSchema(
            :dup, [EntitySpec(:A), EntitySpec(:A)], RelationSpec[], PropertySpec[],
        )
        @test_throws KGSchemaError EcoSchema(
            :bad_rel,
            [EntitySpec(:A)],
            [RelationSpec(:r, :A, :MissingKind)],
            PropertySpec[],
        )
        @test_throws KGSchemaError PropertySpec(:x, :A, Float64; min_value = 10.0, max_value = 5.0)
        @test_throws KGSchemaError PropertySpec(:x, :A, String; allowed_values = String[])
    end

    @testset "Graph CRUD, symmetric edges, subgraph, summary, and entity_profile" begin
        schema = EcoSchema(
            :mini,
            [EntitySpec(:Species), EntitySpec(:Habitat)],
            [
                RelationSpec(:feeds_on, :Species, :Species),
                RelationSpec(:competes_with, :Species, :Species; symmetric = true),
                RelationSpec(:inhabits, :Species, :Habitat),
            ],
            [PropertySpec(:size_cm, :Species, Float64; required = true, min_value = 0.0)],
        )
        g = EcoKnowledgeGraph(:mini_web; schema = schema)
        add_entities!(
            g,
            [
                (:pred, :Species, "Predator", (size_cm = 120.0,)),
                (:herb_a, :Species, "Herbivore A", Dict(:size_cm => 12.0)),
                (:herb_b, :Species, "Herbivore B", [:size_cm => 10.0]),
                (:kelp, :Species, "Kelp", (size_cm = 150.0,)),
                (:reef, :Habitat, "Rocky Reef"),
            ],
        )
        @test has_entity(g, :pred)
        @test !has_entity(g, :missing_sp)
        @test length(entities(g)) == 5
        @test length(entities(g; kind = :Species)) == 4
        @test entity(g, :pred).properties[:size_cm] == 120.0
        @test_throws KGSchemaError entity(g, :ghost)
        @test_throws KGSchemaError add_entity!(g, :pred, :Habitat)
        @test_throws KGSchemaError add_entity!(g, :x, :UnknownKind; strict = true)

        add_relation!(g, :pred, :feeds_on, :herb_a; strict = true)
        add_relation!(g, :herb_a, :feeds_on, :kelp; strict = true)
        add_relation!(g, :herb_b, :feeds_on, :kelp; strict = true)
        add_relation!(g, :herb_a, :competes_with, :herb_b; strict = true)
        add_relation!(g, :kelp, :inhabits, :reef; strict = true)

        # Symmetric relation auto-creates reverse edge
        @test has_relation(g, :herb_a, :competes_with, :herb_b)
        @test has_relation(g, :herb_b, :competes_with, :herb_a)
        @test_throws KGSchemaError add_relation!(g, :reef, :feeds_on, :kelp; strict = true)
        @test_throws KGSchemaError add_relation!(g, :pred, :feeds_on, :ghost)

        @test neighbors(g, :pred, :feeds_on) == [:herb_a]
        @test sort(predecessors(g, :kelp, :feeds_on)) == [:herb_a, :herb_b]

        prof = entity_profile(g, :herb_a)
        @test prof.entity.id === :herb_a
        @test length(prof.outgoing) == 2 # feeds_on kelp, competes_with herb_b
        @test length(prof.incoming) == 2 # feeds_on from pred, competes_with from herb_b

        sub = subgraph(g; relations = [:feeds_on], include_isolated = false)
        @test length(entities(sub)) == 4
        @test !has_entity(sub, :reef)
        @test length(relations(sub)) == 3

        sm = graph_summary(g)
        @test sm.n_entities == 5
        @test sm.n_relations == 6
        @test sm.entity_counts[:Species] == 4
        @test sm.has_schema

        g_copy = copy(g)
        @test remove_relation!(g_copy, :pred, :feeds_on, :herb_a)
        @test !has_relation(g_copy, :pred, :feeds_on, :herb_a)
        @test !remove_relation!(g_copy, :pred, :feeds_on, :herb_a)
        @test remove_entity!(g_copy, :kelp)
        @test !has_entity(g_copy, :kelp)
        @test !has_relation(g_copy, :herb_a, :feeds_on, :kelp)
        @test has_entity(g, :kelp) # original untouched
    end

    @testset "Tables.jl survey ingestion & export" begin
        g = EcoKnowledgeGraph(:survey_test)
        add_entity!(g, :cod, :Species; label = "Atlantic Cod")
        add_entity!(g, :herring, :Species; label = "Atlantic Herring")

        rows = [
            (obs_id = 1, sp = "cod", site = "Bell Rock", count = 18, note = "trawl"),
            (obs_id = 2, sp = "herring", site = "Bell Rock", count = 250, note = missing),
            (obs_id = 3, sp = "mackerel", site = "Arbroath", count = 42, note = "visual"),
        ]
        mapping = TableMapping(
            :Observation,
            :obs_id;
            id_prefix = "obs_",
            label_col = :site,
            relations = [
                EntityRefCol(:observed_species, :sp; target_kind = :Species, create_missing = true),
            ],
            properties = [
                PropertyCol(:site, :site),
                PropertyCol(:count, :count),
                PropertyCol(:note, :note),
            ],
        )
        rep = ingest_table!(g, rows, mapping)
        @test rep.rows_processed == 3
        @test rep.entities_added == 4 # 3 observations + 1 auto-created mackerel
        @test rep.relations_added == 3
        @test rep.skipped_missing == 1
        @test has_entity(g, :mackerel)
        @test neighbors(g, :obs_1, :observed_species) == [:cod]

        # Column-oriented Tables.jl table also works seamlessly
        col_tbl = (obs_id = [4], sp = ["cod"], site = ["Crail"], count = [9], note = ["quadrat"])
        rep2 = ingest_table!(g, col_tbl, mapping)
        @test rep2.rows_processed == 1
        @test has_entity(g, :obs_4)

        ent_tbl = export_entity_table(g, :Observation)
        @test Tables.istable(ent_tbl)
        @test length(ent_tbl) == 4
        @test ent_tbl[1].id === :obs_1
        @test ismissing(ent_tbl[2].note)

        rel_tbl = export_relation_table(g, :observed_species)
        @test Tables.istable(rel_tbl)
        @test length(rel_tbl) == 4
        @test rel_tbl[1].object === :cod
    end

    @testset "Declarative SHACL-inspired ValidationSchema" begin
        g = EcoKnowledgeGraph(:contract_test)
        add_entity!(g, :sp1, :Species; label = "Valid Species")
        add_entity!(g, :hab1, :Habitat; label = "Reef")
        add_entity!(
            g,
            :obs_ok,
            :Observation;
            properties = (count = 15, infection_pct = 40, stage = "early"),
        )
        add_relation!(g, :obs_ok, :observed_species, :sp1)

        vschema = ValidationSchema(
            [
                NodeShape(
                    :Observation;
                    relations = [
                        RelationConstraint(:observed_species; min_count = 1, max_count = 1, target_kind = :Species),
                    ],
                    properties = [
                        PropertyConstraint(:count; min_count = 1, value_type = Int, min_value = 0),
                        PropertyConstraint(:infection_pct; min_count = 1, value_type = Int, min_value = 0, max_value = 100),
                        PropertyConstraint(:stage; min_count = 1, value_type = String, allowed_values = ["healthy", "early", "severe"]),
                    ],
                ),
            ]
        )

        rep_ok = validate_graph(g, vschema)
        @test rep_ok.conforms
        @test isempty(rep_ok.violations)
        @test rep_ok.checked_entities == 1

        # Inject a deliberately broken observation violating EVERY constraint class
        add_entity!(
            g,
            :obs_bad,
            :Observation;
            properties = (count = -5, infection_pct = 135, stage = "invalid_stage"),
        )
        add_relation!(g, :obs_bad, :observed_species, :sp1)
        add_relation!(g, :obs_bad, :observed_species, :hab1) # max_count > 1 AND wrong target_kind!

        rep_bad = validate_graph(g, vschema)
        @test !rep_bad.conforms
        @test length(rep_bad.violations) == 5 # max_count, target_kind, count<0, inf>100, enum
    end

    @testset "Multi-hop PathExpr, cycles, filter_entities, and aggregate_by" begin
        g = EcoKnowledgeGraph(:path_test)
        for id in [:a, :b, :c, :d]
            add_entity!(g, id, :Node; properties = (group = id in (:a, :b) ? "G1" : "G2", val = 10))
        end
        add_relation!(g, :a, :link, :b)
        add_relation!(g, :b, :link, :c)
        add_relation!(g, :c, :link, :a) # deliberate cycle!
        add_relation!(g, :d, :other, :b)

        @test path_query(g, :a, one_or_more(:link)) == [:a, :b, :c]
        @test path_query(g, :d, zero_or_more(:link)) == [:d]
        @test path_query(g, :d, EdgeStep(:other) / EdgeStep(:link)) == [:c]
        @test path_query(g, :b, inv_step(:other) | EdgeStep(:link)) == [:c, :d]
        @test (:d, :c) in path_pairs(g, path_seq(:other, :link))

        g1 = filter_entities(g, :Node; group = "G1", val = x -> x >= 10)
        @test [e.id for e in g1] == [:a, :b]

        agg = aggregate_by(g, :Node, :group, :val; agg = sum)
        @test agg["G1"] == 20
        @test agg["G2"] == 20
    end
end
