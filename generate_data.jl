# generate_data.jl
#
# Generates synthetic DevOps telemetry using a linear-Gaussian Structural Equation Model (SEM).
#
# Output: data/devops_metrics.csv (consumed by run_pc.jl)

using Random
using CSV
using DataFrames

Random.seed!(20260706)

const N = 2000  # number of observations (e.g. team-week buckets)

# --- Exogenous root causes (no parents) --------------------------------------
Services = randn(N)   # number of distinct microservices touched
Cov      = randn(N)   # test coverage percentage
Devs     = randn(N)   # active developer count

# --- Structural equations (each child = weighted parents + Gaussian noise) ----
# Coefficient signs are chosen to tell the article's story.
F_com = 0.80 .* Devs                   .+ 0.30 .* randn(N)  # more devs -> more commits
S_pr  = 0.90 .* Services               .+ 0.30 .* randn(N)  # more services touched -> bigger PRs
C_pr  = 0.85 .* S_pr                   .+ 0.30 .* randn(N)  # bigger PRs -> more review comments
T_rev = 0.60 .* S_pr .+ 0.50 .* C_pr   .+ 0.30 .* randn(N)  # size & comments -> longer review
CFR   = 0.70 .* S_pr .- 0.50 .* Cov    .+ 0.30 .* randn(N)  # bigger PRs up / coverage down -> failures
LT    = 0.65 .* T_rev .+ 0.45 .* S_pr  .+ 0.30 .* randn(N)  # review + size -> lead time (Services->S_pr->LT)
DF    = -0.80 .* LT                    .+ 0.30 .* randn(N)  # longer lead time -> fewer deploys
TRR   = 0.75 .* CFR                    .+ 0.30 .* randn(N)  # more failures -> longer restore

# Note: S_pr depends on Services only (NOT Devs), so the PC algorithm should
# find S_pr and Devs conditionally independent and remove that edge -- exactly
# the example called out in the article.

df = DataFrame(
    Services = Services,
    Cov      = Cov,
    Devs     = Devs,
    F_com    = F_com,
    S_pr     = S_pr,
    C_pr     = C_pr,
    T_rev    = T_rev,
    CFR      = CFR,
    LT       = LT,
    DF       = DF,
    TRR      = TRR,
)

mkpath("data")
out = joinpath("data", "devops_metrics.csv")
CSV.write(out, df)
println("Wrote $(out) with $(nrow(df)) rows and $(ncol(df)) columns.")
println("Columns: ", join(names(df), ", "))
