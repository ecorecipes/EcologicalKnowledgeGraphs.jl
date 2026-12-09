# EcologicalKnowledgeGraphs.jl

Pure-Julia, MIT-licensed, `Catlab`-free Julia 1.13 package for **typed ecological
knowledge graphs**: combining schema-backed entity–relation–property graphs, `Tables.jl`
field-survey ingestion, SHACL-inspired contract validation, multi-hop property-path
queries, stratified semi-naive `Datalog.jl` reasoning with derivation proof trees, exact
ROBDD `ProbLog.jl` trophic cascades and causal `do`-interventions, Stafford et al. (2015)
`bbnet` triangulation (with sign-corrected probabilistic lowering), and zero-dependency
W3C Turtle, N-Triples, JSON-LD, PROV-O, and GraphViz DOT export.

## Core Design Principles

- **Lean, Catlab-free core (`[deps]`):** depends only on `Datalog`,
  `EcologicalInterfaces`, `ModelProvenance`, `ProbLog`, and `Tables` — zero `Catlab`,
  `DuckDB`, `SQLite`, `LMDB`, `Arrow`, `Graphviz_jll`, `HTTP`, `EzXML`, or `Plots`.
- **Declarative data contracts:** `EcoSchema` and `ValidationSchema` validate required
  links, cardinality limits, target entity classes, value types, inclusive numeric ranges
  (e.g. `-4 <= weight <= 4`, `0 <= infection_pct <= 100`), and controlled vocabularies.
- **Exact logic & probabilistic cascades:** lowers directly into `Datalog.jl` (with
  minimal-depth proof trees via `explain_derivation`) and `ProbLog.jl` (exact
  `Rational{BigInt}` ROBDD weighted model counting with causal `do`-interventions).
- **Sign-faithful `bbnet` triangulation:** implements Stafford et al. (2015) iterative
  propagation alongside sign-corrected `bbnet_to_problog` (separating `w > 0`
  `facilitates` from `w < 0` `suppresses` so strong suppression `-4` maps to high
  suppression probability `0.8`, never inverted `0.1`).
- **Four zero-overwrite weak-dependency extensions:**
  - `DecisionAnalysis` (`kg_decision_problem` for exact `decide`, `evpi`, `evsi`, and
    `ChanceGuardrail` audits)
  - `CausalLoopDiagrams` (`to_causal_loop_diagram`, `to_ranked_causal_loop_diagram`)
  - `LogicalEcologicalNetworks` (`to_boolean_network`, `to_signed_ranked_network`)
  - `BayesianNetworks` (`to_bayesian_network` compiling acyclic interaction models to
    calibrated `BayesModel` CPTs)

## Quick Start

```julia
using EcologicalKnowledgeGraphs

# Load the built-in NE Atlantic marine food web (14 species, 18 feeding links, 20 surveys)
g = marine_food_web_kg()
validate_graph(g)

# Multi-hop property paths: all prey in the orca's transitive food chain
orca_chain = path_query(g, :orca, one_or_more(:feeds_on))

# Stratified Datalog reasoning with proof trees
dl = reason_datalog(g, """
    depends_on(X, Y) :- feeds_on(X, Y).
    depends_on(X, Z) :- depends_on(X, Y), depends_on(Y, Z).
""")
explain_derivation(dl, :depends_on, :orca, :phytoplankton)

# Stafford et al. (2015) rocky shore bbnet + sign-corrected exact ProbLog
rs = rocky_shore_bbnet()
prop = bbnet_propagate(rs, [:dogwhelk => -4])
pl = bbnet_to_problog(rs; queries = ["indirect_facilitation(dogwhelk, green_algae)"])
evaluate_cascade(pl; exact = true)
```

## Vignettes

1. **NE Atlantic Marine Food Web Knowledge Graph** (`vignettes/01_marine_food_web_knowledge_graph/`)
2. **UK Ash Dieback Knowledge Graph** (`vignettes/02_uk_ash_dieback_knowledge_graph/`)
3. **Stafford et al. (2015) Rocky Shore & MPA Triangulation** (`vignettes/03_bbnet_rocky_shore_and_mpa_triangulation/`)

## License

MIT License — Copyright (c) 2026 Simon Frost.
