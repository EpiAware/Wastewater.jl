@doc raw"""
Build the distribution of the total load from a number of infected people who
do not all shed the same.

The load is in units of the average person, so its mean is the number of
infections.
Each person's own total is a `Gamma` with mean 1 and coefficient of variation
`cv`, and the sum of ``n`` of those is again a `Gamma`:

```julia
Gamma(infections / cv^2, cv^2)
```

which is what this returns.
It is exact for one person and for a million, so there is no change of formula
between few and many.
The standard deviation is `cv * sqrt(infections)`, so differences between
people matter most when few are infected.

- For one person, `total_load(1, cv)` is how much their total differs from the
  average.
- For daily counts, broadcast it: `total_load.(infections, cv)`.
- For a compartmental model, use it in the same way, as `infections` need not
  be a whole number.

Multiply by the copies per person, such as the [`calibrated_load`](@ref), for
copies.

The variation between people follows EpiSewer by Adrian Lison and colleagues
(Lison et al., 2026,
[doi:10.1038/s41467-026-75380-3](https://doi.org/10.1038/s41467-026-75380-3)),
where `cv` is 1 by default.
`cv` is hard to tell apart from measurement error, so give a value or a tight
prior.

# Arguments

- `infections`: the number of people infected, above 0.
- `cv`: the coefficient of variation between people, above 0: the standard
  deviation of one person's total as a share of the average.

# Keyword Arguments

- `check_args`: whether to throw for values out of range.
  In a fit use `false`, so that such a value scores `NaN` and the sampler
  rejects it.

# Throws

- `ArgumentError` when `infections` or `cv` is not above 0 and finite.
  Nobody infected means no load, so leave those days out.

# Examples

```jldoctest
julia> using Distributions

julia> d = total_load(400, 1.0);

julia> mean(d), std(d)
(400.0, 20.0)

julia> round(cdf(total_load(1, 1.0), 0.1); digits = 3)
0.095
```
"""
function total_load(infections, cv; check_args::Bool = true)
    if check_args
        _above_0(infections) || _throw_outside(
            "total_load needs infections above 0; leave out the days with " *
                "nobody infected, whose load is 0"
        )
        _above_0(cv) || _throw_outside(
            "cv is the coefficient of variation between people and must be " *
                "above 0, as in total_load(20, 1.0)"
        )
        return Gamma(infections / cv^2, cv^2; check_args = false)
    end
    scale = _or_1(cv)^2
    return Gamma(_or_nan(infections, cv) / scale, scale; check_args = false)
end
