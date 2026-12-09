# Shared presentation helpers for EcologicalKnowledgeGraphs.jl vignettes.

using EcologicalKnowledgeGraphs: provenance_audit, provenance_summary_table
using Markdown: Markdown
using Plots: Plots

ENV["GKSwstype"] = get(ENV, "GKSwstype", "100")
Plots.default(;
    size = (820, 460),
    dpi = 220,
    legend = :topright,
    framestyle = :box,
    titlefontsize = 11,
    guidefontsize = 10,
    tickfontsize = 9,
    legendfontsize = 8,
    left_margin = 7Plots.mm,
    right_margin = 5Plots.mm,
    bottom_margin = 7Plots.mm,
    top_margin = 5Plots.mm,
    linewidth = 2,
)

fmt(x::Bool; digits = 3) = x ? "yes" : "no"
fmt(x::Integer; digits = 3) = string(x)
function fmt(x::Rational; digits = 4)
    return "$(numerator(x))/$(denominator(x)) ($(round(Float64(x); digits)))"
end
function fmt(x::AbstractFloat; digits = 3)
    isnan(x) && return "NaN"
    isinf(x) && return x > 0 ? "Inf" : "-Inf"
    r = round(x; digits)
    return r == round(r) && digits <= 2 ? string(Int(round(r))) : string(r)
end
fmt(x::Symbol; digits = 3) = "`:" * String(x) * "`"
fmt(::Nothing; digits = 3) = "—"
fmt(x; digits = 3) = string(x)

function md_table(header, rows; digits = 3)
    cell(x) = x isa AbstractString ? x : fmt(x; digits)
    io = IOBuffer()
    println(io, "| ", join(cell.(header), " | "), " |")
    println(io, "|:--", repeat("|--:", length(header) - 1), "|")
    for r in rows
        println(io, "| ", join(cell.(r), " | "), " |")
    end
    return Markdown.parse(String(take!(io)))
end

struct PNGFigure{P}
    plot::P
end
png_figure(plot) = PNGFigure(plot)
Base.show(io::IO, m::MIME"image/png", f::PNGFigure) = show(io, m, f.plot)
Base.show(io::IO, ::MIME"text/plain", ::PNGFigure) = print(io, "figure")

const _PROVENANCE_GRADE_LABELS = Dict{Symbol, String}(
    :empirical => "Empirical",
    :meta_analysis => "Meta-analysis",
    :proxy_taxon => "Proxy taxon",
    :expert_elicitation => "Expert elicitation",
    :knowledge_gap => "Knowledge gap",
)

function provenance_audit_table(g)
    audit = provenance_audit(g)
    summary_rows = provenance_summary_table(g)
    n_tot = audit.total_entities + audit.total_edges
    n_attr = audit.attributed_entities + audit.attributed_edges
    attr_pct = n_tot == 0 ? 100.0 : round(100.0 * n_attr / n_tot; digits = 1)
    rows = Any[
        [
            r.grade,
            r.entity_count,
            r.edge_count,
            r.total_count,
            string(round(r.total_pct; digits = 1), "%"),
        ] for r in summary_rows
    ]
    push!(
        rows,
        [
            "**Total (attributed)**",
            "$(audit.attributed_entities)/$(audit.total_entities)",
            "$(audit.attributed_edges)/$(audit.total_edges)",
            "$(n_attr)/$(n_tot)",
            "$(attr_pct)% (`complete = $(audit.complete)`)",
        ],
    )
    return md_table(
        ["Evidence Grade", "Entities", "Edges", "Total Entries", "Share (%)"],
        rows,
    )
end

function provenance_breakdown_plot(g; title = "Per-entry provenance breakdown")
    audit = provenance_audit(g)
    summary_rows = provenance_summary_table(g)
    grades_rev = reverse(summary_rows)
    labels = [_PROVENANCE_GRADE_LABELS[r.grade] for r in grades_rev]
    ent_vals = [Float64(r.entity_count) for r in grades_rev]
    edge_vals = [Float64(r.edge_count) for r in grades_rev]
    y_pos = collect(1:length(labels))
    max_val = max(1.0, maximum(vcat(ent_vals, edge_vals)))
    n_tot = audit.total_entities + audit.total_edges

    p = Plots.plot(;
        yticks = (y_pos, labels),
        ylims = (0.35, length(labels) + 1.65),
        xlims = (0.0, max_val * 1.24),
        xlabel = "Entry count (total = $(n_tot), complete = $(audit.complete))",
        title = title,
        titlefontsize = 11,
        guidefontsize = 10,
        tickfontsize = 9,
        legendfontsize = 9,
        legend = :top,
        legend_columns = 2,
        framestyle = :box,
        size = (780, 380),
        dpi = 220,
        left_margin = 10Plots.mm,
        right_margin = 8Plots.mm,
        bottom_margin = 6Plots.mm,
        top_margin = 4Plots.mm,
    )
    nz_ent = findall(>(0.0), ent_vals)
    nz_edge = findall(>(0.0), edge_vals)
    if !isempty(nz_ent)
        Plots.bar!(
            p,
            y_pos[nz_ent] .+ 0.18,
            ent_vals[nz_ent];
            orientation = :h,
            bar_width = 0.34,
            color = "#0072B2",
            linecolor = "#0B3D5C",
            linewidth = 1,
            alpha = 0.9,
            label = "Entities (n = $(audit.total_entities))",
        )
    end
    if !isempty(nz_edge)
        Plots.bar!(
            p,
            y_pos[nz_edge] .- 0.18,
            edge_vals[nz_edge];
            orientation = :h,
            bar_width = 0.34,
            color = "#E69F00",
            linecolor = "#8A5E00",
            linewidth = 1,
            alpha = 0.9,
            label = "Edges (n = $(audit.total_edges))",
        )
    end
    pad = max_val * 0.02
    for (idx, r) in enumerate(grades_rev)
        if r.entity_count > 0
            Plots.annotate!(
                p,
                Float64(r.entity_count) + pad,
                idx + 0.18,
                Plots.text("$(r.entity_count)", 8, :left, "#1A202C"),
            )
        end
        if r.edge_count > 0
            Plots.annotate!(
                p,
                Float64(r.edge_count) + pad,
                idx - 0.18,
                Plots.text("$(r.edge_count)", 8, :left, "#1A202C"),
            )
        end
    end
    return p
end
