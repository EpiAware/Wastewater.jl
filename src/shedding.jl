@doc raw"""
Build the sewer load of an epidemic from the shedding weights you supply.

The weights say how the copies of virus shed by one person are spread over the
days since infection, for example from a published study.
They are scaled to add up to 1 and multiplied by `load_per_case`, so the load
on day ``t`` is

```math
\ell_t = m \sum_d \frac{w_d}{\sum_k w_k} \, x_{t - d},
```

where ``x`` is the number of infections on each day, ``w_d`` the weight on day
``d`` since infection and ``m`` the copies shed by one person in total.
This is a `Convolution` from ComposableRecurrences,

```julia
Convolution(load_per_case .* weights ./ sum(weights); lags = days)
```

so call the result with the infections to get the load in copies per day.
It takes the keywords of any `Convolution`: `history` for the infections
before the first day, which are otherwise zero, and `at` for the days that
were sampled.
Divide the load by the flow, in litres per day, for the concentration in
copies per litre.

# Arguments

- `days`: the days since infection that the weights belong to, one after
  another, such as `0:5`; day 0 is the day of infection.
- `weights`: the weight on each of those days, on any scale.
  None may be negative.

# Keyword Arguments

- `load_per_case`: the copies shed by one infected person in total.
  From concentrations alone it cannot be told apart from the number of
  infections, so give a value or a tight prior.

# Throws

- `DimensionMismatch` when there is not one weight for each day.
- `ArgumentError` when the days have a gap or start before 0, or the weights
  are negative or add up to 0.

# Examples

```jldoctest
julia> shed = shedding(0:3, [1, 4, 3, 2]; load_per_case = 1.0e9)
Convolution(4 lags)

julia> shed([10, 20, 40]) ./ 2.0e6
3-element Vector{Float64}:
  500.0
 3000.0
 7500.0
```

The same load when the epidemic was already running before the first day:

```jldoctest
julia> shed = shedding(0:3, [1, 4, 3, 2]; load_per_case = 1.0e9);

julia> shed([10, 20, 40]; history = [10, 10, 10]) ./ 2.0e6
3-element Vector{Float64}:
 5000.0
 5500.0
 8500.0
```
"""
function shedding(days, weights; load_per_case)
    _check_shedding(days, weights)
    total = sum(weights)
    _check_total(total)
    return Convolution(
        load_per_case .* _values(weights) ./ total;
        lags = first(days):last(days)
    )
end

# A number times a range is a range in high-precision arithmetic, through
# which Enzyme returns a gradient of zero, so a range is written out first.
_values(weights) = weights
_values(weights::AbstractRange) = collect(weights)

function _check_shedding(days, weights)
    length(days) == length(weights) || throw(
        DimensionMismatch(
            "shedding needs one weight for each day, got $(length(days)) " *
                "days and $(length(weights)) weights"
        )
    )
    isempty(days) && throw(
        ArgumentError("shedding needs at least one day and its weight")
    )
    first(days) >= 0 || throw(
        ArgumentError(
            "days count from the day of infection, which is 0, so they " *
                "cannot start at $(first(days))"
        )
    )
    days == first(days):last(days) || throw(
        ArgumentError(
            "days must follow one another, as in 0:5; give a day with no " *
                "shedding a weight of 0"
        )
    )
    all(>=(0), weights) || throw(
        ArgumentError("shedding weights cannot be negative or NaN")
    )
    return nothing
end

function _check_total(total)
    (total > 0 && isfinite(total)) || throw(
        ArgumentError(
            "shedding weights must be finite and add up to more than 0"
        )
    )
    return nothing
end
