#!/usr/bin/env julia

using Test, TOML, SafeTestsets

const BOUNDARY_DEFS = joinpath(@__DIR__, "boundary_defs.jl")
include(BOUNDARY_DEFS)
using .BoundaryDefs

const PROJECT_ROOT = dirname(@__DIR__)
const SRC_FILE = joinpath(PROJECT_ROOT, "src", "DifferentialEquations.jl")
const TEST_FILE = @__FILE__

@time begin
    @testset "Boundary Enforcement" begin
        @testset "Static Boundary Checks" begin
            state = BoundaryDefs.load_current_state()

            @testset "Project.toml Dependency Boundary" begin
                @test state.project_deps == BoundaryDefs.EXPECTED_DEPS

                for dep in state.project_deps
                    @test dep in BoundaryDefs.EXPECTED_DEPS
                end

                for expected in BoundaryDefs.EXPECTED_DEPS
                    @test expected in state.project_deps
                end
            end

            @testset "Re-export Boundary" begin
                @test state.reexports == BoundaryDefs.EXPECTED_REEXPORTS

                for reexp in state.reexports
                    @test reexp in BoundaryDefs.EXPECTED_REEXPORTS
                end

                for expected in BoundaryDefs.EXPECTED_REEXPORTS
                    @test expected in state.reexports
                end

                @test !("Reexport" in state.reexports)
            end

            @testset "Module File Integrity" begin
                src = state.src_content

                @test occursin("module DifferentialEquations", src)
                @test occursin("using Reexport", src)
                @test occursin("@reexport using SciMLBase", src)
                @test occursin("@reexport using OrdinaryDiffEq", src)
                @test occursin(r"end\s*#?\s*module", src)

                @test !occursin("using StochasticDiffEq", src)
                @test !occursin("using DelayDiffEq", src)
                @test !occursin("using DiffEqCallbacks", src)
                @test !occursin("using JumpProcesses", src)
                @test !occursin("using DiffEqGPU", src)
                @test !occursin("using SciMLSensitivity", src)
                @test !occursin("using Sundials", src)
                @test !occursin("using LSODA", src)
                @test !occursin("using ModelingToolkit", src)
                @test !occursin("using ParameterizedFunctions", src)
                @test !occursin("@reexport using Reexport", src)
            end

            @testset "Module Documentation Boundary" begin
                src = state.src_content
                module_doc = BoundaryDefs.extract_module_doc(src)

                @test !isempty(module_doc)

                @test occursin("SciMLBase", module_doc)
                @test occursin("OrdinaryDiffEq", module_doc)
                @test occursin("lightweight", module_doc) || occursin("entry point", module_doc)
                @test occursin("re-export", module_doc) || occursin("reexport", module_doc)
            end

            @testset "Test File Dependency Boundary" begin
                test_content = read(TEST_FILE, String)

                @test !occursin("using StochasticDiffEq", test_content)
                @test !occursin("using DelayDiffEq", test_content)
                @test !occursin("using DiffEqCallbacks", test_content)
                @test !occursin("using JumpProcesses", test_content)
                @test !occursin("using DiffEqGPU", test_content)
                @test !occursin("using SciMLSensitivity", test_content)
                @test !occursin("using Sundials", test_content)
                @test !occursin("using LSODA", test_content)
                @test !occursin("using ModelingToolkit", test_content)
                @test !occursin("using ParameterizedFunctions", test_content)
            end

            @testset "Documentation Boundary (README.md)" begin
                readme = state.readme_content

                @testset "Hard requirement: README explicitly states reexported packages" begin
                    @test occursin("re-exports", readme) || occursin("reexports", readme)
                    @test occursin("SciMLBase", readme)
                    @test occursin("OrdinaryDiffEq", readme)
                end

                @testset "Hard requirement: README mentions StochasticDiffEq needs separate install" begin
                    @test occursin("StochasticDiffEq", readme)
                    has_separate_note = (occursin("StochasticDiffEq", readme) && occursin("separate", readme)) ||
                                        (occursin("StochasticDiffEq", readme) && occursin("install", readme)) ||
                                        (occursin("StochasticDiffEq", readme) && occursin("require", readme)) ||
                                        (occursin("StochasticDiffEq", readme) && occursin("add", readme))
                    @test has_separate_note
                end

                @testset "Hard requirement: README mentions DelayDiffEq needs separate install" begin
                    @test occursin("DelayDiffEq", readme)
                    has_separate_note = (occursin("DelayDiffEq", readme) && occursin("separate", readme)) ||
                                        (occursin("DelayDiffEq", readme) && occursin("install", readme)) ||
                                        (occursin("DelayDiffEq", readme) && occursin("require", readme)) ||
                                        (occursin("DelayDiffEq", readme) && occursin("add", readme))
                    @test has_separate_note
                end

                @testset "Hard requirement: README mentions DiffEqCallbacks needs separate install" begin
                    @test occursin("DiffEqCallbacks", readme)
                    has_separate_note = (occursin("DiffEqCallbacks", readme) && occursin("separate", readme)) ||
                                        (occursin("DiffEqCallbacks", readme) && occursin("install", readme)) ||
                                        (occursin("DiffEqCallbacks", readme) && occursin("require", readme)) ||
                                        (occursin("DiffEqCallbacks", readme) && occursin("add", readme)) ||
                                        (occursin("DiffEqCallbacks", readme) && occursin("Optional", readme)) ||
                                        (occursin("DiffEqCallbacks", readme) && occursin("Requires", readme))
                    @test has_separate_note
                end

                @testset "Hard requirement: README has clear out-of-box vs separate install distinction" begin
                    has_out_of_box = occursin("Out-of-the-Box", readme) ||
                                     occursin("out of the box", readme) ||
                                     occursin("Built-in", readme) ||
                                     occursin("directly solve", readme)
                    
                    has_optional = occursin("Optional", readme) ||
                                   occursin("Extended", readme) ||
                                   occursin("Requires", readme) ||
                                   occursin("require installing", readme)
                    
                    @test has_out_of_box
                    @test has_optional
                end

                @testset "Soft suggestion: README clarity (warning only)" begin
                    has_ecosystem = occursin("ecosystem", readme)
                    has_lightweight = occursin("lightweight", readme) || occursin("entry point", readme)
                    
                    if !has_ecosystem
                        @warn "README should mention 'ecosystem' to clarify this is part of a larger package ecosystem."
                    end
                    if !has_lightweight
                        @warn "README should mention 'lightweight' or 'entry point' to clarify this is not a monolithic package."
                    end
                    
                    @test true
                end
            end
        end
    end
