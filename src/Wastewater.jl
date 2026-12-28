@doc raw"""
The parts of a wastewater model that belong to the sewer: the load of one
person, how it differs between people, and outliers.

# Examples

```julia
using Wastewater, Distributions
load_per_case = calibrated_load([2.0e12, 4.0e12], [10, 20])
people = total_load.([10, 20], 1.0)
extra = outlier_load()
```
"""
module Wastewater

# Module-scope `using` and `import` statements live here, not in the
# included files.
using Distributions: Gamma, GeneralizedExtremeValue, Normal, logpdf
using DocStringExtensions: @template, DOCSTRING, EXPORTS, IMPORTS,
    TYPEDEF, TYPEDFIELDS, TYPEDSIGNATURES
using EpiAwareADTools: forward_differentiated, primal
using PrecompileTools: @compile_workload, @setup_workload

# Register the standard EpiAware docstring conventions before any
# docstrings are defined (see src/docstrings.jl).
include("docstrings.jl")

export calibrated_load, outlier_load, total_load

include("check_args.jl")
include("calibrated_load.jl")
include("total_load.jl")
include("outlier_load.jl")
include("precompile.jl")

end # module Wastewater
