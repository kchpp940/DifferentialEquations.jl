using LinearAlgebra
using SciMLBase: ReturnCode, DEStats

struct StepDiagnosticsSummary{T<:AbstractFloat}
    n_accepted::Int
    n_rejected::Int
    nf::Int
    njacs::Int
    nlinear::Int
    nnonliniter::Int
    nnonlinconvfail::Int
    acceptance_rate::T
    function_count_per_step::T
    jacobian_count_per_step::T
end

struct EventDiagnosticsSummary{T<:AbstractFloat}
    n_condition_calls::Int
    n_user_events::Int
    user_event_times::Vector{T}
    events_per_accepted_step::T
end

struct InterpolationDiagnosticsSummary{T<:AbstractFloat}
    n_save_points::Int
    t_start::T
    t_end::T
    time_span::T
    dense_output_available::Bool
    min_dt_observed::T
    max_dt_observed::T
    avg_dt_observed::T
end

struct StabilityFlagsSummary
    retcode_success::Bool
    retcode_terminated::Bool
    retcode_maxiters::Bool
    retcode_dtlessthanmin::Bool
    retcode_unstable::Bool
    retcode_convergence_failure::Bool
    retcode_initial_failure::Bool
    has_nan_in_state::Bool
    has_inf_in_state::Bool
    high_rejection_rate::Bool
    nonlinear_convergence_failures::Bool
    high_condition_calls::Bool
end

struct StabilityDiagnostics{T<:AbstractFloat}
    step::StepDiagnosticsSummary{T}
    event::EventDiagnosticsSummary{T}
    interpolation::InterpolationDiagnosticsSummary{T}
    flags::StabilityFlagsSummary
    stiffness_indicator::T
    numerical_health_score::T
    retcode::ReturnCode.T
end

function StepDiagnosticsSummary{T}(destats::DEStats; total_accepted::Int=0) where T<:AbstractFloat
    n_accepted = destats.naccept > 0 ? destats.naccept : max(total_accepted, 1)
    n_rejected = destats.nreject
    
    acceptance_rate = n_accepted + n_rejected > 0 ? T(n_accepted / (n_accepted + n_rejected)) : T(1)
    function_count_per_step = n_accepted > 0 ? T(destats.nf / n_accepted) : T(0)
    jacobian_count_per_step = n_accepted > 0 ? T(destats.njacs / n_accepted) : T(0)
    
    StepDiagnosticsSummary{T}(
        n_accepted,
        n_rejected,
        destats.nf,
        destats.njacs,
        destats.nsolve,
        destats.nnonliniter,
        destats.nnonlinconvfail,
        acceptance_rate,
        function_count_per_step,
        jacobian_count_per_step
    )
end

function EventDiagnosticsSummary{T}(destats::DEStats; 
                                     user_event_times::Vector{T}=T[],
                                     total_accepted::Int=0) where T<:AbstractFloat
    n_accepted = max(total_accepted, 1)
    events_per_step = n_accepted > 0 ? T(length(user_event_times) / n_accepted) : T(0)
    
    EventDiagnosticsSummary{T}(
        destats.ncondition,
        length(user_event_times),
        user_event_times,
        events_per_step
    )
end

function InterpolationDiagnosticsSummary{T}(t::Vector, u::Vector;
                                             dense::Bool=false) where T<:AbstractFloat
    n_save_points = length(t)
    
    if n_save_points >= 2
        t_start = T(first(t))
        t_end = T(last(t))
        time_span = t_end - t_start
        
        dts = diff(t)
        min_dt_observed = T(minimum(dts))
        max_dt_observed = T(maximum(dts))
        avg_dt_observed = T(mean(dts))
    else
        t_start = n_save_points == 1 ? T(first(t)) : T(0)
        t_end = t_start
        time_span = T(0)
        min_dt_observed = T(0)
        max_dt_observed = T(0)
        avg_dt_observed = T(0)
    end
    
    InterpolationDiagnosticsSummary{T}(
        n_save_points,
        t_start,
        t_end,
        time_span,
        dense,
        min_dt_observed,
        max_dt_observed,
        avg_dt_observed
    )
