# Building Your Own Ecological Knowledge Graph from a Species Table
Simon Frost

- [Ecological question](#ecological-question)
  - [Key terms used in this tutorial](#key-terms-used-in-this-tutorial)
- [1. Define a typed schema
  (`EcoSchema`)](#1-define-a-typed-schema-ecoschema)
- [2. Ingest a species table and survey records
  (`ingest_table!`)](#2-ingest-a-species-table-and-survey-records-ingest_table)
- [3. Validate data quality with SHACL-style contracts
  (`validate_graph`)](#3-validate-data-quality-with-shacl-style-contracts-validate_graph)
- [4. Query the graph (`path_query`, `filter_entities`, `aggregate_by`,
  `reason_datalog`)](#4-query-the-graph-path_query-filter_entities-aggregate_by-reason_datalog)
- [5. Export to tables, W3C Semantic Web formats, and GraphViz
  DOT](#5-export-to-tables-w3c-semantic-web-formats-and-graphviz-dot)
- [Next steps](#next-steps)

## Ecological question

Suppose a coastal monitoring team has a spreadsheet of field survey
records—species observed across rocky reef and seagrass sites, their
mean body sizes, IUCN conservation statuses, and survey counts—together
with a list of known feeding and habitat links.

> **How do we turn a plain ecological table into a typed,
> provenance-tracked knowledge graph, automatically check that every
> record obeys our data-quality rules, answer multi-hop food-web
> questions, and export the graph for collaborators and Semantic Web
> tools?**

Every built-in dataset in `EcologicalKnowledgeGraphs.jl` (vignettes
01–10) comes pre-assembled. This introductory tutorial builds a small
coastal food-web knowledge graph **from scratch** using only your own
tables and rules.

### Key terms used in this tutorial

| Term | Plain-language meaning |
|:---|:---|
| **Knowledge graph** (`EcoKnowledgeGraph`) | A network of named **entities** (species, habitats, survey records) connected by labelled **relations** (`feeds_on`, `inhabits`) and annotated with key–value **properties** (`size_cm`, `count`). |
| **Schema** (`EcoSchema`) | A blueprint listing allowed entity classes, valid source/target classes for each relation, and expected property types or numeric ranges. |
| **Provenance** (`EntryProvenance`) | A record attached to each entity or link stating where the fact came from and its evidence grade (`:empirical`, `:meta_analysis`, `:proxy_taxon`, `:expert_elicitation`, or `:knowledge_gap`). |
| **SHACL-style validation** (`ValidationSchema`, `validate_graph`) | Declarative data-contract rules (inspired by the W3C SHACL standard) that flag missing links, out-of-range measurements, invalid category labels, or unattributed entries. |
| **Property-path query** (`path_query`) | A multi-hop graph traversal such as “follow one or more `feeds_on` links” (`one_or_more(:feeds_on)`) to find every prey species in a predator’s food chain. |
| **Turtle / JSON-LD / PROV-O** | Standard W3C Semantic Web text formats for sharing graphs and their scientific provenance outside Julia. |

## 1. Define a typed schema (`EcoSchema`)

We start by declaring three entity classes (`:Species`, `:Habitat`,
`:SurveyRecord`), four relation types (`:feeds_on`, symmetric
`:competes_with`, `:inhabits`, and `:observed_species`), and property
constraints (`size_cm`, `iucn_status`, `count`, `site_name`).

``` julia
using Datalog: Datalog
using EcologicalKnowledgeGraphs
using Plots
using Tables: Tables

schema = EcoSchema(
    :coastal_survey_schema,
    [
        EntitySpec(:Species; description = "Coastal marine taxon"),
        EntitySpec(:Habitat; description = "Benthic habitat type"),
        EntitySpec(:SurveyRecord; description = "Field observation event"),
    ],
    [
        RelationSpec(:feeds_on, :Species, :Species; description = "Predator-prey link"),
        RelationSpec(:competes_with, :Species, :Species; symmetric = true, description = "Resource competition"),
        RelationSpec(:inhabits, :Species, :Habitat; description = "Primary habitat association"),
        RelationSpec(:observed_species, :SurveyRecord, :Species; description = "Species recorded in survey"),
    ],
    [
        PropertySpec(:size_cm, :Species, Float64; min_value = 0.0, max_value = 500.0),
        PropertySpec(:iucn_status, :Species, String; allowed_values = ["LC", "NT", "VU", "EN"]),
        PropertySpec(:count, :SurveyRecord, Int; min_value = 0),
        PropertySpec(:site_name, :SurveyRecord, String),
    ];
    base_iri = "https://ecorecipes.org/kg/coastal_tutorial/",
)

g = EcoKnowledgeGraph(:coastal_tutorial; schema = schema)
println(schema)
```

    EcoSchema(:coastal_survey_schema, 3 entities, 4 relations, 4 properties)

## 2. Ingest a species table and survey records (`ingest_table!`)

First we ingest a plain `Tables.jl`-compatible table of species traits
and habitat links using `TableMapping`, `EntityRefCol` (automatically
creating referenced `:Habitat` nodes), and `PropertyCol`. Each entry
receives an `EntryProvenance` tag recording whether it comes from field
data (`:empirical`) or expert judgement (`:expert_elicitation`).

``` julia
prov_trait = EntryProvenance(;
    grade = :empirical,
    citation_key = "CoastalSurvey2025",
    source = "Illustrative regional reef & seagrass monitoring ledger",
    note = "Species body lengths and IUCN statuses",
)
prov_survey = EntryProvenance(;
    grade = :empirical,
    citation_key = "CoastalSurvey2025",
    source = "2025 summer transect counts",
    note = "Standardised visual belt transects",
)
prov_diet = EntryProvenance(;
    grade = :expert_elicitation,
    citation_key = "FoodWebPanel2025",
    source = "Qualitative trophic link matrix",
    note = "Established temperate reef feeding links",
)

species_table = [
    (id = "otter", name = "Sea Otter", habitat = "kelp_forest", size_cm = 125.0, status = "EN"),
    (id = "crab", name = "Edible Crab", habitat = "rocky_reef", size_cm = 18.0, status = "LC"),
    (id = "urchin", name = "Purple Urchin", habitat = "kelp_forest", size_cm = 7.5, status = "LC"),
    (id = "limpet", name = "Common Limpet", habitat = "rocky_reef", size_cm = 4.5, status = "LC"),
    (id = "kelp", name = "Oarweed Kelp", habitat = "kelp_forest", size_cm = 180.0, status = "LC"),
    (id = "seagrass", name = "Eelgrass", habitat = "seagrass_bed", size_cm = 60.0, status = "VU"),
]

species_mapping = TableMapping(
    :Species,
    :id;
    label_col = :name,
    relations = [
        EntityRefCol(:inhabits, :habitat; target_kind = :Habitat, create_missing = true),
    ],
    properties = [
        PropertyCol(:size_cm, :size_cm),
        PropertyCol(:iucn_status, :status),
    ],
    default_provenance = prov_trait,
)

rep_sp = ingest_table!(g, species_table, species_mapping)

survey_table = [
    (obs_id = 1, sp = "otter", site = "North Bay", count = 4),
    (obs_id = 2, sp = "urchin", site = "North Bay", count = 38),
    (obs_id = 3, sp = "kelp", site = "North Bay", count = 95),
    (obs_id = 4, sp = "crab", site = "South Cove", count = 16),
    (obs_id = 5, sp = "limpet", site = "South Cove", count = 64),
    (obs_id = 6, sp = "seagrass", site = "East Lagoon", count = 42),
]

survey_mapping = TableMapping(
    :SurveyRecord,
    :obs_id;
    id_prefix = "obs_",
    label_col = :site,
    relations = [EntityRefCol(:observed_species, :sp; target_kind = :Species)],
    properties = [PropertyCol(:site_name, :site), PropertyCol(:count, :count)],
    default_provenance = prov_survey,
)

rep_obs = ingest_table!(g, survey_table, survey_mapping)

md_table(
    ["Ingestion step", "Rows processed", "Entities added", "Relations added"],
    [
        ["Species & habitats", rep_sp.rows_processed, rep_sp.entities_added, rep_sp.relations_added],
        ["Survey transects", rep_obs.rows_processed, rep_obs.entities_added, rep_obs.relations_added],
    ],
)
```

| Ingestion step     | Rows processed | Entities added | Relations added |
|:-------------------|---------------:|---------------:|----------------:|
| Species & habitats |              6 |              9 |               6 |
| Survey transects   |              6 |              6 |               6 |

Next we add ecological feeding and competition interactions with
`add_relation!` (using `strict = true` so the schema immediately rejects
invalid source/target classes). Because `:competes_with` was declared
`symmetric = true`, adding `(:urchin, :competes_with, :limpet)`
automatically creates the reverse edge too.

``` julia
trophic_links = [
    (:otter, :feeds_on, :urchin),
    (:otter, :feeds_on, :crab),
    (:crab, :feeds_on, :limpet),
    (:urchin, :feeds_on, :kelp),
    (:limpet, :feeds_on, :kelp),
    (:urchin, :competes_with, :limpet),
]

for (src, rel, dst) in trophic_links
    add_relation!(g, src, rel, dst; strict = true, provenance = prov_diet)
end

# Attach provenance to auto-created habitat entities so the entire graph is 100% attributed
for hab in entities(g; kind = :Habitat)
    set_entity_provenance!(g, hab.id, prov_trait)
end
# Also attribute the auto-generated reverse symmetric competition edge
set_edge_provenance!(g, :limpet, :competes_with, :urchin, prov_diet)

sm = graph_summary(g)
audit = assert_complete_provenance(g)
println("Graph summary: $(sm.n_entities) entities, $(sm.n_relations) directed edges.")
println(audit)
```

    Graph summary: 15 entities, 19 directed edges.
    ProvenanceAudit(:coastal_tutorial, entities=15/15, edges=19/19, complete=true)

## 3. Validate data quality with SHACL-style contracts (`validate_graph`)

A `ValidationSchema` enforces domain rules beyond basic types: every
`:SurveyRecord` must link to exactly one `:Species`, have a nonnegative
integer `:count`, and carry scientific provenance
(`require_provenance = true`). Let’s verify our clean graph passes, then
inject a corrupted record into a copy to see the validator catch every
violation:

``` julia
vschema = ValidationSchema(
    [
        NodeShape(
            :Species;
            relations = [RelationConstraint(:inhabits; min_count = 1, target_kind = :Habitat)],
            properties = [
                PropertyConstraint(:size_cm; min_count = 1, value_type = Float64, min_value = 0.0, max_value = 500.0),
                PropertyConstraint(:iucn_status; min_count = 1, value_type = String, allowed_values = ["LC", "NT", "VU", "EN"]),
            ],
        ),
        NodeShape(
            :SurveyRecord;
            relations = [RelationConstraint(:observed_species; min_count = 1, max_count = 1, target_kind = :Species)],
            properties = [
                PropertyConstraint(:count; min_count = 1, value_type = Int, min_value = 0),
                PropertyConstraint(:site_name; min_count = 1, value_type = String),
            ],
        ),
    ];
    require_provenance = true,
)

rep_clean = validate_graph(g, vschema)

# Test failure detection on a copy with a negative count, missing species link, and no provenance
g_bad = copy(g)
add_entity!(g_bad, :obs_bad, :SurveyRecord; properties = (site_name = "North Bay", count = -3))
rep_bad = validate_graph(g_bad, vschema)

md_table(
    ["Check", "Conforms?", "Violation count"],
    [
        ["Clean coastal graph", rep_clean.conforms, length(rep_clean.violations)],
        ["Copy with corrupted `:obs_bad`", rep_bad.conforms, length(rep_bad.violations)],
    ],
)
```

| Check                          | Conforms? | Violation count |
|:-------------------------------|----------:|----------------:|
| Clean coastal graph            |       yes |               0 |
| Copy with corrupted `:obs_bad` |        no |               3 |

## 4. Query the graph (`path_query`, `filter_entities`, `aggregate_by`, `reason_datalog`)

Now we can answer ecological questions directly from the graph:

- Which species lie anywhere downstream in the sea otter’s food chain
  (`one_or_more(:feeds_on)`)?
- Which habitats does the sea otter indirectly depend on
  (`path_seq(one_or_more(:feeds_on), :inhabits)`)?
- Which species are threatened (`iucn_status in ("VU", "EN")`)?
- What is the total individual count recorded at each monitoring site
  (`aggregate_by`)?
- Why does `:otter` indirectly depend on `:kelp` (`reason_datalog` +
  `explain_derivation`)?

``` julia
otter_prey_chain = path_query(g, :otter, one_or_more(:feeds_on))
otter_habitats = path_query(g, :otter, path_seq(one_or_more(:feeds_on), :inhabits))
threatened = [e.label for e in filter_entities(g, :Species; iucn_status = s -> s in ("VU", "EN"))]
site_totals = aggregate_by(g, :SurveyRecord, :site_name, :count; agg = sum)

dl = reason_datalog(
    g,
    """
    trophic_dep(X, Y) :- feeds_on(X, Y).
    trophic_dep(X, Z) :- trophic_dep(X, Y), feeds_on(Y, Z).
    """,
)
proof = explain_derivation(dl, :trophic_dep, :otter, :kelp)

md_table(
    ["Ecological query", "Result"],
    [
        ["Transitive prey of `:otter`", join(string.(otter_prey_chain), ", ")],
        ["Habitats supporting `:otter` food chain", join(string.(otter_habitats), ", ")],
        ["Threatened species (VU/EN)", join(threatened, ", ")],
        ["Datalog derivation for `trophic_dep(:otter, :kelp)`", string(proof)],
    ],
)
```

| Ecological query | Result |
|:---|---:|
| Transitive prey of `:otter` | crab, kelp, limpet, urchin |
| Habitats supporting `:otter` food chain | kelp*forest, rocky*reef |
| Threatened species (VU/EN) | Sea Otter, Eelgrass |
| Datalog derivation for `trophic_dep(:otter, :kelp)` | trophic_dep(otter, kelp) \[rule 2\] |

trophic*dep(otter, urchin) \[rule 1\] feeds*on(otter, urchin) \[EDB\]
feeds_on(urchin, kelp) \[EDB\] \|

``` julia
sites_sorted = sort(collect(keys(site_totals)))
counts_sorted = [site_totals[s] for s in sites_sorted]
p_sites = bar(
    sites_sorted, counts_sorted;
    legend = false, color = [:steelblue, :forestgreen, :darkorange],
    ylabel = "Total observed count", xlabel = "Monitoring site",
    title = "Survey counts aggregated from the knowledge graph",
)
png_figure(p_sites)
```

<div id="fig-tutorial-site-counts">

![](00_building_a_knowledge_graph_files/figure-commonmark/fig-tutorial-site-counts-output-1.png)

Figure 1: Total individuals recorded per monitoring site aggregated
directly from `:SurveyRecord` entities via `aggregate_by`.

</div>

## 5. Export to tables, W3C Semantic Web formats, and GraphViz DOT

Finally, the graph exports without any external dependencies back to
`Tables.jl` tables (`export_entity_table`, `export_relation_table`), W3C
RDF Turtle (`export_turtle`), N-Triples (`export_ntriples`), JSON-LD
(`export_jsonld`), W3C PROV-O provenance (`export_prov_o`), and GraphViz
DOT (`to_dot`):

``` julia
sp_tbl = export_entity_table(g, :Species)
feed_tbl = export_relation_table(g, :feeds_on)
ttl = export_turtle(g)
jld = export_jsonld(g)
prov_ttl = export_prov_o(g)
dot_str = to_dot(g; relations = [:feeds_on, :inhabits], title = "Coastal Food Web")

md_table(
    ["Export format", "Function", "Size / preview"],
    [
        ["Species table (`Tables.jl`)", "`export_entity_table`", "$(length(sp_tbl)) rows"],
        ["Feeding links table (`Tables.jl`)", "`export_relation_table`", "$(length(feed_tbl)) rows"],
        ["RDF Turtle", "`export_turtle`", "$(length(split(ttl, '\n'))) lines"],
        ["JSON-LD", "`export_jsonld`", "$(ncodeunits(jld)) bytes"],
        ["W3C PROV-O", "`export_prov_o`", "$(length(split(prov_ttl, '\n'))) lines"],
        ["GraphViz DOT", "`to_dot`", "$(length(split(dot_str, '\n'))) lines"],
    ],
)
```

| Export format                     |                Function | Size / preview |
|:----------------------------------|------------------------:|---------------:|
| Species table (`Tables.jl`)       |   `export_entity_table` |         6 rows |
| Feeding links table (`Tables.jl`) | `export_relation_table` |         5 rows |
| RDF Turtle                        |         `export_turtle` |      414 lines |
| JSON-LD                           |         `export_jsonld` |    18469 bytes |
| W3C PROV-O                        |         `export_prov_o` |      603 lines |
| GraphViz DOT                      |                `to_dot` |       28 lines |

## Next steps

With the core build–validate–query–export workflow in hand, explore the
ten domain case studies—starting with the [Northeastern Atlantic Marine
Food Web Knowledge
Graph](../01_marine_food_web_knowledge_graph/01_marine_food_web_knowledge_graph.md)
or the [UK Ash Dieback Knowledge
Graph](../02_uk_ash_dieback_knowledge_graph/02_uk_ash_dieback_knowledge_graph.md).
