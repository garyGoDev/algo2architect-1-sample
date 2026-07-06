# plot_dag.jl
#
# Visualisation for the PC-algorithm output. This file owns ALL plotting/PNG logic so that if you're only interested in the data science just look at run_pc.jl
#
# Usage (from run_pc.jl or the REPL):
#   include("plot_dag.jl")
#   plot_cpdag(est_g, labels)          
# est_g is the CPDAG, labels the node names
#
# Accuracy note: I found that CausalInference's own GraphRecipes helper (plot_pc_graph_recipes) come out as misleading DOUBLE arrows (a feedback loop). That is wrong: an undirected CPDAG edge means "orientation unknown", not causes each other". Not sure if this is my mistake or by design / bug.
#
# `prepare_pc_graph` gives the canonical, unambiguous representation: each pair is collapsed to a single edge tagged "->" (directed) or "--" (undirected). Split those into two graphs and draw them as two layers over ONE shared layout:
#   * undirected edges -> plain lines, no arrowheads
#   * directed edges   -> single arrowheads
# The result looks ugly but is correct. Feel free to improve the aesthetics yourself!

# Render off-screen: tell GR to use the file/offscreen workstation instead of trying to open a Qt window (which fails and hangs on headless machines).
ENV["GKSwstype"] = "100"

using CausalInference
using Graphs
using GraphRecipes
using Plots
gr()
using NetworkLayout
using Random

# Render a single connected component (given as global vertex ids) to a PNG.
function render_component(objs, labels, component, filename)
    local_id = Dict(v => i for (i, v) in enumerate(component))
    m = length(component)
    dir_g   = SimpleDiGraph(m)  # oriented (directed) edges
    undir_g = SimpleGraph(m)    # unoriented (undirected) edges
    sub_g   = SimpleGraph(m)    # component skeleton, used to fix a shared layout
    for e in edges(objs.plot_g)
        (haskey(local_id, src(e)) && haskey(local_id, dst(e))) || continue
        a, b = local_id[src(e)], local_id[dst(e)]
        add_edge!(sub_g, a, b)
        if objs.edge_styles[(src(e), dst(e))] == "->"
            add_edge!(dir_g, a, b)
        else
            add_edge!(undir_g, a, b)
        end
    end

    comp_labels = labels[component]

    # Small components (e.g. an isolated pair) get oversized node circles under the
    # default weighting, so shrink the node size for them.
    ns = m <= 3 ? 0.06 : 0.12

    # Deterministic layout so both layers align (seed for reproducible figures).
    Random.seed!(20260706)
    pts = NetworkLayout.stress(adjacency_matrix(sub_g))
    xs = Float64[p[1] for p in pts]
    ys = Float64[p[2] for p in pts]

    # Layer 1: undirected edges (no arrows) + the nodes and labels. If a component
    # happens to be entirely directed, there are no undirected edges to draw, so we
    # make the directed graph the base layer instead (GraphRecipes errors on an
    # edgeless graph, hence the guards).
    if ne(undir_g) > 0
        plt = graphplot(
            undir_g;
            x         = xs,
            y         = ys,
            names     = comp_labels,
            nodeshape = :circle,
            nodesize  = ns,
            fontsize  = 9,
            nodecolor = :lightblue,
            curves    = false,
            linewidth = 1.5,
            arrow     = false,
            axis_buffer = 0.35,
            size      = (900, 700),
        )

        # Layer 2: directed edges (arrowheads) on the same coordinates; nodes hidden.
        if ne(dir_g) > 0
            graphplot!(
                plt,
                dir_g;
                x               = xs,
                y               = ys,
                names           = String[],
                nodesize        = ns,
                nodealpha       = 0.0,
                nodestrokealpha = 0.0,
                curves          = false,
                linewidth       = 1.5,
                arrow           = Plots.arrow(:closed, :head, 2.0, 1.4),
            )
        end
    else
        plt = graphplot(
            dir_g;
            x         = xs,
            y         = ys,
            names     = comp_labels,
            nodeshape = :circle,
            nodesize  = ns,
            fontsize  = 9,
            nodecolor = :lightblue,
            curves    = false,
            linewidth = 1.5,
            arrow     = Plots.arrow(:closed, :head, 2.0, 1.4),
            axis_buffer = 0.35,
            size      = (900, 700),
        )
    end

    savefig(plt, filename)
    return filename
end

"""
    plot_cpdag(est_g, labels; outdir = "output")

Save the learned CPDAG `est_g` (with node `labels`) as PNG figures, one per
connected component. The largest component keeps the plain `pc_dag.png` name;
smaller clusters are numbered (`pc_dag_2.png`, ...). Directed edges are drawn
with arrowheads, undirected edges as plain lines.
"""
function plot_cpdag(est_g, labels; outdir = "output")
    objs = CausalInference.prepare_pc_graph(est_g, labels)
    n = nv(est_g)

    skel_g = SimpleGraph(n)  # full skeleton, used to find connected components
    for e in edges(objs.plot_g)
        add_edge!(skel_g, src(e), dst(e))
    end

    mkpath(outdir)

    # Components with at least one edge, largest first.
    components = sort(
        filter(c -> length(c) >= 2, connected_components(skel_g));
        by = length, rev = true,
    )

    println("\nSaving $(length(components)) component figure(s):")
    for (i, component) in enumerate(components)
        filename = i == 1 ? joinpath(outdir, "pc_dag.png") :
                            joinpath(outdir, "pc_dag_$(i).png")
        render_component(objs, labels, component, filename)
        println("  $(filename)  ($(length(component)) nodes: ", join(labels[component], ", "), ")")
    end
    println("(directed edges drawn with arrowheads; undirected edges drawn as plain lines)")
    return components
end
