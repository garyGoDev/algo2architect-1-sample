# Algorithms to Architect By (1): Map before You Stop Sample Code

Companion repository for blog post on [Algorithms to Architect By (1): Map before You Stop](https://www.linkedin.com/pulse/algorithms-architect-1-map-before-you-stop-gary-goh-fyd0c)

## Files

| File | Purpose |
| --- | --- |
| `generate_data.jl` | Generate synthetic metrics from a known ground-truth DAG and write `data/devops_metrics.csv`. |
| `run_pc.jl` | Read the CSV, run the PC algorithm, print the learned CPDAG, then hand the result to `plot_dag.jl`. |
| `plot_dag.jl` | Visualisation only: `plot_cpdag(est_g, labels)` saves one PNG per connected component under `output/` (`pc_dag.png` for the largest, `pc_dag_2.png`, ... for the rest). |

## Stylised mermaid DAG


```mermaid
flowchart TD
    %% Define distinct styles for variables
    classDef dM fill:#1f4068,stroke:#162447,stroke-width:2px,color:#fff;
    classDef git fill:#438a5e,stroke:#2b583c,stroke-width:2px,color:#fff;
    classDef ctx fill:#e43f5a,stroke:#1b1b2f,stroke-width:2px,color:#fff;

    %% Nodes grouped by context
    subgraph DORA_Metrics [DORA Metrics]
        DF[Deployment Frequency]
        LT[Lead Time]
        CFR[Change Failure Rate]
        TRR[Time to Restore Service]
    end

    subgraph Git_Dynamics [Git & PR Dynamics]
        S_pr[PR Size]
        F_com[Commit Frequency]
        C_pr[Comments per PR]
        T_rev[PR Review Time]
    end

    subgraph Team_Context [Team & System Context]
        Cov[Test Coverage]
        Services[Services Touched]
        Devs[Active Devs]
    end

    %% Assign classes for color coding
    class DF,LT,CFR,TRR dM;
    class S_pr,F_com,C_pr,T_rev git;
    class Cov,Services,Devs ctx;

    %% Directed Edges (Causal Pathways)
    Cov --> CFR
    S_pr --> CFR
    CFR --> TRR

    %% Undirected Edges (Correlations / Associations)
    Services --- S_pr
    Devs --- F_com
    S_pr --- C_pr
    S_pr --- T_rev
    S_pr --- LT
    C_pr --- T_rev
    T_rev --- LT
    LT --- DF
```