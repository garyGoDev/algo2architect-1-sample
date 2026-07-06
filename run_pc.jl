# run_pc.jl
#
# Runs the PC algorithm on the synthetic data and reports the learned CPDAG.
# Hands the result (the CPDAG and its node labels) over to plot_dag.jl for visualisation.
#
# Usage:
#   julia --project=. generate_data.jl   # once, to create the data
#   julia --project=. run_pc.jl          # re-run the discovery as often as you like

using CSV
using DataFrames
using CausalInference
using Graphs

const CSV_PATH = joinpath("data", "devops_metrics.csv")
const P_VALUE  = 0.01   # significance level for the conditional independence tests

isfile(CSV_PATH) || error("Missing $(CSV_PATH). Run: julia --project=. generate_data.jl")

df = CSV.read(CSV_PATH, DataFrame)

# pcalg + gausscitest require every column to be Float64.
for name in names(df)
    df[!, name] = convert(Vector{Float64}, df[!, name])
end

labels = names(df)

# --- Run the PC algorithm -----------------------------------------------------
# gausscitest = Gaussian (Fisher-z) conditional independence test.
est_g = pcalg(df, P_VALUE, gausscitest)

# --- Report the learned CPDAG -------------------------------------------------
# In a CPDAG an *undirected* edge is stored as BOTH v->w and w->v; a *directed*
# (oriented) edge appears only once.
directed   = Tuple{String,String}[]
undirected = Tuple{String,String}[]
for e in edges(est_g)
    s, d = src(e), dst(e)
    if has_edge(est_g, d, s)
        s < d && push!(undirected, (labels[s], labels[d]))
    else
        push!(directed, (labels[s], labels[d]))
    end
end

println("\nDirected edges (oriented cause --> effect):")
isempty(directed) && println("  (none)")
for (a, b) in directed
    println("  $a --> $b")
end

println("\nUndirected edges (associated, orientation undetermined):")
isempty(undirected) && println("  (none)")
for (a, b) in undirected
    println("  $a --- $b")
end

# --- Hand the result to the visualisation script ------------------------------
include("plot_dag.jl")
plot_cpdag(est_g, labels)