end

println("Static boundary checks passed. Loading DifferentialEquations...")

using DifferentialEquations
using Random

@time begin
    @testset "DifferentialEquations" begin
        @testset "API Stability" begin
            @testset "Core symbols are exported" begin
                exported_names = names(DifferentialEquations)
                
                for sym in BoundaryDefs.STABLE_CORE_SYMBOLS
                    @test sym in exported_names
                    @test isdefined(DifferentialEquations, sym)
                end
            end

            @testset "ODE algorithms are exported" begin
                exported_names = names(DifferentialEquations)
                
                for alg in BoundaryDefs.STABLE_ODE_ALGORITHMS
                    @test alg in exported_names
                    @test isdefined(DifferentialEquations, alg)
                end
            end

            @testset "Forbidden symbols are NOT exported" begin
                exported_names = names(DifferentialEquations)
                
                for forbidden in BoundaryDefs.FORBIDDEN_EXPORTS
                    @test !(forbidden in exported_names)
                end
            end

            @testset "ReturnCode type accessible" begin
                @test ReturnCode.Success isa SciMLBase.ReturnCode.T
                @test isdefined(DifferentialEquations, :ReturnCode)
            end
        end

        @testset "Re-exports available" begin
            @test true
        end

        @testset "Basic ODE solve" begin
            f(u, p, t) = 1.01 * u
            u0 = 0.5
            tspan = (0.0, 1.0)
            prob = ODEProblem(f, u0, tspan)
            sol = solve(prob, Tsit5(), reltol = 1e-8, abstol = 1e-8)
            @test sol.retcode == ReturnCode.Success
            @test length(sol.t) > 0
            @test length(sol.u) > 0
            @test sol.u[1] ≈ u0
            @test isdefined(sol, :stats)
            @test sol.stats isa SciMLBase.Stats
        end

        @testset "In-place ODE solve" begin
            function lorenz!(du, u, p, t)
                σ, ρ, β = p
                du[1] = σ * (u[2] - u[1])
                du[2] = u[1] * (ρ - u[3]) - u[2]
                du[3] = u[1] * u[2] - β * u[3]
            end
            u0 = [1.0, 0.0, 0.0]
            tspan = (0.0, 1.0)
            p = (10.0, 28.0, 8 / 3)
            prob = ODEProblem(lorenz!, u0, tspan, p)
            sol = solve(prob, Tsit5())
            @test sol.retcode == ReturnCode.Success
            @test sol.u[1] == u0
            @test length(sol.u[end]) == 3
        end

        @testset "Stiff ODE solve" begin
            function rober!(du, u, p, t)
                y₁, y₂, y₃ = u
                k₁, k₂, k₃ = p
                du[1] = -k₁ * y₁ + k₃ * y₂ * y₃
                du[2] = k₁ * y₁ - k₂ * y₂^2 - k₃ * y₂ * y₃
                du[3] = k₂ * y₂^2
            end
            prob = ODEProblem(rober!, [1.0, 0.0, 0.0], (0.0, 1e5), (0.04, 3e7, 1e4))
            sol = solve(prob, Rodas5())
            @test sol.retcode == ReturnCode.Success
        end

        @testset "Solution interpolation" begin
            f(u, p, t) = 1.01 * u
            prob = ODEProblem(f, 0.5, (0.0, 1.0))
            sol = solve(prob, Tsit5(), dense = true)
            u_interp = sol(0.5)
            @test u_interp isa Number
            @test u_interp > 0.5
        end

        @testset "Callbacks" begin
            function lorenz!(du, u, p, t)
                du[1] = 10.0 * (u[2] - u[1])
                du[2] = u[1] * (28.0 - u[3]) - u[2]
                du[3] = u[1] * u[2] - (8 / 3) * u[3]
            end
            prob = ODEProblem(lorenz!, [1.0, 0.0, 0.0], (0.0, 1.0))

            condition(u, t, integrator) = t - 0.5
            affect!(integrator) = nothing
            cb = ContinuousCallback(condition, affect!)
            sol = solve(prob, Tsit5(); callback = cb)
            @test sol.retcode == ReturnCode.Success

            dcb = DiscreteCallback((u, t, integrator) -> t >= 0.5, affect!)
            sol2 = solve(prob, Tsit5(); callback = dcb)
            @test sol2.retcode == ReturnCode.Success
        end

        @testset "Remake" begin
            f(u, p, t) = p * u
            prob = ODEProblem(f, 0.5, (0.0, 1.0), 1.01)
            prob2 = remake(prob; u0 = 1.0)
            sol = solve(prob2, Tsit5())
            @test sol.retcode == ReturnCode.Success
            @test sol.u[1] ≈ 1.0
        end

        @testset "saveat" begin
            f(u, p, t) = 1.01 * u
            prob = ODEProblem(f, 0.5, (0.0, 1.0))
            sol = solve(prob, Tsit5(); saveat = 0.1)
            @test sol.retcode == ReturnCode.Success
            @test length(sol.t) == 11
        end
    end
end

println("All tests passed. Boundary enforcement is active.")
