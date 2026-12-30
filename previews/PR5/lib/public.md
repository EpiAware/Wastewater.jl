# Public API — Wastewater.jl

Relate the load in a sewer to the number of people infected, allowing for
differences between people and for odd samples.

# Examples

```julia
using Wastewater, Distributions
load_per_case = calibrated_load([2.0e12, 4.0e12], [10, 20])
people = total_load.([10, 20], 1.0)
extra = outlier_load()
```

## `calibrated_load`

Work out the copies shed by one infected person in total, from samples and
case counts.

A concentration alone cannot say how many people are infected, because more
people shedding less give the same sample.
Case counts settle the scale.
This is the slope ``m`` of a straight line through 0 of the load against the
cases, by weighted least squares over a range of lags:

```math
m = a \, \frac{\sum_s w_s \sum_i \ell_i \, c_{t_i - s}}
{\sum_s w_s \sum_i c_{t_i - s}^2},
```

where ``\ell_i`` is the load on day ``t_i``, ``c_t`` the cases on day ``t``,
``w_s`` the weight of lag ``s`` and ``a`` the `ascertainment`.
A lag that reaches a day before the first or after the last of `cases` is left
out with its weight, and does not count as a day with no cases.

It is a rough number for the scale and has no uncertainty.
Reproduction numbers barely depend on it, while the number of infections is in
proportion to it.
With no case counts, a smallest number of cases does the same job:
`minimum(load) / fewest_cases`.

This is for daily counts.
In a compartmental model, multiply the number of people leaving the last
compartment by the same number.

The method is that of `suggest_load_per_case` in EpiSewer by Adrian Lison and
colleagues (Lison et al., 2026,
[doi:10.1038/s41467-026-75380-3](https://doi.org/10.1038/s41467-026-75380-3)),
which also rounds the result to two significant figures, as
`round(m; sigdigits = 2)` does.

# Arguments

- `load`: the copies in the sewer on each sampled day, `concentration .* flow`,
  with the flow in the volume the concentration is given for.
  Average several samples of one day first.
  Leave out the days with no sample, and give `days`.
- `cases`: the reported cases on every day, one after another, with 0 on a day
  with none.

# Keyword Arguments

- `days`: the position in `cases` of the day of each sample; by default the
  samples are from the first days, one a day.
  For dates it is `Dates.value.(date .- first_date) .+ 1`, with `first_date`
  that of the first of `cases`.
- `ascertainment`: the share of infected people who are reported, above 0 and
  at most 1.
- `lags`: how many days the cases come before the load; negative when cases are
  reported later.
- `weights`: the weight of each lag, on any scale; lags near 0 count most by
  default.
- `check_args`: whether to throw for values out of range.

# Throws

- `DimensionMismatch` when there is not one day for each load, or one weight
  for each lag.
- `ArgumentError` when a load, a case count or a weight is missing, negative
  or not finite, a day is not a whole number, `ascertainment` is not above 0
  and at most 1, or no sample has cases within the lags.

# Examples

```jldoctest
julia> cases = [10, 20, 40, 50, 30, 20, 10];

julia> load = 2.0e11 .* cases[[2, 4, 6]];

julia> calibrated_load(load, cases; days = [2, 4, 6], lags = 0:0)
2.0e11

julia> daily = [missing, load[1], missing, load[2], missing, load[3], missing];

julia> days = findall(!ismissing, daily);

julia> calibrated_load(daily[days], cases; days, lags = 0:0)
2.0e11
```

## `outlier_load`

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

## `total_load`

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

Draw the total load from a standard normal, for models that estimate standard
normals in place of the loads.

`total_load(infections, cv, z)` is a number, and has the law
`total_load(infections, cv)` when `z` has a standard normal one.
A sampler often moves more easily through such a `z` than through the loads,
whose spread changes with the infections.

With mean ``n`` and coefficient of variation ``c``, it is

```math
n \left(1 - v + z \sqrt{v}\right)^3, \qquad v = \frac{c^2}{9 n},
```

with what is cubed kept above 0 by ``(x + \sqrt{x^2 + v / 20}) / 2``.
This is the approximation of Wilson and Hilferty (1931,
[doi:10.1073/pnas.17.12.684](https://doi.org/10.1073/pnas.17.12.684)) to a
gamma distribution, whose own quantiles have no formula.
From one infection on, with a `cv` of 1, the middle 90% of draws are within
0.03 average loads of the exact ones.
It gets closer as ``n / c^2`` grows, and is poor when that is below about a
half.

# Arguments

- `infections` and `cv`: as for the distribution.
- `z`: the value of a standard normal.

# Keyword Arguments

- `check_args`: whether to throw for values out of range.
  In a fit use `false`, which gives `NaN` for them.

# Throws

- `ArgumentError` when `infections` or `cv` is not above 0 and finite.

# Examples

```jldoctest
julia> round(total_load(400, 1.0, 1.0); digits = 1)
420.0

julia> round(total_load(400, 1.0, 0.0); digits = 1)
399.7
```
