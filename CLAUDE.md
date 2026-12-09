# EcologicalKnowledgeGraphs.jl

Pure-Julia, MIT-licensed, `Catlab`-free Julia 1.13 package (UUID
`35b5beb2-7309-4924-8a38-ba25f0a14f42`) for typed ecological knowledge graphs, SHACL-style
validation, multi-hop path queries, `Datalog.jl` reasoning, `ProbLog.jl` cascades,
Stafford et al. (2015) `bbnet` triangulation, and semantic-web / PROV-O / DOT export.

## Architecture & Invariants

- **Lean, pure-Julia `[deps]`:** `Datalog`, `EcologicalInterfaces`, `ModelProvenance`,
  `ProbLog`, `Tables`. Zero `Catlab`, `ACSets`, `CSV`, `DataFrames`, `DuckDB`, `SQLite`,
  `Graphviz_jll`, `EzXML`, `HTTP`, or `Plots` in core `[deps]`.
- **Open-interchange KGX & GloBI I/O:** `import_kgx` / `export_kgx` (Biolink KGX) and
  `import_globi` / `export_globi` (GloBI with OBO `RO_*` URIs) parse files, `IO`, and
  `Tables.jl` tables in pure Julia with lossless round-trip and automatic
  `ModelProvenance.EvidenceLedger` population.
- **Indexed typed graph store:** `EcoKnowledgeGraph` maintains deterministic insertion
  order (`entity_order`), per-kind buckets (`by_kind`), O(1) edge lookup (`edge_index`),
  and forward/reverse adjacency maps (`out_adj`, `in_adj`). Symmetric schema relations
  automatically keep forward and reverse directed edges synchronized.
- **Sign-corrected `bbnet` ProbLog lowering:** `bbnet_to_problog` strictly separates
  positive facilitation (`w > 0 => p::facilitates(u, v)`) from negative suppression
  (`w < 0 => p::suppresses(u, v)`) using monotone magnitude probability `abs(w) // 5`
  (so strong suppression `-4` maps to `4//5 = 0.8`, fixing naive `scale_to_prob`
  sign inversion), paired with exact signed cascade rules.
- **Fail-closed acyclicity for Bayesian networks:** `to_bayesian_network` rejects cyclic
  `BBNetModel` graphs with `KGValidationError` unless `break_cycles = true` or explicit
  `drop_edges` are supplied (delegating to `acyclic_bbnet`). Under `:bbnet_logodds`,
  single-parent conditional probabilities match `bbnet_scale_to_prob(w)` identically and
  neutral priors yield exact `0.5` marginals across the DAG.
- **Zero-overwrite weak-dependency extensions:** all four companion bridges in `ext/`
  dispatch through `Base.get_extension` stubs in `src/extensions.jl`, throwing
  `MissingKGExtensionError` when unloaded.
- **Quality gates:** Aqua 11/11, JET `0` reports, zero `Core.Box`, 100% exported docstring
  coverage, zero ADR 0009 reserved names, Runic exit `0`, strict Documenter
  (`checkdocs = :exports, warnonly = false`), and `scripts/sync_vignettes.jl --check`
  exit `0`.

## Verification Commands

- Formatter check:
  `Runic.main(["--check", "--diff", "."])`
- Vignette sync check:
  `julia +1.13 scripts/sync_vignettes.jl --check`
- Strict docs build:
  `julia +1.13 --project=docs docs/make.jl --no-deploy`
