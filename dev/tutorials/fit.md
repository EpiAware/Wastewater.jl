# Fit to samples

This page estimates how fast a made-up outbreak grows, when people differ and one sample is an outlier. DistributionsInference sets what is estimated, and Wren samples it. It is for anyone who has seen [how a sample comes about](/tutorials/sewer#sewer) and has fitted a Bayesian model before. The examples below also use ComposableRecurrences, PolymeraseChainReaction, DistributionsInference, Wren, ForwardDiff, Distributions, Statistics, StableRNGs, CairoMakie and AlgebraOfGraphics.

## Made-up samples

Infections grow by 10% a day, and the sample on day 28 is six times too high. The five-day shedding weights below keep this example self-contained. In practice, `shedding_weights` in [ViralLoads.jl](https://github.com/EpiAware/ViralLoads.jl) can integrate them from a within-host trajectory.

```julia
using Wastewater, ComposableRecurrences, PolymeraseChainReaction
using Distributions, DistributionsInference, Statistics, StableRNGs
using DistributionsInference: from_inference, to_wren
using Wren, ForwardDiff
using CairoMakie, AlgebraOfGraphics

const sewer = Convolution([0.05, 0.25, 0.3, 0.25, 0.15]; lags = 0:4)
days = 1:40
load_per_case = 1.0e11
flow = 1.5e8
to_concentration = load_per_case / flow

rng = StableRNG(5)
infections = 3 .* exp.(0.1 .* days)
people = rand.(rng, total_load.(infections, 1.0))
sampled = 4:2:40
samples = rand.(
    rng, measured_concentration.(to_concentration .* sewer(people), 0.2)
)[sampled]
samples[sampled .== 28] .*= 6;
```

## What to estimate

An outbreak has a number of infections on day 0 and a growth rate, each with a prior. These two methods are all that DistributionsInference needs.

```julia
struct Outbreak{T <: Real}
    start::T
    growth::T
end
infected(outbreak, days) =
    [outbreak.start * exp(outbreak.growth * day) for day in days]

function DistributionsInference.parameter_rows(o::Outbreak)
    return [
        (
            name = :start, value = o.start,
            prior = LogNormal(1.0, 1.0), support = (0.0, Inf),
        ),
        (
            name = :growth, value = o.growth,
            prior = Normal(0.0, 0.2), support = (-Inf, Inf),
        ),
    ]
end
DistributionsInference.reconstruct_rows(::Outbreak, x::AbstractVector) =
    Outbreak(x[1], x[2])
```

## The model

The load of each day and its outlier are estimated with the rest. `check_args = false` lets the sampler try values out of range, which it then rejects.

```julia
@wren function sewage(outbreak, y, days, sampled, to_concentration)
    fitted = epidemic ~ outbreak
    average = infected(fitted, days)
    people ~ product_distribution(
        total_load.(average, 1.0; check_args = false)
    )
    @iid extra ~ outlier_load() size = length(sampled)
    error ~ truncated(Normal(0, 0.5); lower = 0)
    seen = to_concentration .* (sewer(people)[sampled] .+ extra)
    @observe y ~ product_distribution(
        measured_concentration.(seen, error; check_args = false)
    )
end

template = Outbreak(5.0, 0.0)
model = sewage(to_wren(template), samples, days, sampled, to_concentration)
chain = Wren.nuts(
    StableRNG(1), model, 500, 1;
    adtype = Wren.AutoForwardDiff(), progress = false, reduce_copies = false
);
```

## The result

Each draw is an `Outbreak`, so its curve can be worked out again.

```julia
fits = from_inference(template, chain; each = true, prefix = :epidemic)
quantile([fit.growth for fit in fits], (0.05, 0.5, 0.95))
```

```
(0.09406033286563, 0.1054143143024611, 0.1202707238501761)
```

```julia
curves = reduce(hcat, [infected(fit, days) for fit in fits])
band = (
    day = days, low = quantile.(eachrow(curves), 0.05),
    high = quantile.(eachrow(curves), 0.95),
)
draw(
    data(band) * mapping(:day, :low, :high) * visual(Band, alpha = 0.3) +
        data((day = days, infections = infections)) *
        mapping(:day, :infections) * visual(Lines, linestyle = :dash);
    axis = (xlabel = "Day", ylabel = "Infections", yscale = log10)
)
```

The band holds 90% of the draws, and the dashed line made the data.

The fit also says which samples infections do not explain.

```julia
extra = reduce(hcat, vec(collect(chain[@vn(extra)])))
draw(
    data((day = sampled, extra = median.(eachrow(extra)))) *
        mapping(:day, :extra) * visual(Stem);
    axis = (xlabel = "Day", ylabel = "Extra load, in people")
)
```

Only day 28 stands out.
