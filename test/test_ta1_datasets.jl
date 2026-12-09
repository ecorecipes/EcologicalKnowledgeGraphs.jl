using Datalog: Datalog
using ProbLog: ProbLog

@testset "Six literature-grounded ARIA TA1 ecological knowledge graphs" begin
    @testset "1. UK Oak Woodland, Immunity & RNAi Off-Target KG" begin
        g, vschema = oak_woodland_kg()
        sm = graph_summary(g)
        @test sm.entity_counts[:TreeSpecies] == 8
        @test sm.entity_counts[:Pathogen] == 4
        @test sm.entity_counts[:FungalSymbiont] == 4
        @test sm.entity_counts[:GeneFamily] == 5
        @test sm.entity_counts[:AssociatedSpecies] == 12
        @test sm.entity_counts[:Intervention] == 3
        @test sm.entity_counts[:WoodlandSite] == 6
        @test validate_graph(g).conforms
        @test validate_graph(g, vschema).conforms
        @test g.evidence_ledger !== nothing
        @test "10.1016/j.dib.2019.104120" in g.evidence_ledger.key_citations
        @test "10.1093/nar/gkae1084" in g.evidence_ledger.key_citations
        @test "10.1007/s13225-020-00466-2" in g.evidence_ledger.key_citations

        # Validation schema catches missing oak link
        g_bad = copy(g)
        add_entity!(
            g_bad,
            :orphan_beetle,
            :AssociatedSpecies;
            properties = (
                common_name = "Orphan",
                latin_name = "Orphanus sp.",
                taxon_group = :beetle,
                oak_dependency = :obligate,
                conservation_status = :endangered,
            ),
        )
        @test !validate_graph(g_bad, vschema).conforms

        # Datalog RNAi off-target & OakEcol triage + proof tree
        dl = reason_datalog(g, oak_rnai_safety_rules(); track_provenance = true)
        @test Datalog.has_fact(dl, :rnai_offtarget_risk, :rnai_effector_spray, :phi_chitin_synthase_chs1, :russula_ochroleuca)
        @test Datalog.has_fact(dl, :rnai_offtarget_risk, :rnai_effector_spray, :phi_mapk_pmk1, :amanita_rubescens)
        @test Datalog.has_fact(dl, :rnai_safe_target, :rnai_effector_spray, :phi_csep_effector)
        @test !Datalog.has_fact(dl, :rnai_safe_target, :rnai_effector_spray, :phi_chitin_synthase_chs1)
        @test Datalog.has_fact(dl, :priority_oak_conservation, :gnorimus_variabilis)
        @test Datalog.has_fact(dl, :priority_oak_conservation, :arthonia_invadens)
        @test Datalog.has_fact(dl, :high_risk_woodland, :alice_holt)

        proof = explain_derivation(
            dl,
            :rnai_offtarget_risk,
            :rnai_effector_spray,
            :phi_chitin_synthase_chs1,
            :cenococcum_geophilum,
        )
        @test proof !== nothing
        @test !isempty(Datalog.edb_leaves(proof))

        # Exact Rational{BigInt} ProbLog intervention comparison
        prog = oak_impulsa_problog()
        cmp = compare_policy_scenarios(
            prog,
            [
                :no_intervention => ["impulsa_primedmax" => false, "rnai_spray" => false],
                :impulsa_primedmax => ["impulsa_primedmax" => true, "rnai_spray" => false],
                :rnai_spray => ["impulsa_primedmax" => false, "rnai_spray" => true],
            ];
            exact = true,
        )
        @test cmp[:impulsa_primedmax, "oak_canopy_healthy"] isa Rational{BigInt}
        @test cmp[:impulsa_primedmax, "oak_canopy_healthy"] > cmp[:no_intervention, "oak_canopy_healthy"]
        @test cmp[:impulsa_primedmax, "offtarget_symbiont_loss"] == 0 // 1
        @test cmp[:rnai_spray, "offtarget_symbiont_loss"] > 0 // 1

        # Semantic & PROV-O exports
        @test occursin("ekg:quercus_robur", export_turtle(g))
        @test occursin("\"@graph\"", export_jsonld(g))
        @test occursin("10.1016/j.dib.2019.104120", export_prov_o(g))
    end

    @testset "2. Tree Flowering-Time Regulatory Network & Seed-Priming KG" begin
        g, vschema = flowering_and_seed_kg()
        sm = graph_summary(g)
        @test sm.entity_counts[:FloweringGene] == 9
        @test sm.entity_counts[:TreeSpecies] == 6
        @test validate_graph(g).conforms
        @test validate_graph(g, vschema).conforms
        @test entity(g, :quercus_robur).properties[:seed_storage] === :recalcitrant
        @test entity(g, :fraxinus_excelsior).properties[:seed_storage] === :orthodox
        @test "10.1093/nar/gkv1054" in g.evidence_ledger.key_citations
        @test "10.1111/pbi.13583" in g.evidence_ledger.key_citations
        @test "10.3897/biss.3.37030" in g.evidence_ledger.key_citations

        # FLOR-ID BBNet propagation & sign-corrected exact ProbLog
        bb = flowering_regulatory_bbnet()
        @test length(bb.node_ids) == 9
        @test count(!isnothing, bb.interaction_matrix) == 16
        @test validate_graph(bbnet_to_kg(bb)).conforms

        prop_ft = bbnet_propagate(bb, [:co => 4]; iterations = 5)
        @test prop_ft[:ft] > 0.5
        @test prop_ft[:ap1] > 0.5
        @test prop_ft[:tfl1] < 0.5

        prop_flc = bbnet_propagate(bb, [:flc => 4]; iterations = 5)
        @test prop_flc[:ft] < 0.5
        @test prop_flc[:soc1] < 0.5

        fl_pl = bbnet_to_problog(bb; queries = ["indirect_facilitation(co, soc1)", "indirect_suppression(flc, ap1)"])
        fl_res = evaluate_cascade(fl_pl; exact = true)
        @test fl_res["indirect_facilitation(co, soc1)"] > 0 // 1
        @test fl_res["indirect_suppression(flc, ap1)"] > 0 // 1

        # Exact seed-priming ProbLog
        sp_prog = seed_priming_problog()
        sp_cmp = compare_policy_scenarios(
            sp_prog,
            [
                :unprimed_drought => (
                    interventions = ["speed_priming" => false],
                    evidence = ["recalcitrant_seed" => true, "spring_drought" => true],
                ),
                :primed_drought => (
                    interventions = ["speed_priming" => true],
                    evidence = ["recalcitrant_seed" => true, "spring_drought" => true],
                ),
            ];
            exact = true,
        )
        @test sp_cmp[:primed_drought, "seedling_established"] >
            sp_cmp[:unprimed_drought, "seedling_established"]
        @test sp_cmp[:primed_drought, "storage_viability_loss"] <
            sp_cmp[:unprimed_drought, "storage_viability_loss"]
    end

    @testset "3. SHIELD Amphibian Skin-Holobiont & Chytrid KG" begin
        g, vschema = shield_amphibian_holobiont_kg()
        sm = graph_summary(g)
        @test sm.entity_counts[:AmphibianHost] == 6
        @test sm.entity_counts[:ChytridPathogen] == 2
        @test sm.entity_counts[:BacterialIsolate] == 7
        @test sm.entity_counts[:AntifungalMetabolite] == 5
        @test sm.entity_counts[:SurveillanceSite] == 6
        @test validate_graph(g).conforms
        @test validate_graph(g, vschema).conforms
        @test "10.1890/14-1837.1" in g.evidence_ledger.key_citations
        @test "10.3389/fvets.2021.728232" in g.evidence_ledger.key_citations
        @test "10.1093/nar/gkae1115" in g.evidence_ledger.key_citations

        dl = reason_datalog(g, shield_probiotic_triage_rules(); track_provenance = true)
        @test Datalog.has_fact(dl, :biosafety_rejected, :serratia_marcescens, :bd_gpl)
        @test !Datalog.has_fact(dl, :recommended_probiotic, :serratia_marcescens, :salamandra_salamandra, :bsal, :eifel_streams)
        @test Datalog.has_fact(dl, :recommended_probiotic, :shield_jliv_amp1, :salamandra_salamandra, :bsal, :eifel_streams)
        @test Datalog.has_fact(dl, :recommended_probiotic, :janthinobacterium_lividum, :triturus_cristatus, :bd_gpl, :cambridgeshire_fens)
        @test Datalog.has_fact(dl, :bsal_emergency_site, :eifel_streams, :salamandra_salamandra)
        @test explain_derivation(dl, :recommended_probiotic, :shield_jliv_amp1, :salamandra_salamandra, :bsal, :eifel_streams) !== nothing

        prog = shield_holobiont_problog()
        cmp = compare_policy_scenarios(
            prog,
            [
                :no_action => ["probiotic_bioaugmentation" => false, "thermal_refugia" => false],
                :probiotic => ["probiotic_bioaugmentation" => true, "thermal_refugia" => false],
                :thermal => ["probiotic_bioaugmentation" => false, "thermal_refugia" => true],
                :combined => ["probiotic_bioaugmentation" => true, "thermal_refugia" => true],
            ];
            exact = true,
        )
        @test cmp[:combined, "population_persistence"] > cmp[:probiotic, "population_persistence"]
        @test cmp[:probiotic, "population_persistence"] > cmp[:no_action, "population_persistence"]
        @test cmp[:thermal, "population_persistence"] > cmp[:no_action, "population_persistence"]
    end

    @testset "4. UK Pollinator Multi-Stressor, Viral Spillover & AMP Immunity KG" begin
        g, vschema = pollinator_multistressor_kg()
        sm = graph_summary(g)
        @test sm.entity_counts[:Pollinator] == 7
        @test sm.entity_counts[:ForagePlant] == 6
        @test sm.entity_counts[:PollinatorVirus] == 5
        @test sm.entity_counts[:Agrochemical] == 5
        @test sm.entity_counts[:ImmuneDefence] == 5
        @test sm.entity_counts[:LandscapeSite] == 5
        @test validate_graph(g).conforms
        @test validate_graph(g, vschema).conforms
        @test "10.1002/ecy.3801" in g.evidence_ledger.key_citations
        @test "10.1080/10807039.2016.1169661" in g.evidence_ledger.key_citations
        @test "10.1093/nar/gkae1046" in g.evidence_ledger.key_citations
        @test "10.3390/v8030066" in g.evidence_ledger.key_citations

        dl = reason_datalog(g, pollinator_spillover_rules(); track_provenance = true)
        @test Datalog.has_fact(dl, :floral_spillover_hub, :trifolium_pratense, :apis_mellifera, :bombus_terrestris, :dwv_b)
        @test Datalog.has_fact(dl, :floral_spillover_hub, :brassica_napus, :apis_mellifera, :osmia_bicornis, :dwv_b)
        @test Datalog.has_fact(dl, :pesticide_virus_coexposure, :bombus_terrestris, :imidacloprid, :dwv_b)
        @test !Datalog.has_fact(dl, :pesticide_virus_coexposure, :bombus_terrestris, :azoxystrobin, :dwv_b)
        @test Datalog.has_fact(dl, :antiviral_candidate_match, :bombus_terrestris, :dwv_b, :dwv_defective_interfering)
        @test explain_derivation(dl, :pesticide_virus_coexposure, :bombus_terrestris, :imidacloprid, :dwv_b) !== nothing

        prog = pollinator_resilience_problog()
        cmp = compare_policy_scenarios(
            prog,
            [
                :status_quo => ["antiviral_resilience" => false, "floral_strip_buffer" => false],
                :antiviral => ["antiviral_resilience" => true, "floral_strip_buffer" => false],
                :combined => ["antiviral_resilience" => true, "floral_strip_buffer" => true],
            ];
            exact = true,
        )
        @test cmp[:antiviral, "dwv_epizootic"] < cmp[:status_quo, "dwv_epizootic"]
        @test cmp[:combined, "pollination_service_maintained"] > cmp[:status_quo, "pollination_service_maintained"]
    end

    @testset "5. FutureMoss Peatland Sphagnum Drought & Carbon KG" begin
        g, vschema = futuremoss_peatland_kg()
        sm = graph_summary(g)
        @test sm.entity_counts[:SphagnumSpecies] == 8
        @test sm.entity_counts[:PeatlandHabitat] == 5
        @test sm.entity_counts[:MicrobialGuild] == 3
        @test sm.entity_counts[:PeatlandSite] == 5
        @test validate_graph(g).conforms
        @test validate_graph(g, vschema).conforms
        @test "10.5061/dryad.0p36h" in g.evidence_ledger.key_citations
        @test "10.1186/2041-1480-4-43" in g.evidence_ledger.key_citations

        dl = reason_datalog(g, futuremoss_screening_rules(); track_provenance = true)
        @test Datalog.has_fact(dl, :drought_resilient_donor, :sphagnum_fuscum)
        @test Datalog.has_fact(dl, :drought_resilient_donor, :sphagnum_austinii)
        @test !Datalog.has_fact(dl, :drought_resilient_donor, :sphagnum_cuspidatum)
        @test Datalog.has_fact(dl, :drought_vulnerable_moss, :sphagnum_cuspidatum)
        @test Datalog.has_fact(dl, :drought_vulnerable_moss, :sphagnum_fallax)
        @test Datalog.has_fact(dl, :recommended_translocation, :sphagnum_fuscum, :thorne_moors)
        @test explain_derivation(dl, :recommended_translocation, :sphagnum_fuscum, :thorne_moors) !== nothing

        prog = futuremoss_drought_problog()
        cmp = compare_policy_scenarios(
            prog,
            [
                :drained => ["water_table_rewetting" => false, "drought_tolerant_sphagnum" => false],
                :rewet_only => ["water_table_rewetting" => true, "drought_tolerant_sphagnum" => false],
                :futuremoss_combined => ["water_table_rewetting" => true, "drought_tolerant_sphagnum" => true],
            ];
            exact = true,
        )
        @test cmp[:futuremoss_combined, "carbon_sink_persists"] > cmp[:rewet_only, "carbon_sink_persists"]
        @test cmp[:rewet_only, "carbon_sink_persists"] > cmp[:drained, "carbon_sink_persists"]
    end

    @testset "6. Marram Grass Coastal Dune & TA5 Biosafety KG" begin
        g, vschema = marram_dune_kg()
        sm = graph_summary(g)
        @test sm.entity_counts[:DunePlant] == 6
        @test sm.entity_counts[:DuneZone] == 5
        @test sm.entity_counts[:CoastalSite] == 4
        @test sm.entity_counts[:Jurisdiction] == 5
        @test sm.entity_counts[:DeploymentProposal] == 4
        @test validate_graph(g).conforms
        @test validate_graph(g, vschema).conforms
        @test "10.1111/gcb.14904" in g.evidence_ledger.key_citations
        @test "10.1111/j.1365-2745.2008.01430.x" in g.evidence_ledger.key_citations
        @test "10.1111/geb.13346" in g.evidence_ledger.key_citations

        dl = reason_datalog(g, marram_biosafety_rules(); track_provenance = true)
        @test Datalog.has_fact(dl, :invasive_range_conflict, :ammophila_arenaria, :us_pacific_nw)
        @test Datalog.has_fact(dl, :invasive_range_conflict, :ammophila_arenaria, :new_zealand)
        @test Datalog.has_fact(dl, :proposal_ta5_blocked, :pacific_nw_clonal_release, :ammophila_arenaria, :us_pacific_nw)
        @test Datalog.has_fact(dl, :proposal_ta5_blocked, :nz_dune_stabilisation, :ammophila_arenaria, :new_zealand)
        @test Datalog.has_fact(dl, :proposal_ta5_cleared, :uk_foredune_adaptation, :ammophila_arenaria, :uk_atlantic)
        @test !Datalog.has_fact(dl, :proposal_ta5_blocked, :uk_foredune_adaptation, :ammophila_arenaria, :uk_atlantic)
        @test Datalog.has_fact(dl, :high_burial_specialist, :ammophila_arenaria, :foredune)
        @test explain_derivation(dl, :proposal_ta5_blocked, :pacific_nw_clonal_release, :ammophila_arenaria, :us_pacific_nw) !== nothing

        prog = marram_dune_problog()
        cmp = compare_policy_scenarios(
            prog,
            [
                :unmanaged => ["burial_adapted_marram" => false, "ta5_containment_guardrail" => true],
                :adapted_contained => ["burial_adapted_marram" => true, "ta5_containment_guardrail" => true],
                :adapted_uncontained => ["burial_adapted_marram" => true, "ta5_containment_guardrail" => false],
            ];
            exact = true,
        )
        @test cmp[:adapted_contained, "coastal_flood_protection"] > cmp[:unmanaged, "coastal_flood_protection"]
        @test cmp[:adapted_contained, "off_range_invasion_risk"] == 1 // 50
        @test cmp[:adapted_uncontained, "off_range_invasion_risk"] == 3 // 10

        # Semantic exports across all remaining TA1 KGs
        for builder in (
                flowering_and_seed_kg,
                shield_amphibian_holobiont_kg,
                pollinator_multistressor_kg,
                futuremoss_peatland_kg,
                marram_dune_kg,
            )
            gk, _ = builder()
            @test !isempty(export_turtle(gk))
            @test !isempty(export_jsonld(gk))
            @test occursin("prov:Entity", export_prov_o(gk))
        end
    end
end
