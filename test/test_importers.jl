using Tables: Tables

@testset "Open-interchange KGX and GloBI importers & exporters" begin
    @testset "Biolink KGX import_kgx / export_kgx (IO, file, Tables.jl, round-trip)" begin
        nodes_tsv = join(
            [
                "id\tcategory\tname\tdescription\tprovided_by\txref\tsame_as\topt_temp_c\tscore_int\tis_probiotic\ttags",
                "NCBITaxon:29523\tbiolink:OrganismTaxon|biolink:NamedThing\tJanthinobacterium lividum\tAntifungal\\tskin\\nbacterium\tKG-Microbe\tGTDB:GCF_001|IMG:123\tENVO:skin_microbe\t15.5\t92\ttrue\tviolacein|cold_adapted",
                "NCBITaxon:109871\tbiolink:OrganismTaxon\tBatrachochytrium dendrobatidis\tAmphibian chytrid fungus\tKG-Microbe\tNCBITaxon:109871\t\t19.0\t88\tfalse\tpathogen",
                "CHEBI:16716\tbiolink:ChemicalEntity|biolink:SmallMolecule\tViolacein\tBisindole antifungal pigment\tMIBiG:4.0\tMIBiG:BGC0000830\t\t\t\t\tantifungal|alkaloid",
            ],
            "\n",
        ) * "\n"

        edges_tsv = join(
            [
                "subject\tpredicate\tobject\trelation\tprimary_knowledge_source\tknowledge_source\tpublications\tknowledge_level\tagent_type\tassay_score",
                "NCBITaxon:29523\tbiolink:inhibits\tNCBITaxon:109871\tRO:0002449\tinfores:woodhams_db\tinfores:kg_microbe\tDOI:10.1890/14-1837.1|PMID:26236851\tknowledge_assertion\tmanual_agent\t0.92",
                "NCBITaxon:29523\tbiolink:produces\tCHEBI:16716\tRO:0003000\tinfores:mibig\tinfores:kg_microbe\tDOI:10.1093/nar/gkae1115\tknowledge_assertion\tmanual_agent\t1.0",
                "CHEBI:16716\tbiolink:interacts_with\tNCBITaxon:109871\tRO:0002437\tinfores:woodhams_db\t\tDOI:10.1890/14-1837.1\tlogical_entailment\tautomated_agent\t0.89",
            ],
            "\n",
        ) * "\n"

        g = import_kgx(IOBuffer(nodes_tsv), IOBuffer(edges_tsv); name = :kg_microbe_shield)
        @test g isa EcoKnowledgeGraph
        @test g.name === :kg_microbe_shield
        @test length(entities(g)) == 3
        @test length(relations(g)) == 3
        @test validate_graph(g).conforms

        jliv = entity(g, :ncbitaxon_29523)
        @test jliv.kind === :organism_taxon
        @test jliv.label == "Janthinobacterium lividum"
        @test jliv.properties[:original_id] == "NCBITaxon:29523"
        @test jliv.properties[:biolink_categories] == ["biolink:OrganismTaxon", "biolink:NamedThing"]
        @test jliv.properties[:description] == "Antifungal\tskin\nbacterium"
        @test jliv.properties[:provided_by] == "KG-Microbe"
        @test jliv.properties[:xref] == ["GTDB:GCF_001", "IMG:123"]
        @test jliv.properties[:opt_temp_c] === 15.5
        @test jliv.properties[:score_int] === 92
        @test jliv.properties[:is_probiotic] === true
        @test jliv.properties[:tags] == ["violacein", "cold_adapted"]

        viol = entity(g, :chebi_16716)
        @test viol.kind === :chemical_entity

        @test has_relation(g, :ncbitaxon_29523, :inhibits, :ncbitaxon_109871)
        @test has_relation(g, :ncbitaxon_29523, :produces, :chebi_16716)
        @test has_relation(g, :chebi_16716, :interacts_with, :ncbitaxon_109871)

        inh_edge = first(relations(g; relation = :inhibits))
        @test inh_edge.properties[:biolink_predicate] == "biolink:inhibits"
        @test inh_edge.properties[:relation] == "RO:0002449"
        @test inh_edge.properties[:primary_knowledge_source] == "infores:woodhams_db"
        @test inh_edge.properties[:publications] == ["DOI:10.1890/14-1837.1", "PMID:26236851"]
        @test inh_edge.properties[:assay_score] === 0.92

        # Provenance populated cleanly
        @test g.evidence_ledger !== nothing
        @test "KG-Microbe" in g.evidence_ledger.key_citations
        @test "DOI:10.1890/14-1837.1" in g.evidence_ledger.key_citations
        @test "10.1093/bioinformatics/btad418" in g.evidence_ledger.key_citations

        g_noprov = import_kgx(
            IOBuffer(nodes_tsv),
            IOBuffer(edges_tsv);
            include_provenance = false,
        )
        @test g_noprov.evidence_ledger === nothing

        # Lossless round-trip export_kgx -> import_kgx
        exported = export_kgx(g; source_name = "shield_test")
        @test exported isa NamedTuple{(:nodes, :edges), Tuple{String, String}}
        g_rt = import_kgx(IOBuffer(exported.nodes), IOBuffer(exported.edges); name = :kg_microbe_shield)
        @test length(entities(g_rt)) == length(entities(g))
        @test length(relations(g_rt)) == length(relations(g))
        @test entity(g_rt, :ncbitaxon_29523).properties[:description] == "Antifungal\tskin\nbacterium"
        @test entity(g_rt, :ncbitaxon_29523).properties[:biolink_categories] ==
            ["biolink:OrganismTaxon", "biolink:NamedThing"]
        @test entity(g_rt, :ncbitaxon_29523).properties[:original_id] == "NCBITaxon:29523"
        @test entity(g_rt, :ncbitaxon_29523).properties[:opt_temp_c] === 15.5
        @test has_relation(g_rt, :ncbitaxon_29523, :inhibits, :ncbitaxon_109871)
        @test first(relations(g_rt; relation = :inhibits)).properties[:relation] == "RO:0002449"

        # File path input
        mktempdir() do dir
            np = joinpath(dir, "nodes.tsv")
            ep = joinpath(dir, "edges.tsv")
            write(np, exported.nodes)
            write(ep, exported.edges)
            g_file = import_kgx(np, ep; name = :from_files)
            @test length(entities(g_file)) == 3
            @test has_relation(g_file, :ncbitaxon_29523, :inhibits, :ncbitaxon_109871)
        end

        # Tables.jl input
        nt_nodes = [
            (id = "ENVO:00000044", category = "biolink:EnvironmentalFeature", name = "Raised Bog", depth_m = 4.2),
            (id = "NCBITaxon:13805", category = "biolink:OrganismTaxon", name = "Sphagnum fuscum", depth_m = missing),
        ]
        nt_edges = [
            (
                subject = "NCBITaxon:13805",
                predicate = "biolink:located_in",
                object = "ENVO:00000044",
                primary_knowledge_source = "infores:bryoatt",
            ),
        ]
        g_tbl = import_kgx(nt_nodes, nt_edges; name = :from_tables)
        @test length(entities(g_tbl)) == 2
        @test entity(g_tbl, :envo_00000044).kind === :environmental_feature
        @test entity(g_tbl, :envo_00000044).properties[:depth_m] === 4.2
        @test has_relation(g_tbl, :ncbitaxon_13805, :located_in, :envo_00000044)

        # Missing node declarations: strict_nodes = false vs true
        edges_missing_node = "subject\tpredicate\tobject\nNCBITaxon:29523\tbiolink:associated_with\tENVO:999999\n"
        g_synth = import_kgx(IOBuffer(nodes_tsv), IOBuffer(edges_missing_node); strict_nodes = false)
        @test has_entity(g_synth, :envo_999999)
        @test entity(g_synth, :envo_999999).kind === :synthesised_entity
        @test entity(g_synth, :envo_999999).properties[:synthesised] === true
        @test_throws KGValidationError import_kgx(
            IOBuffer(nodes_tsv),
            IOBuffer(edges_missing_node);
            strict_nodes = true,
        )

        # max_rows and validation errors
        g_lim = import_kgx(IOBuffer(nodes_tsv), IOBuffer(edges_tsv); max_rows = 1)
        @test length(relations(g_lim)) == 1
        @test_throws KGValidationError import_kgx(IOBuffer(nodes_tsv), IOBuffer(edges_tsv); max_rows = -1)
        @test_throws KGValidationError import_kgx("nonexistent_nodes_file_xyz.tsv", IOBuffer(edges_tsv))
        @test_throws KGValidationError import_kgx(IOBuffer("name\nfoo\n"), IOBuffer(edges_tsv))
    end

    @testset "GloBI import_globi / export_globi (TSV, CSV, file, Tables.jl, round-trip)" begin
        globi_tsv = join(
            [
                "sourceTaxonId\tsourceTaxonName\tsourceTaxonRank\tsourceTaxonPathNames\tinteractionTypeName\tinteractionTypeId\ttargetTaxonId\ttargetTaxonName\ttargetTaxonRank\ttargetTaxonPathNames\tlocalityName\tdecimalLatitude\tdecimalLongitude\teventDate\treferenceCitation\treferenceDoi\tsourceCitation\tsourceArchiveURI",
                "NCBI:7460\tApis mellifera\tspecies\tAnimalia | Arthropoda | Insecta | Apis mellifera\tvisitsFlowersOf\thttp://purl.obolibrary.org/obo/RO_0002622\tNCBI:57577\tTrifolium pratense\tspecies\tPlantae | Fabaceae | Trifolium pratense\tSussex Chalk Down\t50.86\t-0.14\t2024-06-12\tBalfour et al. (2022)\t10.1002/ecy.3801\tDoPI UK\thttps://doi.org/10.5281/zenodo.15224385",
                "NCBI:30195\tBombus terrestris\tspecies\tAnimalia | Arthropoda | Insecta | Bombus terrestris\tpollinates\thttp://purl.obolibrary.org/obo/RO_0002455\tNCBI:57577\tTrifolium pratense\tspecies\tPlantae | Fabaceae | Trifolium pratense\tSussex Chalk Down\t50.86\t-0.14\t2024-06-12\tBalfour et al. (2022)\t10.1002/ecy.3801\tDoPI UK\thttps://doi.org/10.5281/zenodo.15224385",
                "NCBI:198112\tDeformed wing virus\tspecies\tViruses | Iflaviridae | Deformed wing virus\tpathogenOf\thttp://purl.obolibrary.org/obo/RO_0002556\tNCBI:7460\tApis mellifera\tspecies\tAnimalia | Arthropoda | Insecta | Apis mellifera\tDevon Arable Margin\t50.72\t-3.53\t2024-07-01\tMihara et al. (2016)\t10.3390/v8030066\tVirus-Host DB\thttps://www.genome.jp/virushostdb/",
                "NCBI:198112\tDeformed wing virus\tspecies\tViruses | Iflaviridae | Deformed wing virus\thasHost\thttp://purl.obolibrary.org/obo/RO_0002454\t\tBombus terrestris\tspecies\t\tDevon Arable Margin\t50.72\t-3.53\t2024-07-02\tMihara et al. (2016)\t10.3390/v8030066\tVirus-Host DB\thttps://www.genome.jp/virushostdb/",
            ],
            "\n",
        ) * "\n"

        g = import_globi(IOBuffer(globi_tsv); name = :uk_globi_pollinators)
        @test g isa EcoKnowledgeGraph
        # 4 unique species (Bombus terrestris deduplicated cleanly even without targetTaxonId on row 4!)
        @test length(entities(g)) == 4
        @test length(relations(g)) == 4
        @test validate_graph(g).conforms

        @test has_relation(g, :ncbi_7460, :visits_flowers_of, :ncbi_57577)
        @test has_relation(g, :ncbi_30195, :pollinates, :ncbi_57577)
        @test has_relation(g, :ncbi_198112, :pathogen_of, :ncbi_7460)
        @test has_relation(g, :ncbi_198112, :has_host, :ncbi_30195)

        v_edge = first(relations(g; relation = :visits_flowers_of))
        @test v_edge.properties[:ro_uri] == "http://purl.obolibrary.org/obo/RO_0002622"
        @test v_edge.properties[:locality_name] == "Sussex Chalk Down"
        @test v_edge.properties[:decimal_latitude] === 50.86
        @test v_edge.properties[:decimal_longitude] === -0.14
        @test v_edge.properties[:reference_doi] == "10.1002/ecy.3801"

        @test g.evidence_ledger !== nothing
        @test "10.1002/ecy.3801" in g.evidence_ledger.key_citations
        @test "10.3390/v8030066" in g.evidence_ledger.key_citations
        @test "10.1016/j.ecoinf.2014.08.005" in g.evidence_ledger.key_citations

        # Round-trip export_globi -> import_globi
        tsv_out = export_globi(g)
        @test occursin("visitsFlowersOf\thttp://purl.obolibrary.org/obo/RO_0002622", tsv_out)
        @test occursin("pathogenOf\thttp://purl.obolibrary.org/obo/RO_0002556", tsv_out)
        g_rt = import_globi(IOBuffer(tsv_out); name = :uk_globi_rt)
        @test length(entities(g_rt)) == 4
        @test length(relations(g_rt)) == 4
        @test has_relation(g_rt, :ncbi_7460, :visits_flowers_of, :ncbi_57577)
        @test has_relation(g_rt, :ncbi_198112, :has_host, :ncbi_30195)
        @test first(relations(g_rt; relation = :visits_flowers_of)).properties[:decimal_latitude] === 50.86

        # Relation filter on export_globi and CSV + file + Tables.jl ingestion
        tsv_only_visit = export_globi(g; relations = [:visits_flowers_of])
        g_sub = import_globi(IOBuffer(tsv_only_visit))
        @test length(relations(g_sub)) == 1

        globi_csv = join(
            [
                "sourceTaxonId,sourceTaxonName,interactionTypeName,targetTaxonId,targetTaxonName,localityName",
                "NCBI:1,Orcinus orca,preysOn,NCBI:2,Halichoerus grypus,\"North Sea, UK\"",
                "NCBI:3,Russula ochroleuca,symbiontOf,NCBI:4,Quercus robur,Wytham Woods",
                "NCBI:5,Erysiphe alphitoides,eats,NCBI:4,Quercus robur,BIFoR-FACE",
            ],
            "\n",
        ) * "\n"
        g_csv = import_globi(IOBuffer(globi_csv); name = :csv_globi)
        @test has_relation(g_csv, :ncbi_1, :preys_on, :ncbi_2)
        @test has_relation(g_csv, :ncbi_3, :symbiont_of, :ncbi_4)
        @test has_relation(g_csv, :ncbi_5, :eats, :ncbi_4)
        @test first(relations(g_csv; relation = :preys_on)).properties[:locality_name] == "North Sea, UK"
        @test first(relations(g_csv; relation = :symbiont_of)).properties[:ro_uri] ==
            "http://purl.obolibrary.org/obo/RO_0002440"

        mktempdir() do dir
            gp = joinpath(dir, "globi.tsv")
            write(gp, tsv_out)
            g_file = import_globi(gp; max_rows = 2)
            @test length(relations(g_file)) == 2
        end

        nt_globi = [
            (
                sourceTaxonId = "NCBI:7460",
                sourceTaxonName = "Apis mellifera",
                interactionTypeName = "visitsFlowersOf",
                targetTaxonId = "NCBI:3708",
                targetTaxonName = "Brassica napus",
                decimalLatitude = 52.28,
                decimalLongitude = 0.14,
                referenceDoi = "10.1002/ecy.3801",
            ),
        ]
        g_tbl = import_globi(nt_globi; include_provenance = false)
        @test g_tbl.evidence_ledger === nothing
        @test has_relation(g_tbl, :ncbi_7460, :visits_flowers_of, :ncbi_3708)

        # Native KG export_globi round-trip
        g_pol, _ = pollinator_multistressor_kg()
        pol_globi = export_globi(g_pol; relations = [:visits_flower])
        g_pol_rt = import_globi(IOBuffer(pol_globi); name = :pol_globi)
        @test length(relations(g_pol_rt; relation = :visits_flower)) ==
            length(relations(g_pol; relation = :visits_flower))

        @test_throws KGValidationError import_globi(IOBuffer("a\tb\n1\t2\n"))
        @test_throws KGValidationError import_globi("nonexistent_globi_xyz.tsv")
    end
end
