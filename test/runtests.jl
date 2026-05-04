#!/usr/bin/env julia

using DifferentialEquations, Test

@time begin
    @testset "DifferentialEquations" begin
        @testset "Basic ODE solve (existing behavior)" begin
            f(u, p, t) = 1.01 * u
            u0 = 0.5
            tspan = (0.0, 1.0)
            prob = ODEProblem(f, u0, tspan)
            sol = solve(prob, Tsit5(), reltol = 1e-8, abstol = 1e-8)
            @test sol.retcode == ReturnCode.Success
            @test length(sol.t) > 0
            @test length(sol.u) > 0
        end

        @testset "Stiff ODE (Robertson)" begin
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

        @testset "Numerical Stability Diagnostics" begin
            @testset "Default solve behavior unchanged" begin
                f(u, p, t) = 1.01 * u
                u0 = 0.5
                tspan = (0.0, 1.0)
                prob = ODEProblem(f, u0, tspan)
                
                sol = solve(prob, Tsit5(), reltol = 1e-8, abstol = 1e-8)
                
                @test sol.retcode == ReturnCode.Success
                @test !hasproperty(sol, :stability_diagnostics)
                @test hasproperty(sol, :t)
                @test hasproperty(sol, :u)
                @test hasproperty(sol, :retcode)
                @test hasproperty(sol, :dense)
            end

            @testset "Diagnostics types exported and accessible" begin
                @test isdefined(DifferentialEquations, :StabilityDiagnostics)
                @test isdefined(DifferentialEquations, :stability_diagnostics)
                @test isdefined(DifferentialEquations, :UserEventMonitor)
                @test isdefined(DifferentialEquations, :is_stiff_indicated)
                @test isdefined(DifferentialEquations, :has_numerical_issues)
            end

            @testset "ODE normal solution diagnostics from real fields" begin
                f(u, p, t) = 1.01 * u
                u0 = 0.5
                tspan = (0.0, 1.0)
                prob = ODEProblem(f, u0, tspan)
                
                sol = solve(prob, Tsit5(), reltol = 1e-8, abstol = 1e-8)
                
                @test hasproperty(sol, :t)
                @test hasproperty(sol, :u)
                @test hasproperty(sol, :retcode)
                @test hasproperty(sol, :dense)
                
                if hasproperty(sol, :destats)
                    ds = sol.destats
                    @test hasproperty(ds, :naccept)
                    @test hasproperty(ds, :nreject)
                    @test hasproperty(ds, :nf)
                    @test hasproperty(ds, :njacs)
                    @test hasproperty(ds, :nnonliniter)
                    @test hasproperty(ds, :nnonlinconvfail)
                    @test hasproperty(ds, :ncondition)
                end
                
                diag = stability_diagnostics(sol)
                
                @test diag isa StabilityDiagnostics
                @test diag.retcode == ReturnCode.Success
                @test diag.flags.retcode_success == true
                
                @test diag.interpolation.n_save_points == length(sol.t)
                @test diag.interpolation.t_start == first(sol.t)
                @test diag.interpolation.t_end == last(sol.t)
                @test diag.interpolation.dense_output_available == sol.dense
                
                @test diag.flags.has_nan_in_state == false
                @test diag.flags.has_inf_in_state == false
                
                @test diag.numerical_health_score > 0.5
                
                stats = get_step_statistics(diag)
                @test stats.total_steps >= 0
                @test stats.accepted >= 0
                @test stats.rejected >= 0
            end

            @testset "Stiff ODE (Robertson) diagnostics from real destats" begin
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
                
                diag = stability_diagnostics(sol)
                
                @test diag isa StabilityDiagnostics
                @test diag.retcode == ReturnCode.Success
                @test diag.interpolation.n_save_points == length(sol.t)
                @test diag.flags.has_nan_in_state == false
                
                if diag.step.njacs > 0
                    @test diag.step.jacobian_count_per_step > 0
                end
                
                if diag.step.nnonliniter > 0
                    @test diag.stiffness_indicator >= 0
                end
            end

            @testset "User event times explicitly passed to diagnostics" begin
                f(u, p, t) = 1.01 * u
                u0 = 0.5
                tspan = (0.0, 1.0)
                prob = ODEProblem(f, u0, tspan)
                
                sol = solve(prob, Tsit5())
                
                user_events = [0.25, 0.5, 0.75]
                diag = stability_diagnostics(sol; user_event_times = user_events)
                
                @test diag.event.n_user_events == 3
                @test diag.event.user_event_times == user_events
                @test diag.event.events_per_accepted_step > 0
                
                diag2 = stability_diagnostics(sol)
                @test diag2.event.n_user_events == 0
                @test isempty(diag2.event.user_event_times)
            end

            @testset "is_stiff_indicated and has_numerical_issues helpers" begin
                f(u, p, t) = 1.01 * u
                prob = ODEProblem(f, 0.5, (0.0, 1.0))
                sol = solve(prob, Tsit5())
                
                diag = stability_diagnostics(sol)
                
                @test has_numerical_issues(diag) == false
                
                threshold = 0.5
                is_stiff = is_stiff_indicated(diag; threshold = threshold)
                @test is_stiff == (diag.stiffness_indicator > threshold)
            end

            @testset "Diagnostics show method works" begin
                f(u, p, t) = 1.01 * u
                prob = ODEProblem(f, 0.5, (0.0, 1.0))
                sol = solve(prob, Tsit5())
                diag = stability_diagnostics(sol)
                
                io = IOBuffer()
                show(io, diag)
                output = String(take!(io))
                
                @test occursin("StabilityDiagnostics", output)
                @test occursin("retcode", output)
                @test occursin("numerical_health_score", output)
                @test occursin("stiffness_indicator", output)
            end

            @testset "UserEventMonitor type works" begin
                monitor = UserEventMonitor{Float64}()
                @test monitor.event_count == 0
                @test isempty(monitor.event_times)
                
                monitor2 = UserEventMonitor()
                @test monitor2.event_count == 0
                @test isempty(monitor2.event_times)
                
                events = get_events(monitor)
                @test events == Float64[]
            end

            @testset "Scalar vs Vector state detection in diagnostics" begin
                f_scalar(u, p, t) = 1.01 * u
                prob_scalar = ODEProblem(f_scalar, 0.5, (0.0, 1.0))
                sol_scalar = solve(prob_scalar, Tsit5())
                diag_scalar = stability_diagnostics(sol_scalar)
                @test diag_scalar.flags.has_nan_in_state == false
                @test diag_scalar.flags.has_inf_in_state == false
                
                function lorenz!(du, u, p, t)
                    du[1] = 10.0 * (u[2] - u[1])
                    du[2] = u[1] * (28.0 - u[3]) - u[2]
                    du[3] = u[1] * u[2] - (8 / 3) * u[3]
                end
                prob_vector = ODEProblem(lorenz!, [1.0, 0.0, 0.0], (0.0, 1.0))
                sol_vector = solve(prob_vector, Tsit5())
                diag_vector = stability_diagnostics(sol_vector)
                @test diag_vector.flags.has_nan_in_state == false
                @test diag_vector.flags.has_inf_in_state == false
            end
        end
    end
end
