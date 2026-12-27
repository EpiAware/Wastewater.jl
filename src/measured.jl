@doc raw"""
Build the distribution of one measured concentration.

The measurement is a `Gamma` with mean `expected` and standard deviation
`cv * expected`, so the error is a share of the amount.
A sample below `limit` is reported as the limit itself, and scored by the
probability of being at or below it.
This is

```julia
d = reparameterise(Gamma; mean = expected, sd = cv * expected)
censored(d; lower = limit)
```

from ReparameterisedDistributions and Distributions, without the `censored`
when no `limit` is given.
For another shape of error, write that line with another family, such as
`LogNormal`.
With a limit the result has quantiles but no `mean`, which Distributions does
not define for a censored `Gamma`.

Units are yours: `expected` and `limit` share one, such as copies per litre,
and the result is in the same unit.
Broadcast over a series, as in `measured.(expected; cv = 0.3)`.

The measurement with a percentage error follows EpiSewer by Adrian Lison and
colleagues (Lison et al., 2026,
[doi:10.1038/s41467-026-75380-3](https://doi.org/10.1038/s41467-026-75380-3)).

# Arguments

- `expected`: the expected concentration, above 0.

# Keyword Arguments

- `cv`: the coefficient of variation, the standard deviation of the error as
  a share of `expected`; 0.3 is an error of 30%.
- `limit`: the lowest concentration the laboratory reports, in the unit of
  `expected`; none by default.

# Throws

- `ArgumentError` when `expected` or `cv` is not above 0 and finite.
  Days before any virus reaches the sewer have an expected concentration of
  0, so leave them out or give the infections before them as `history`.

# Examples

```jldoctest
julia> using Distributions

julia> d = measured(5.0e4; cv = 0.3)
reparameterise(Gamma; mean = 50000.0, sd = 15000.0)
  native: Gamma(11.11111111111111, 4500.0)

julia> seen = measured(5.0e4; cv = 0.3, limit = 4.0e4);

julia> logpdf(seen, 4.0e4) ≈ logcdf(d, 4.0e4)
true

julia> logpdf(seen, 6.0e4) == logpdf(d, 6.0e4)
true
```
"""
function measured(expected; cv, limit = nothing)
    _check_measured(expected, cv)
    d = reparameterise(Gamma; mean = expected, sd = cv * expected)
    return _limited(d, limit)
end

_limited(d, ::Nothing) = d
_limited(d, limit) = censored(d; lower = limit)

function _check_measured(expected, cv)
    (expected > 0 && isfinite(expected)) || throw(
        ArgumentError(
            "measured needs an expected concentration above 0; leave out " *
                "days before any virus reaches the sewer, or give the " *
                "infections before them as `history`"
        )
    )
    (cv > 0 && isfinite(cv)) || throw(
        ArgumentError(
            "cv must be above 0, such as cv = 0.3 for an error of 30%"
        )
    )
    return nothing
end
