# DifferentialEquations.jl

[![Join the chat at https://julialang.zulipchat.com #sciml-bridged](https://img.shields.io/static/v1?label=Zulip&message=chat&color=9558b2&labelColor=389826)](https://julialang.zulipchat.com/#narrow/stream/279055-sciml-bridged)
[![Global Docs](https://img.shields.io/badge/docs-SciML-blue.svg)](https://docs.sciml.ai/DiffEqDocs/stable/)

[![codecov](https://codecov.io/gh/SciML/DifferentialEquations.jl/branch/master/graph/badge.svg)](https://codecov.io/gh/SciML/DifferentialEquations.jl)
[![Build Status](https://github.com/SciML/DifferentialEquations.jl/workflows/CI/badge.svg)](https://github.com/SciML/DifferentialEquations.jl/actions?query=workflow%3ACI)

[![ColPrac: Contributor's Guide on Collaborative Practices for Community Packages](https://img.shields.io/badge/ColPrac-Contributor's%20Guide-blueviolet)](https://github.com/SciML/ColPrac)
[![SciML Code Style](https://img.shields.io/static/v1?label=code%20style&message=SciML&color=9558b2&labelColor=389826)](https://github.com/SciML/SciMLStyle)

[![DOI](https://zenodo.org/badge/58516043.svg)](https://zenodo.org/badge/latestdoi/58516043)

DifferentialEquations.jl is a lightweight entry point for numerically solving
ordinary differential equations (ODEs) in Julia. This package re-exports:

- [**SciMLBase.jl**](https://github.com/SciML/SciMLBase.jl): The core interface
  definitions, problem types (`ODEProblem`, etc.), solution types, and common
  utility functions for the SciML ecosystem.
- [**OrdinaryDiffEq.jl**](https://github.com/SciML/OrdinaryDiffEq.jl): A comprehensive
  library of ODE solvers, including Runge-Kutta methods, linear multistep methods,
  Rosenbrock methods, and other specialized integrators for non-stiff, stiff,
  and partitioned ODEs.

## Equations Solved Out-of-the-Box

With `using DifferentialEquations`, you can directly solve:

- **Ordinary differential equations (ODEs)** - including:
  - Non-stiff ODEs (Tsit5, Vern, DP5, etc.)
  - Stiff ODEs and DAEs (Rodas, Rosenbrock, SDIRK methods)
  - Split and Partitioned ODEs (Symplectic integrators, IMEX Methods)
  - Dynamical ODEs (second-order ODEs, Hamiltonian systems)

## SciML Ecosystem: Extended Capabilities

The SciML ecosystem provides solvers for many other equation types. These require
installing and loading the corresponding sub-package:

| Equation Type               | Required Package          |
|-----------------------------|---------------------------|
| Stochastic ODEs (SDEs)     | `StochasticDiffEq.jl`    |
| Delay Differential Equations (DDEs) | `DelayDiffEq.jl`    |
| Differential Algebraic Equations (DAEs) | `OrdinaryDiffEq.jl` (partial) / `Sundials.jl` |
| Stochastic Delay DEs (SDDEs) | `StochasticDelayDiffEq.jl` |
| Jump Equations / Gillespie | `JumpProcesses.jl`       |
| Partial Differential Equations | `MethodOfLines.jl`, `FEniCS.jl`, etc. |

To use these extended capabilities, install and load the specific package:
```julia
using Pkg
Pkg.add("StochasticDiffEq")  # for SDEs
using StochasticDiffEq
```
  
The OrdinaryDiffEq.jl solvers included in this package are well-optimized and
benchmark as some of the fastest implementations of classic ODE algorithms. They
include algorithms from recent research which routinely outperform "standard"
C/Fortran methods, as well as algorithms optimized for high-precision and HPC
applications. Through the SciML common interface, you can easily swap to other
solver packages by changing only the algorithm choice.

## Built-in Features (Out-of-the-Box)

The following features are available directly with `using DifferentialEquations`:

- **Comprehensive ODE solver suite**: Runge-Kutta methods (Tsit5, Vern, DP5, etc.),
  linear multistep methods, Rosenbrock methods (Rodas, Rosenbrock), SDIRK methods
  for stiff problems, symplectic integrators, and IMEX methods
- **Flexible linear solver interface** through [LinearSolve.jl](https://docs.sciml.ai/LinearSolve/stable/)
- **Callback infrastructure**: `ContinuousCallback`, `DiscreteCallback`, `CallbackSet`
  from SciMLBase for building custom event handling logic
- **Dense output and interpolation**: Automatic high-order interpolants for
  continuous solution output
- **Arbitrary precision**: Full support for `BigFloat`, `ArbFloat`, and other
  arbitrary-precision number types
- **Arbitrary array types**: Compatible with `StaticArray`, `SparseArray`,
  `Matrix`, GPU arrays, and distributed arrays
- **Unit support**: Compatible with `Unitful` for dimensionally-correct computations
- **Progress monitoring**: Built-in progress meter integration
- **Solution remaking**: `remake()` for efficiently modifying problem parameters

## Optional Ecosystem Integrations (Requires Additional Packages)

The following features require installing and loading additional SciML ecosystem
packages:

| Feature | Required Package |
|---------|------------------|
| Pre-built callback library (`TerminateSteadyState`, `SavingCallback`, `ManifoldProjection`, `PeriodicCallback`, etc.) | `DiffEqCallbacks.jl` |
| GPU acceleration (CUDA, AMDGPU, Metal) | `DiffEqGPU.jl` + respective GPU backend |
| Automated sparsity detection | `Symbolics.jl` |
| Automatic Jacobian coloring | `SparseDiffTools.jl` |
| Automatic plotting | `DiffEqCallbacks.jl` + `Plots.jl` |
| Forward/Adjoint Sensitivity Analysis (AD) | `SciMLSensitivity.jl` |
| Parameter Estimation & Bayesian Analysis | `SciMLSensitivity.jl`, `Turing.jl` |
| Neural Differential Equations | `DiffEqFlux.jl`, `Lux.jl` |
| Global Sensitivity Analysis | `GlobalSensitivity.jl` |
| Uncertainty Quantification | SciML ecosystem packages |
| Ensemble Simulations (distributed/multithreaded/GPU) | `DiffEqGPU.jl` (for GPU) |

This design gives you a powerful mixture of speed and productivity: start quickly
with DifferentialEquations.jl for ODE problems, then add specialized packages as
needed for more advanced workflows.

For information on using the package,
[see the stable documentation](https://docs.sciml.ai/DiffEqDocs/stable/). Use the
[in-development documentation](https://docs.sciml.ai/DiffEqDocs/dev/) for the version of
the documentation which contains the unreleased features.

All of the algorithms are thoroughly tested to ensure accuracy via convergence
tests. The algorithms are continuously tested to show correctness.
IJulia tutorial notebooks
[can be found at DiffEqTutorials.jl](https://github.com/SciML/SciMLTutorials.jl).
Benchmarks
[can be found at DiffEqBenchmarks.jl](https://github.com/SciML/SciMLBenchmarks.jl).
If you find any equation where there seems to be an error, please open an issue.

If you have any questions, or just want to chat about solvers/using the package,
please feel free to chat in the [Zulip channel](https://julialang.zulipchat.com/#narrow/stream/279055-sciml-bridged).
For bug reports, feature requests, etc., please submit an issue. If you're
interested in contributing, please see the
[Developer Documentation](https://devdocs.sciml.ai/latest/).

## Supporting and Citing

The software in this ecosystem was developed as part of academic research. If you
would like to help support it, please star the repository, as such metrics may
help us secure funding in the future. If you use SciML software as part
of your research, teaching, or other activities, we would be grateful if you
could cite our work.
[Please see our citation page for guidelines](https://sciml.ai/citing.html).

--------------------------------

## Video Tutorial

[![Video Tutorial](https://user-images.githubusercontent.com/1814174/36342812-bdfd0606-13b8-11e8-9eff-ff219de909e5.PNG)](https://youtu.be/KPEqYtEd-zY)

## Video Introduction

[![Video Introduction to DifferentialEquations.jl](https://user-images.githubusercontent.com/1814174/27973992-e236a9a4-6310-11e7-84af-2b66097cecf9.PNG)](https://youtu.be/75SCMIRlNXM)

## Comparison with MATLAB, R, Julia, Python, C, Mathematica, Maple, and Fortran

<a href="http://www.stochasticlifestyle.com/wp-content/uploads/2019/08/de_solver_software_comparsion.pdf"><img src="http://www.stochasticlifestyle.com/wp-content/uploads/2019/08/de_solver_software_comparsion-1.png" alt="Comparison Of Differential Equation Solver Software" align="middle"/></a>

[See the corresponding blog post](http://www.stochasticlifestyle.com/comparison-differential-equation-solver-suites-matlab-r-julia-python-c-fortran/)

## Example Images

<img src="https://raw.githubusercontent.com/SciML/DifferentialEquations.jl/master/assets/DifferentialEquations_Example.png" align="middle"  />
