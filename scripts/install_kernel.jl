using Pkg

project = dirname(@__DIR__)
Pkg.activate(project)
Pkg.instantiate()
Pkg.activate("nmf-ijulia-v$(VERSION.major).$(VERSION.minor)"; shared=true)
if !haskey(Pkg.project().dependencies, "IJulia")
    Pkg.add("IJulia")
else
    Pkg.instantiate()
end
using IJulia
IJulia.installkernel("Julia NMF", "--project=$project"; specname="julia-nmf",
    env=Dict("JULIA_LOAD_PATH" => "@:$(dirname(Base.active_project())):@stdlib"))
