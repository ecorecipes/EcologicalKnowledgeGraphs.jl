using Datalog: Datalog
using ModelProvenance: VALID_EVIDENCE_GRADES, VALID_GAP_CLASSES, VALID_UNCERTAINTY_AXES
using Tables: Tables

@testset "Per-entry scientific provenance, auditing, and lossless I/O" begin
    @testset "EntryProvenance validation and equality" begin
        for gr in VALID_EVIDENCE_GRADES
            p = EntryProvenance(;
                grade = gr,
                citation_key = "Key_$(gr)",
                doi = gr === :knowledge_gap ? "" : "10.1000/test",
                source = "Source $(gr)",
                note = "Note $(gr)",
            )
            @test p.grade === gr
            @test p.uncertainty_axis === :epistemic
            if gr === :knowledge_gap
                @test p.gap_class === :parametric
            else
                @test p.gap_class === nothing
            end
        end

        for ax in VALID_UNCERTAINTY_AXES
            p = EntryProvenance(:empirical; uncertainty_axis = ax)
            @test p.uncertainty_axis === ax
        end

        for gc in VALID_GAP_CLASSES
            p = EntryProvenance(; grade = :knowledge_gap, gap_class = gc)
            @test p.gap_class === gc
        end

        @test_throws KGSchemaError EntryProvenance(; grade = :bogus_grade)
        @test_throws KGSchemaError EntryProvenance(;
            grade = :empirical,
            uncertainty_axis = :quantum,
        )
        @test_throws KGSchemaError EntryProvenance(;
            grade = :knowledge_gap,
            gap_class = :not_a_gap,
        )

        p1 = EntryProvenance(;
            grade = :empirical,
            citation_key = "MitchellEtAl2019OakEcol",
            doi = "10.1016/j.dib.2019.104120",
            source = "OakEcol",
            note = "Empirical UK oak record",
        )
        p2 = EntryProvenance(
            :empirical;
            citation_key = "MitchellEtAl2019OakEcol",
            doi = "10.1016/j.dib.2019.104120",
            source = "OakEcol",
            note = "Empirical UK oak record",
        )
        @test p1 == p2
        @test hash(p1) == hash(p2)
        @test occursin("EntryProvenance(:empirical", string(p1))
        @test occursin("10.1016/j.dib.2019.104120", string(p1))
    end

    @testset "Backward-compatible constructors, mutators, and tabular provenance" begin
        e_compat = EcoEntity(:a, :Species, "Alpha", Dict{Symbol, Any}())
        @test e_compat.provenance === nothing
        ed_compat = EcoEdge(:a, :feeds_on, :b, Dict{Symbol, Any}())
        @test ed_compat.provenance === nothing

        p_emp = EntryProvenance(;
            grade = :empirical,
            citation_key = "TestEmp",
            doi = "10.1000/emp",
            source = "Empirical test",
        )
        p_gap = EntryProvenance(;
            grade = :knowledge_gap,
            gap_class = :observational_proxy,
            citation_key = "TestGap",
            source = "Synthetic survey",
        )

        schema = EcoSchema(
            :prov_test,
            [EntitySpec(:Species), EntitySpec(:Observation)],
            [
                RelationSpec(:competes_with, :Species, :Species; symmetric = true),
                RelationSpec(:observed_species, :Observation, :Species),
            ],
            PropertySpec[];
            require_provenance = true,
        )
        g = EcoKnowledgeGraph(:prov_test; schema = schema)
        add_entities!(
            g,
            [
                (:sp_a, :Species, "Species A", nothing, p_emp),
                (:sp_b, :Species, "Species B"),
            ];
            provenance = p_emp,
        )
        add_relation!(g, :sp_a, :competes_with, :sp_b; provenance = p_emp, strict = true)

        @test entity_provenance(g, :sp_a) == p_emp
        @test entity_provenance(g, :sp_b) == p_emp
        @test edge_provenance(g, :sp_a, :competes_with, :sp_b) == p_emp
        @test edge_provenance(g, :sp_b, :competes_with, :sp_a) == p_emp

        e_ab = first(relations(g; subject = :sp_a, relation = :competes_with))
        @test edge_provenance(g, e_ab) == p_emp

        set_entity_provenance!(g, :sp_b, p_gap)
        @test entity_provenance(g, :sp_b) == p_gap
        set_edge_provenance!(g, :sp_a, :competes_with, :sp_b, p_gap)
        @test edge_provenance(g, e_ab) == p_gap
        @test_throws KGSchemaError entity_provenance(g, :unknown_id)
        @test_throws KGSchemaError edge_provenance(g, :sp_a, :competes_with, :unknown_id)
        @test_throws KGSchemaError set_entity_provenance!(g, :unknown_id, p_emp)
        @test_throws KGSchemaError set_edge_provenance!(g, :sp_a, :missing_rel, :sp_b, p_emp)

        # TableMapping with per-row provenance_col + fallback default_provenance
        rows = [
            (id = 1, sp = "sp_a", prov = p_emp),
            (id = 2, sp = "sp_b", prov = missing),
        ]
        mapping = TableMapping(
            :Observation,
            :id;
            id_prefix = "obs_",
            relations = [EntityRefCol(:observed_species, :sp)],
            default_provenance = p_gap,
            provenance_col = :prov,
        )
        ingest_table!(g, rows, mapping; strict = true)
        @test entity_provenance(g, :obs_1) == p_emp
        @test entity_provenance(g, :obs_2) == p_gap
        @test edge_provenance(g, :obs_1, :observed_species, :sp_a) == p_emp
        @test edge_provenance(g, :obs_2, :observed_species, :sp_b) == p_gap
        @test assert_complete_provenance(g).complete
        @test validate_graph(g).conforms

        # Invalid provenance column value rejected cleanly
        bad_rows = [(id = 3, sp = "sp_a", prov = "not_an_entry_provenance")]
        @test_throws KGSchemaError ingest_table!(g, bad_rows, mapping)
    end

    @testset "Fail-closed rejection of unattributed entries" begin
        g = EcoKnowledgeGraph(:partial_prov)
        p_emp = EntryProvenance(; grade = :empirical, citation_key = "Verified")
        add_entity!(g, :a, :Node; provenance = p_emp)
        add_entity!(g, :b, :Node) # unattributed entity
        add_relation!(g, :a, :link, :b) # unattributed edge

        aud = provenance_audit(g)
        @test !aud.complete
        @test aud.total_entities == 2
        @test aud.attributed_entities == 1
        @test aud.unattributed_entities == [:b]
        @test aud.total_edges == 1
        @test aud.attributed_edges == 0
        @test aud.unattributed_edges == [(:a, :link, :b)]

        err = try
            assert_complete_provenance(g)
            nothing
        catch e
            e
        end
        @test err isa KGValidationError
        @test occursin("b", err.message)
        @test occursin("link", err.message)

        vs_req = ValidationSchema(NodeShape[]; require_provenance = true)
        rep = validate_graph(g, vs_req)
        @test !rep.conforms
        @test length(rep.violations) == 2

        vs_opt = ValidationSchema(NodeShape[]; require_provenance = false)
        @test validate_graph(g, vs_opt).conforms

        set_entity_provenance!(g, :b, p_emp)
        set_edge_provenance!(g, :a, :link, :b, p_emp)
        @test assert_complete_provenance(g).complete
        @test validate_graph(g, vs_req).conforms
    end

    @testset "100% completeness & honest grade heterogeneity across ALL 9 built-in KGs" begin
        # 1. NE Atlantic Marine Food Web KG
        g_mar = marine_food_web_kg()
        aud_mar = assert_complete_provenance(g_mar)
        @test aud_mar.complete
        @test g_mar.schema.require_provenance
        @test validate_graph(g_mar).conforms
        @test entity_provenance(g_mar, :obs_1).grade === :knowledge_gap
        @test entity_provenance(g_mar, :obs_1).gap_class === :observational_proxy
        @test entity_provenance(g_mar, :orca).grade === :knowledge_gap
        @test entity_provenance(g_mar, :orca).gap_class === :structural
        @test entity_provenance(g_mar, :zooplankton).grade === :proxy_taxon
        @test entity_provenance(g_mar, :grey_seal).grade === :empirical
        @test edge_provenance(g_mar, :sea_urchin, :feeds_on, :kelp).grade === :proxy_taxon
        @test edge_provenance(g_mar, :orca, :feeds_on, :grey_seal).grade === :expert_elicitation
        @test edge_provenance(g_mar, :obs_1, :observed_species, :blue_mussel).grade === :knowledge_gap

        # 2. UK Ash Dieback KG
        g_ash = ash_dieback_kg()
        aud_ash = assert_complete_provenance(g_ash)
        @test aud_ash.complete
        @test g_ash.schema.require_provenance
        @test validate_graph(g_ash).conforms
        @test entity_provenance(g_ash, :hymenoscyphus_fraxineus).grade === :empirical
        @test entity_provenance(g_ash, :hymenoscyphus_fraxineus).doi == "10.1016/j.biocon.2014.04.019"
        @test entity_provenance(g_ash, :survey_1).grade === :knowledge_gap
        @test entity_provenance(g_ash, :survey_1).gap_class === :observational_proxy
        @test edge_provenance(g_ash, :acer_campestre, :replacement_for, :fraxinus_excelsior).grade === :meta_analysis
        @test edge_provenance(g_ash, :survey_1, :observed_at, :thetford).grade === :knowledge_gap

        # 3. Stafford et al. (2015) bbnet Rocky Shore & MPA KGs
        g_rs = bbnet_to_kg(rocky_shore_bbnet())
        g_mpa = bbnet_to_kg(mpa_bbnet())
        for g_bb in (g_rs, g_mpa)
            aud_bb = assert_complete_provenance(g_bb)
            @test aud_bb.complete
            @test g_bb.schema.require_provenance
            @test validate_graph(g_bb).conforms
            @test aud_bb.entity_grade_counts[:expert_elicitation] == aud_bb.total_entities
            @test aud_bb.edge_grade_counts[:expert_elicitation] == aud_bb.total_edges
        end
        @test entity_provenance(g_rs, :dogwhelk).doi == "10.1111/2041-210X.12411"
        @test edge_provenance(g_mpa, :lobster_fishery, :facilitates, :revenue).grade === :expert_elicitation

        # 4. UK Oak Woodland, Immunity & RNAi Off-Target KG
        g_oak, vs_oak = oak_woodland_kg()
        @test vs_oak.require_provenance
        @test validate_graph(g_oak, vs_oak).conforms
        @test assert_complete_provenance(g_oak).complete
        @test entity_provenance(g_oak, :quercus_robur).grade === :empirical
        @test entity_provenance(g_oak, :quercus_robur).doi == "10.1016/j.dib.2019.104120"
        @test entity_provenance(g_oak, :phi_csep_effector).doi == "10.1093/nar/gkae1084"
        @test edge_provenance(g_oak, :russula_ochroleuca, :has_ortholog, :phi_chitin_synthase_chs1).grade === :proxy_taxon
        @test entity_provenance(g_oak, :impulsa_primedmax).grade === :expert_elicitation
        @test entity_provenance(g_oak, :rnai_effector_spray).grade === :knowledge_gap
        @test edge_provenance(g_oak, :rnai_effector_spray, :targets_gene_family, :phi_csep_effector).grade === :knowledge_gap

        # 5. Tree Flowering-Time Regulatory Network & Seed-Priming KG
        g_fl, vs_fl = flowering_and_seed_kg()
        @test vs_fl.require_provenance
        @test validate_graph(g_fl, vs_fl).conforms
        @test assert_complete_provenance(g_fl).complete
        @test entity_provenance(g_fl, :ft).grade === :empirical
        @test entity_provenance(g_fl, :ft).doi == "10.1093/nar/gkv1054"
        @test edge_provenance(g_fl, :co, :activates, :ft).grade === :proxy_taxon
        @test edge_provenance(g_fl, :quercus_robur, :has_ortholog_gene, :ft).grade === :proxy_taxon
        @test entity_provenance(g_fl, :reversible_ft_acceleration).grade === :knowledge_gap
        @test entity_provenance(g_fl, :speed_drought_priming).grade === :knowledge_gap
        @test edge_provenance(g_fl, :speed_drought_priming, :applicable_to_tree, :fraxinus_excelsior).grade === :expert_elicitation
        @test edge_provenance(g_fl, :speed_drought_priming, :applicable_to_tree, :quercus_robur).grade === :knowledge_gap

        g_fl_bb = bbnet_to_kg(flowering_regulatory_bbnet())
        @test assert_complete_provenance(g_fl_bb).complete
        @test entity_provenance(g_fl_bb, :ft).grade === :proxy_taxon

        # 6. SHIELD Amphibian Skin-Holobiont & Chytrid KG
        g_sh, vs_sh = shield_amphibian_holobiont_kg()
        @test vs_sh.require_provenance
        @test validate_graph(g_sh, vs_sh).conforms
        @test assert_complete_provenance(g_sh).complete
        @test entity_provenance(g_sh, :janthinobacterium_lividum).grade === :empirical
        @test entity_provenance(g_sh, :janthinobacterium_lividum).doi == "10.1890/14-1837.1"
        @test edge_provenance(g_sh, :janthinobacterium_lividum, :inhibits_pathogen, :bd_gpl).grade === :proxy_taxon
        @test entity_provenance(g_sh, :shield_jliv_amp1).grade === :knowledge_gap
        @test entity_provenance(g_sh, :shield_pflu_bsal2).grade === :knowledge_gap
        @test entity_provenance(g_sh, :engineered_antichyt_amp).grade === :knowledge_gap
        @test entity_provenance(g_sh, :cambridgeshire_fens).grade === :knowledge_gap

        # 7. UK Pollinator Multi-Stressor, Viral Spillover & AMP Immunity KG
        g_pol, vs_pol = pollinator_multistressor_kg()
        @test vs_pol.require_provenance
        @test validate_graph(g_pol, vs_pol).conforms
        @test assert_complete_provenance(g_pol).complete
        @test entity_provenance(g_pol, :apis_mellifera).grade === :empirical
        @test edge_provenance(g_pol, :apis_mellifera, :visits_flower, :trifolium_pratense).doi == "10.1002/ecy.3801"
        @test entity_provenance(g_pol, :imidacloprid).doi == "10.1080/10807039.2016.1169661"
        @test edge_provenance(g_pol, :imidacloprid, :applied_to_crop, :brassica_napus).grade === :expert_elicitation
        @test entity_provenance(g_pol, :abaecin).grade === :empirical
        @test entity_provenance(g_pol, :dwv_defective_interfering).grade === :knowledge_gap
        @test entity_provenance(g_pol, :devon_arable_margin).grade === :knowledge_gap

        # 8. FutureMoss Peatland Sphagnum Drought & Carbon KG
        g_fm, vs_fm = futuremoss_peatland_kg()
        @test vs_fm.require_provenance
        @test validate_graph(g_fm, vs_fm).conforms
        @test assert_complete_provenance(g_fm).complete
        @test entity_provenance(g_fm, :sphagnum_fuscum).grade === :empirical
        @test entity_provenance(g_fm, :sphagnum_fuscum).doi == "10.5061/dryad.0p36h"
        @test entity_provenance(g_fm, :methanotrophs).grade === :meta_analysis
        @test edge_provenance(g_fm, :sphagnum_fuscum, :associates_with_microbe, :diazotrophs).grade === :proxy_taxon
        @test entity_provenance(g_fm, :thorne_moors).grade === :knowledge_gap
        @test edge_provenance(g_fm, :sphagnum_fallax, :present_at_site, :thorne_moors).grade === :knowledge_gap

        # 9. Marram Grass Coastal Dune & TA5 Biosafety KG
        g_mr, vs_mr = marram_dune_kg()
        @test vs_mr.require_provenance
        @test validate_graph(g_mr, vs_mr).conforms
        @test assert_complete_provenance(g_mr).complete
        @test entity_provenance(g_mr, :ammophila_arenaria).grade === :empirical
        @test entity_provenance(g_mr, :ammophila_arenaria).doi == "10.1111/gcb.14904"
        @test edge_provenance(g_mr, :ammophila_arenaria, :stabilises_zone, :foredune).grade === :meta_analysis
        @test edge_provenance(g_mr, :ammophila_arenaria, :invasive_in, :us_pacific_nw).doi == "10.1111/geb.13346"
        @test entity_provenance(g_mr, :pacific_nw_clonal_release).grade === :knowledge_gap
        @test entity_provenance(g_mr, :pacific_nw_clonal_release).gap_class === :governance_value_frame

        # Summary table is Tables.jl-compatible across all 5 grades
        tbl = provenance_summary_table(g_sh)
        @test Tables.istable(tbl)
        @test length(tbl) == 5
        @test [r.grade for r in tbl] == collect(VALID_EVIDENCE_GRADES)
        @test sum(r.entity_count for r in tbl) == length(entities(g_sh))
        @test sum(r.edge_count for r in tbl) == length(relations(g_sh))
        @test sum(r.entity_pct for r in tbl) ≈ 100.0 atol = 0.05
        @test sum(r.edge_pct for r in tbl) ≈ 100.0 atol = 0.05
    end

    @testset "subgraph and materialize_datalog! provenance preservation" begin
        g_mar = marine_food_web_kg()
        sub = subgraph(g_mar; relations = [:feeds_on], include_isolated = false)
        @test assert_complete_provenance(sub).complete
        @test entity_provenance(sub, :orca) == entity_provenance(g_mar, :orca)
        @test edge_provenance(sub, :sea_urchin, :feeds_on, :kelp) ==
            edge_provenance(g_mar, :sea_urchin, :feeds_on, :kelp)

        # Conservative weakest-premise grade propagation in materialize_datalog!
        g_dl = EcoKnowledgeGraph(:dl_prov_test)
        p_emp = EntryProvenance(; grade = :empirical, citation_key = "Emp1", doi = "10.1000/1")
        p_proxy = EntryProvenance(; grade = :proxy_taxon, citation_key = "Proxy1")
        p_gap = EntryProvenance(; grade = :knowledge_gap, gap_class = :structural, citation_key = "Gap1")

        add_entity!(g_dl, :x, :Node; provenance = p_emp)
        add_entity!(g_dl, :y, :Node; provenance = p_emp)
        add_entity!(g_dl, :z, :Node; provenance = p_emp)
        add_entity!(g_dl, :w, :Node; provenance = p_emp)
        add_relation!(g_dl, :x, :step, :y; provenance = p_emp)
        add_relation!(g_dl, :y, :step, :z; provenance = p_proxy)
        add_relation!(g_dl, :z, :step, :w; provenance = p_gap)

        dl_rules = """
        reach(A, B) :- step(A, B).
        reach(A, C) :- reach(A, B), step(B, C).
        """
        res = reason_datalog(g_dl, dl_rules; track_provenance = true)
        n_mat = materialize_datalog!(g_dl, res, :reach)
        @test n_mat == 6
        @test assert_complete_provenance(g_dl).complete
        # x -> y uses only empirical step(x, y)
        @test edge_provenance(g_dl, :x, :reach, :y).grade === :empirical
        # x -> z traverses empirical + proxy_taxon => conservative :proxy_taxon
        @test edge_provenance(g_dl, :x, :reach, :z).grade === :proxy_taxon
        # x -> w traverses empirical + proxy_taxon + knowledge_gap => conservative :knowledge_gap
        @test edge_provenance(g_dl, :x, :reach, :w).grade === :knowledge_gap
        @test edge_provenance(g_dl, :x, :reach, :w).gap_class === :structural
        @test edge_provenance(g_dl, :x, :reach, :w).source == "Datalog derivation"

        # Explicit provenance override works cleanly
        custom_p = EntryProvenance(;
            grade = :expert_elicitation,
            citation_key = "ManualRule",
            source = "Custom Datalog rule",
        )
        n_mat2 = materialize_datalog!(
            g_dl,
            res,
            :reach;
            relation_name = :reach_custom,
            provenance = custom_p,
        )
        @test n_mat2 == 6
        @test edge_provenance(g_dl, :x, :reach_custom, :w) == custom_p
    end

    @testset "Lossless KGX, GloBI, and W3C PROV-O / Turtle / JSON-LD provenance" begin
        # KGX knowledge_level mapping across all 4 Biolink knowledge levels
        nodes_tsv = join(
            [
                "id\tcategory\tname\tprovided_by",
                "TAX:1\tbiolink:OrganismTaxon\tTaxon A\tinfores:curated_db",
                "TAX:2\tbiolink:OrganismTaxon\tTaxon B\tinfores:curated_db",
                "TAX:3\tbiolink:OrganismTaxon\tTaxon C\t",
                "TAX:4\tbiolink:OrganismTaxon\tTaxon D\tinfores:curated_db",
            ],
            "\n",
        ) * "\n"
        edges_tsv = join(
            [
                "subject\tpredicate\tobject\tprimary_knowledge_source\tpublications\tknowledge_level",
                "TAX:1\tbiolink:interacts_with\tTAX:2\tinfores:db1\tDOI:10.1000/a\tknowledge_assertion",
                "TAX:2\tbiolink:interacts_with\tTAX:3\tinfores:db2\tDOI:10.1000/b\tobservation",
                "TAX:3\tbiolink:interacts_with\tTAX:4\tinfores:pred\t\tprediction",
                "TAX:4\tbiolink:interacts_with\tTAX:1\t\t\tnot_provided",
            ],
            "\n",
        ) * "\n"
        g_kgx = import_kgx(IOBuffer(nodes_tsv), IOBuffer(edges_tsv); name = :kgx_prov_map)
        @test assert_complete_provenance(g_kgx).complete
        @test entity_provenance(g_kgx, :tax_1).grade === :empirical
        @test entity_provenance(g_kgx, :tax_3).grade === :knowledge_gap
        @test edge_provenance(g_kgx, :tax_1, :interacts_with, :tax_2).grade === :empirical
        @test edge_provenance(g_kgx, :tax_1, :interacts_with, :tax_2).doi == "10.1000/a"
        @test edge_provenance(g_kgx, :tax_2, :interacts_with, :tax_3).grade === :empirical
        @test edge_provenance(g_kgx, :tax_3, :interacts_with, :tax_4).grade === :proxy_taxon
        @test edge_provenance(g_kgx, :tax_4, :interacts_with, :tax_1).grade === :knowledge_gap

        # Lossless round-trip of heterogeneous TA1 KG through export_kgx -> import_kgx
        g_sh, _ = shield_amphibian_holobiont_kg()
        kgx_out = export_kgx(g_sh)
        @test occursin("ecorecipes_evidence_grade", kgx_out.nodes)
        @test occursin("ecorecipes_gap_class", kgx_out.nodes)
        @test occursin("ecorecipes_citation_key", kgx_out.edges)
        @test occursin("ecorecipes_doi", kgx_out.edges)
        g_sh_rt = import_kgx(IOBuffer(kgx_out.nodes), IOBuffer(kgx_out.edges); name = :shield_rt)
        @test assert_complete_provenance(g_sh_rt).complete
        @test entity_provenance(g_sh_rt, :shield_jliv_amp1).grade === :knowledge_gap
        @test entity_provenance(g_sh_rt, :shield_jliv_amp1).gap_class === :structural
        @test entity_provenance(g_sh_rt, :janthinobacterium_lividum).grade === :empirical
        @test entity_provenance(g_sh_rt, :janthinobacterium_lividum).doi == "10.1890/14-1837.1"
        @test edge_provenance(g_sh_rt, :janthinobacterium_lividum, :inhibits_pathogen, :bd_gpl).grade === :proxy_taxon
        @test edge_provenance(g_sh_rt, :shield_jliv_amp1, :inhibits_pathogen, :bsal).grade === :knowledge_gap

        # GloBI importer empirical vs knowledge_gap + lossless round-trip
        globi_tsv = join(
            [
                "sourceTaxonId\tsourceTaxonName\tinteractionTypeName\ttargetTaxonId\ttargetTaxonName\treferenceCitation\treferenceDoi\tsourceCitation",
                "NCBI:1\tTaxon One\tvisitsFlowersOf\tNCBI:2\tTaxon Two\tBalfour et al. 2022\t10.1002/ecy.3801\tDoPI",
                "NCBI:3\tTaxon Three\tpreysOn\tNCBI:4\tTaxon Four\t\t\t",
            ],
            "\n",
        ) * "\n"
        g_gl = import_globi(IOBuffer(globi_tsv); name = :globi_prov_test)
        @test assert_complete_provenance(g_gl).complete
        @test edge_provenance(g_gl, :ncbi_1, :visits_flowers_of, :ncbi_2).grade === :empirical
        @test edge_provenance(g_gl, :ncbi_1, :visits_flowers_of, :ncbi_2).doi == "10.1002/ecy.3801"
        @test entity_provenance(g_gl, :ncbi_1).grade === :empirical
        @test edge_provenance(g_gl, :ncbi_3, :preys_on, :ncbi_4).grade === :knowledge_gap
        @test entity_provenance(g_gl, :ncbi_3).grade === :knowledge_gap

        # Round-trip non-empirical provenance through export_globi -> import_globi
        gl_out = export_globi(g_sh; relations = [:inhibits_pathogen])
        g_gl_rt = import_globi(IOBuffer(gl_out); name = :shield_globi_rt)
        @test assert_complete_provenance(g_gl_rt).complete
        @test edge_provenance(g_gl_rt, :janthinobacterium_lividum, :inhibits_pathogen, :bd_gpl).grade === :proxy_taxon
        @test edge_provenance(g_gl_rt, :shield_jliv_amp1, :inhibits_pathogen, :bsal).grade === :knowledge_gap
        @test edge_provenance(g_gl_rt, :shield_jliv_amp1, :inhibits_pathogen, :bsal).gap_class === :structural

        # W3C PROV-O, Turtle, and JSON-LD per-entity and per-edge annotations
        prov_o = export_prov_o(g_sh)
        @test occursin("@prefix eco: <https://ecorecipes.org/vocab/> .", prov_o)
        @test occursin("prov:wasDerivedFrom ekg:prov_entity_shield_jliv_amp1", prov_o)
        @test occursin("prov:wasDerivedFrom ekg:prov_edge_1", prov_o)
        @test occursin("eco:evidenceGrade \"knowledge_gap\"", prov_o)
        @test occursin("eco:evidenceGrade \"proxy_taxon\"", prov_o)
        @test occursin("eco:uncertaintyAxis \"epistemic\"", prov_o)
        @test occursin("eco:gapClass \"structural\"", prov_o)
        @test occursin("eco:doi \"10.1890/14-1837.1\"", prov_o)
        @test occursin("eco:citationKey \"WoodhamsEtAl2015\"", prov_o)
        @test occursin("ekg:LiteratureParameter", prov_o)
        @test occursin("ekg:ConceptualCommitment", prov_o)

        ttl = export_turtle(g_sh)
        @test occursin("prov:wasDerivedFrom ekg:prov_entity_janthinobacterium_lividum", ttl)
        @test occursin("rdf:type rdf:Statement", ttl)
        @test occursin("eco:evidenceGrade \"empirical\"", ttl)
        @test occursin("eco:doi \"10.1890/14-1837.1\"", ttl)

        jld = export_jsonld(g_sh)
        @test occursin("\"eco\": \"https://ecorecipes.org/vocab/\"", jld)
        @test occursin("\"prov:wasDerivedFrom\": {\"@id\": \"ekg:prov_entity_janthinobacterium_lividum\"}", jld)
        @test occursin("\"eco:evidenceGrade\": \"knowledge_gap\"", jld)
        @test occursin("\"eco:gapClass\": \"structural\"", jld)
        @test occursin("\"@id\": \"ekg:edge_1\"", jld)
    end
end
