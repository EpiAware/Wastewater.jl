@doc raw"""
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
"""
function calibrated_load(
        load, cases; days = eachindex(load), ascertainment = 1, lags = -7:7,
        weights = 1 ./ (abs.(lags) .+ 1), check_args::Bool = true
    )
    length(days) == length(load) || throw(
        DimensionMismatch(
            "calibrated_load needs the day of each load, got " *
                "$(length(days)) days and $(length(load)) loads"
        )
    )
    length(weights) == length(lags) || throw(
        DimensionMismatch(
            "calibrated_load needs one weight for each lag, got " *
                "$(length(weights)) weights and $(length(lags)) lags"
        )
    )
    check_args && _check_calibrated(load, cases, days, ascertainment, weights)
    T = float(promote_type(eltype(load), eltype(cases), eltype(weights)))
    above = below = zero(T)
    for (lag, weight) in zip(lags, weights), (day, copies) in zip(days, load)
        checkbounds(Bool, cases, day - lag) || continue
        count = cases[day - lag]
        above += weight * copies * count
        below += weight * abs2(count)
    end
    !check_args || below > 0 || throw(
        ArgumentError(
            "calibrated_load found no cases within the lags of any load; " *
                "days are positions in cases, so 1 is its first day"
        )
    )
    return ascertainment * above / below
end

function _check_calibrated(load, cases, days, ascertainment, weights)
    for (name, values, advice) in (
            (
                "load", load,
                "keep the days with a sample and say which they are, as in " *
                    "days = findall(!ismissing, load), or isfinite for NaN, " *
                    "then calibrated_load(load[days], cases; days)",
            ),
            ("cases", cases, "every day needs a count, 0 when there were none"),
            ("weights", weights, "give one for each lag"),
        )
        all(x -> !ismissing(x) && x >= 0 && isfinite(x), values) || throw(
            ArgumentError("$name must be finite and 0 or more; $advice")
        )
    end
    all(day -> day isa Integer, days) || throw(
        ArgumentError(
            "days are positions in cases, so 1 is its first day; for dates " *
                "write Dates.value.(date .- first_date) .+ 1"
        )
    )
    0 < ascertainment <= 1 || throw(
        ArgumentError(
            "ascertainment is the share of infected people who are " *
                "reported, such as 0.5 for half of them"
        )
    )
    return nothing
end
