@doc raw"""
Measurements of virus in sewage, built from Distributions.jl objects and
EpiAware packages.

# Examples

```julia
using Wastewater
```
"""
module Wastewater

# Module-scope `using` and `import` statements live here, not in the
# included files.
using DocStringExtensions: @template, DOCSTRING, EXPORTS, IMPORTS,
    TYPEDEF, TYPEDFIELDS, TYPEDSIGNATURES

# Register the standard EpiAware docstring conventions before any
# docstrings are defined (see src/docstrings.jl).
include("docstrings.jl")

end # module Wastewater
