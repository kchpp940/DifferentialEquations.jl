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
    readme_content::String
end

function extract_module_doc(src_content::AbstractString)
    doc_matches = eachmatch(r"""
        ("""\s*|\#\#\#\s*)?
        (module\s+DifferentialEquations)
    """, src_content)
    
    for m in doc_matches
        doc_start = findprev(r"\"\"\"", src_content, m.offset)
        if doc_start !== nothing
            doc_end = findnext(r"\"\"\"", src_content, doc_start + 3)
            if doc_end !== nothing
                return src_content[doc_start+3:doc_end-1]
            end
        end
    end
    return ""
end

function load_current_state()
    project = TOML.parsefile(joinpath(PROJECT_ROOT, "Project.toml"))
    deps = Set{String}(keys(get(project, "deps", Dict())))
    
    src_file = joinpath(PROJECT_ROOT, "src", "DifferentialEquations.jl")
    src_content = read(src_file, String)
    
    readme_file = joinpath(PROJECT_ROOT, "README.md")
    readme_content = isfile(readme_file) ? read(readme_file, String) : ""
    
    reexports = Set{String}()
    for m in eachmatch(r"@reexport\s+using\s+(\w+)", src_content)
        push!(reexports, m.captures[1])
    end
    
    return BoundaryState(deps, reexports, src_content, readme_content)
end

end # module BoundaryDefs