end

function StabilityFlagsSummary(retcode::ReturnCode.T, u::Vector, step::StepDiagnosticsSummary)
    has_nan = false
    has_inf = false
    
    for ui in u
        if ui isa AbstractArray
            has_nan = has_nan || any(isnan, ui)
            has_inf = has_inf || any(isinf, ui)
        else
            has_nan = has_nan || isnan(ui)
            has_inf = has_inf || isinf(ui)
        end
    end
    
    StabilityFlagsSummary(
        retcode == ReturnCode.Success,
        retcode == ReturnCode.Terminated,
        retcode == ReturnCode.MaxIters,
        retcode == ReturnCode.DtLessThanMin,
        retcode == ReturnCode.Unstable,
        retcode == ReturnCode.ConvergenceFailure,
        retcode == ReturnCode.InitialFailure,
        has_nan,
        has_inf,
        step.acceptance_rate < 0.5,
        step.nnonlinconvfail > 0,
        false
    )
end

function compute_stiffness_indicator(step::StepDiagnosticsSummary, 
                                      interp::InterpolationDiagnosticsSummary)::Float64
    score = 0.0
    
    n_accepted = max(step.n_accepted, 1)
    nonlin_per_step = step.nnonliniter / n_accepted
    
    if nonlin_per_step > 0
        score += min(nonlin_per_step / 10.0, 0.4)
    end
    
    if step.jacobian_count_per_step > 0
        score += min(step.jacobian_count_per_step * 0.5, 0.3)
    end
    
    if step.acceptance_rate < 0.8
        score += min((1.0 - step.acceptance_rate) * 2.0, 0.3)
    end
    
    dt_variability = 0.0
    if interp.max_dt_observed > 0 && interp.min_dt_observed > 0
        dt_variability = interp.max_dt_observed / interp.min_dt_observed
        score += min(dt_variability / 100.0, 0.2)
    end
    
    return min(score, 1.0)
end

function compute_health_score(flags::StabilityFlagsSummary, 
                               step::StepDiagnosticsSummary)::Float64
    score = 1.0
    
    if flags.has_nan_in_state || flags.has_inf_in_state
        score *= 0.0
    end
    
    if flags.retcode_unstable || flags.retcode_convergence_failure || flags.retcode_initial_failure
        score *= 0.1
    end
    
    if flags.retcode_dtlessthanmin
        score *= 0.3
    end
    
    if flags.retcode_maxiters
        score *= 0.5
    end
    
    score *= step.acceptance_rate
    
    if flags.nonlinear_convergence_failures
        score *= 0.7
    end
    
    return max(score, 0.0)
end

function stability_diagnostics(sol; 
                               user_event_times::Union{Nothing, Vector}=nothing,
                               T::Type{<:AbstractFloat}=Float64)
    if !hasproperty(sol, :t) || !hasproperty(sol, :u)
        error("Solution must have :t and :u fields")
    end
    
    retcode = sol.retcode
    
    if hasproperty(sol, :destats) && sol.destats !== nothing
        destats = sol.destats
    else
        destats = DEStats(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, T(0))
    end
    
    dense = hasproperty(sol, :dense) ? sol.dense : false
    
    total_accepted = destats.naccept > 0 ? destats.naccept : length(sol.t) - 1
    
    step = StepDiagnosticsSummary{T}(destats; total_accepted=total_accepted)
    
    event_times = user_event_times === nothing ? T[] : convert(Vector{T}, user_event_times)
    event = EventDiagnosticsSummary{T}(destats; 
                                        user_event_times=event_times,
                                        total_accepted=total_accepted)
    
    interp = InterpolationDiagnosticsSummary{T}(sol.t, sol.u; dense=dense)
    
    flags = StabilityFlagsSummary(retcode, sol.u, step)
    
    stiffness_indicator = compute_stiffness_indicator(step, interp)
    health_score = compute_health_score(flags, step)
    
    return StabilityDiagnostics{T}(
        step,
        event,
        interp,
        flags,
        stiffness_indicator,
        health_score,
        retcode
    )
