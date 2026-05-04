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
    :ReturnCode,
    :ContinuousCallback,
    :DiscreteCallback,
    :remake,
]

const STABLE_ODE_ALGORITHMS = [
    :Tsit5,
    :Rodas5,
]

const FORBIDDEN_EXPORTS = [
    :SDEProblem,
    :DDEProblem,
    :DAEProblem,
    :RODEProblem,
    :SRI,
    :SROCK,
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
    
    return BoundaryState(deps, reexports, src_content)
end

end # module BoundaryDefs
