module BoundaryDefs

using TOML

const PROJECT_ROOT = dirname(@__DIR__)

const EXPECTED_DEPS = Set{String}([
    "OrdinaryDiffEq",
    "Reexport",
    "SciMLBase",
])

const EXPECTED_REEXPORTS = Set{String}([
    "SciMLBase",
    "OrdinaryDiffEq",
])

const STABLE_CORE_SYMBOLS = [
    :solve,
    :ODEProblem,
    :DAEProblem,
    :ReturnCode,
    :ContinuousCallback,
    :DiscreteCallback,
    :remake,
]

const STABLE_ODE_ALGORITHMS = [
    :Tsit5,
    :Rodas5,
]

const ECOSYSTEM_PACKAGE_MAP = Dict{String, Vector{Symbol}}(
    "StochasticDiffEq" => [
        :SDEProblem,
        :RODEProblem,
        :EM,
        :SRI,
        :SRIW1,
        :SRA,
        :SRA1,
        :DRI1,
        :SOSRI,
        :SOSRA,
    ],
    "DelayDiffEq" => [
        :DDEProblem,
        :MethodOfSteps,
    ],
    "StochasticDelayDiffEq" => [
        :SDDEProblem,
    ],
    "JumpProcesses" => [
        :JumpProblem,
        :ConstantRateJump,
        :VariableRateJump,
        :MassActionJump,
    ],
    "SciMLSensitivity" => [
        :sensealg,
        :InterpolatingAdjoint,
        :BacksolveAdjoint,
        :QuadratureAdjoint,
        :GaussAdjoint,
        :TrackerAdjoint,
        :ZygoteAdjoint,
        :ReverseDiffAdjoint,
        :ForwardDiffSensitivity,
    ],
    "DiffEqGPU" => [
        :EnsembleGPUArray,
        :EnsembleCPUArray,
    ],
)

const EXTENDED_CAPABILITIES_PROBLEMS = [
    :SDEProblem,
    :DDEProblem,
    :SDDEProblem,
    :RODEProblem,
]

const ALLOWED_MODULE_USES = Set{String}([
    "Reexport",
    "SciMLBase",
    "OrdinaryDiffEq",
])

const ALLOWED_TEST_USES = Set{String}([
    "DifferentialEquations",
    "Test",
    "SafeTestsets",
    "Random",
    "TOML",
])

struct BoundaryState
    project_deps::Set{String}
    reexports::Set{String}
    src_content::String
    actual_exports::Set{Symbol}
    scimlbase_exports::Set{Symbol}
    ordinarydiffeq_exports::Set{Symbol}
end

function load_current_state()
    project = TOML.parsefile(joinpath(PROJECT_ROOT, "Project.toml"))
    deps = Set{String}(keys(get(project, "deps", Dict())))
    
    src_file = joinpath(PROJECT_ROOT, "src", "DifferentialEquations.jl")
    src_content = read(src_file, String)
    
    reexports = Set{String}()
    for m in eachmatch(r"@reexport\s+using\s+(\w+)", src_content)
        push!(reexports, m.captures[1])
    end
    
    actual_exports = Set{Symbol}(names(DifferentialEquations))
    scimlbase_exports = Set{Symbol}(names(SciMLBase))
    ordinarydiffeq_exports = Set{Symbol}(names(OrdinaryDiffEq))
    
    return BoundaryState(deps, reexports, src_content, actual_exports, scimlbase_exports, ordinarydiffeq_exports)
end

function is_declared_dep(pkg::String, state::BoundaryState)
    return pkg in state.project_deps
end

function is_reexported(pkg::String, state::BoundaryState)
    return pkg in state.reexports
end

function is_from_allowed_package(sym::Symbol, state::BoundaryState)
    return sym in state.scimlbase_exports || sym in state.ordinarydiffeq_exports
end

function get_ecosystem_package_for_symbol(sym::Symbol)
    for (pkg, symbols) in ECOSYSTEM_PACKAGE_MAP
        if sym in symbols
            return pkg
        end
    end
    return nothing
end

function validate_boundary(sym::Symbol, state::BoundaryState)
    if sym in state.actual_exports
        return (true, "Symbol is exported by the package")
    end
    
    if is_from_allowed_package(sym, state)
        return (true, "Symbol is from SciMLBase or OrdinaryDiffEq (declared dependencies)")
    end
    
    eco_pkg = get_ecosystem_package_for_symbol(sym)
    if eco_pkg !== nothing
        if !is_declared_dep(eco_pkg, state)
            return (false, "Symbol $sym belongs to $eco_pkg which is not a declared dependency. Add it to Project.toml or use the package directly.")
        end
    end
    
    return (true, "No boundary violation detected")
end

end # module BoundaryDefs
