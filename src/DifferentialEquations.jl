"""
    DifferentialEquations

A lightweight entry point for numerically solving ordinary differential equations (ODEs)
in Julia. This package re-exports:

- **SciMLBase.jl**: Core interface definitions, problem types (`ODEProblem`, etc.),
  solution types, and common utility functions for the SciML ecosystem.
- **OrdinaryDiffEq.jl**: A comprehensive library of ODE solvers, including Runge-Kutta
  methods, linear multistep methods, Rosenbrock methods, and other specialized
  integrators for non-stiff, stiff, and partitioned ODEs.

# Out-of-the-Box Capabilities

With `using DifferentialEquations`, you can directly solve:
- Non-stiff ODEs (Tsit5, Vern, DP5, etc.)
- Stiff ODEs and DAEs (Rodas, Rosenbrock, SDIRK methods)
- Split/Partitioned ODEs (Symplectic integrators, IMEX Methods)
- Dynamical ODEs (second-order ODEs, Hamiltonian systems)

# Extended SciML Ecosystem

For other equation types, install and load the corresponding package:

| Equation Type               | Required Package          |
|-----------------------------|---------------------------|
| Stochastic ODEs (SDEs)     | `StochasticDiffEq.jl`    |
| Delay Differential Equations (DDEs) | `DelayDiffEq.jl`    |
| Jump Equations / Gillespie  | `JumpProcesses.jl`       |
| Partial Differential Equations | `MethodOfLines.jl`, etc. |

# Examples

```julia
using DifferentialEquations

# Basic ODE
f(u, p, t) = 1.01 * u
u0 = 0.5
tspan = (0.0, 1.0)
prob = ODEProblem(f, u0, tspan)
sol = solve(prob, Tsit5())

# Stiff ODE
function rober!(du, u, p, t)
    y₁, y₂, y₃ = u
    k₁, k₂, k₃ = p
    du[1] = -k₁ * y₁ + k₃ * y₂ * y₃
    du[2] = k₁ * y₁ - k₂ * y₂^2 - k₃ * y₂ * y₃
    du[3] = k₂ * y₂^2
end
prob = ODEProblem(rober!, [1.0, 0.0, 0.0], (0.0, 1e5), (0.04, 3e7, 1e4))
sol = solve(prob, Rodas5())
```
"""
module DifferentialEquations

using Reexport

@reexport using SciMLBase
@reexport using OrdinaryDiffEq

end # module
