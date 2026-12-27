@doc raw"""
The sewer load of an epidemic and the measurements made of it, built from
Distributions.jl objects and EpiAware packages.

# Examples

```julia
using Wastewater, Distributions
shed = shedding(0:3, [1, 4, 3, 2]; load_per_case = 1.0e11)
copies = shed([10, 20, 40])
seen = measured.(copies ./ 1.5e8; cv = 0.3, limit = 5.0e3)
```
"""
module Wastewater

# Module-scope `using` and `import` statements live here, not in the
# included files.
using ComposableRecurrences: Convolution
using Distributions: Gamma, censored, logpdf
using DocStringExtensions: @template, DOCSTRING, EXPORTS, IMPORTS,
    TYPEDEF, TYPEDFIELDS, TYPEDSIGNATURES
using PrecompileTools: @compile_workload, @setup_workload
using ReparameterisedDistributions: reparameterise

# Register the standard EpiAware docstring conventions before any
# docstrings are defined (see src/docstrings.jl).
include("docstrings.jl")

export shedding, measured

include("shedding.jl")
include("measured.jl")
include("precompile.jl")

end # module Wastewater
