@doc raw"""
Build the distribution of the extra load on one day that infections do not
explain, such as a single high sample.

This returns

```julia
GeneralizedExtremeValue(0, scale, shape)
```

in units of the average person's total load.
With the defaults it is almost always nothing and now and then very large: its
99% quantile is about half a person, and its mean is infinite.
So a fit puts a lone spike down to this and not to a burst of infections, and
ordinary days are left alone.

Each day has its own, added to the concentration:

```julia
concentration .+ load_per_case .* extra ./ median(flow)
```

- For one person it has no meaning, as it belongs to a day.
- For daily counts and for a compartmental model it is used in the same way.

The distribution, its defaults and the scaling by the average person are those
of EpiSewer by Adrian Lison and colleagues (Lison et al., 2026,
[doi:10.1038/s41467-026-75380-3](https://doi.org/10.1038/s41467-026-75380-3)).
It reaches slightly below 0, to `-scale / shape`; EpiSewer keeps the extra load
above 0, which `truncated(outlier_load(); lower = 0)` does here.

# Keyword Arguments

- `scale`: the size of an ordinary day's extra load in people, above 0.
- `shape`: how heavy the upper tail is, above 0; larger values make outliers
  larger.
- `check_args`: whether to throw for values out of range.
  In a fit use `false`, so that such a value scores `NaN` and the sampler
  rejects it.

# Throws

- `ArgumentError` when `scale` or `shape` is not above 0 and finite.

# Examples

```jldoctest
julia> using Distributions

julia> round.(quantile.(outlier_load(), (0.5, 0.99, 0.999)); sigdigits = 2)
(1.7e-8, 0.49, 5000.0)
```
"""
function outlier_load(;
        scale = 2.0e-8, shape = 4, check_args::Bool = true
    )
    if check_args
        _above_0(scale) && _above_0(shape) || _throw_outside(
            "outlier_load needs a scale and a shape above 0, as in " *
                "outlier_load(scale = 2.0e-8, shape = 4)"
        )
        return GeneralizedExtremeValue(zero(scale), scale, shape)
    end
    size = _or_1(scale)
    return GeneralizedExtremeValue(zero(size), size, _or_nan(shape, scale))
end