end

function is_stiff_indicated(diag::StabilityDiagnostics; threshold::Float64=0.5)
    return diag.stiffness_indicator > threshold
end

function has_numerical_issues(diag::StabilityDiagnostics)
    return diag.flags.has_nan_in_state ||
           diag.flags.has_inf_in_state ||
           diag.flags.retcode_unstable ||
           diag.flags.retcode_convergence_failure ||
           diag.flags.retcode_dtlessthanmin
end

function get_step_statistics(diag::StabilityDiagnostics)
    return (
        total_steps = diag.step.n_accepted + diag.step.n_rejected,
        accepted = diag.step.n_accepted,
        rejected = diag.step.n_rejected,
        acceptance_rate = diag.step.acceptance_rate,
        nf = diag.step.nf,
        njacs = diag.step.njacs,
        nlinear = diag.step.nlinear
    )
end

mutable struct UserEventMonitor{T<:AbstractFloat}
    event_times::Vector{T}
    event_count::Int
end

UserEventMonitor{T}() where T<:AbstractFloat = UserEventMonitor{T}(T[], 0)
UserEventMonitor() = UserEventMonitor{Float64}()

function (monitor::UserEventMonitor{T})(integrator) where T<:AbstractFloat
    monitor.event_count += 1
    push!(monitor.event_times, T(integrator.t))
    return nothing
end

function with_event_monitor(affect!, monitor::UserEventMonitor{T}) where T<:AbstractFloat
    function monitored_affect!(integrator)
        monitor(integrator)
        affect!(integrator)
        return nothing
    end
    return monitored_affect!
end

function get_events(monitor::UserEventMonitor)
    return monitor.event_times
end

function Base.show(io::IO, diag::StabilityDiagnostics{T}) where T
    println(io, "StabilityDiagnostics{$T}:")
    println(io, "  retcode: ", diag.retcode)
    println(io, "  numerical_health_score: ", round(diag.numerical_health_score, digits=3))
    println(io, "  stiffness_indicator: ", round(diag.stiffness_indicator, digits=3))
    println(io, "")
    println(io, "  Step Statistics:")
    println(io, "    total steps: ", diag.step.n_accepted + diag.step.n_rejected)
    println(io, "    accepted: ", diag.step.n_accepted)
    println(io, "    rejected: ", diag.step.n_rejected)
    println(io, "    acceptance_rate: ", round(diag.step.acceptance_rate * 100, digits=1), "%")
    println(io, "    function evals per step: ", round(diag.step.function_count_per_step, digits=2))
    println(io, "")
    println(io, "  Time Statistics:")
    println(io, "    t_span: [", diag.interpolation.t_start, ", ", diag.interpolation.t_end, "]")
    println(io, "    n_save_points: ", diag.interpolation.n_save_points)
    println(io, "    min_dt: ", diag.interpolation.min_dt_observed)
    println(io, "    max_dt: ", diag.interpolation.max_dt_observed)
    println(io, "")
    print(io, "  Active Issues: ")
    issues = String[]
    diag.flags.has_nan_in_state && push!(issues, "NaN")
    diag.flags.has_inf_in_state && push!(issues, "Inf")
    diag.flags.retcode_unstable && push!(issues, "Unstable")
    diag.flags.retcode_convergence_failure && push!(issues, "ConvergenceFailure")
    diag.flags.retcode_dtlessthanmin && push!(issues, "DtLessThanMin")
    diag.flags.high_rejection_rate && push!(issues, "HighRejection")
    diag.flags.nonlinear_convergence_failures && push!(issues, "NonlinearFail")
    println(io, isempty(issues) ? "None" : join(issues, ", "))
end

function Base.show(io::IO, ::MIME"text/plain", diag::StabilityDiagnostics)
    show(io, diag)
end
