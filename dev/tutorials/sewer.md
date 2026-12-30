# From infections to samples

This page follows a made-up outbreak from infections to the numbers a laboratory reports.

It is for anyone who wants to know what the package does before fitting anything. The examples below also use ComposableRecurrences, PolymeraseChainReaction, LoweredDistributions, Distributions, Statistics, LinearAlgebra, StableRNGs, DataFramesMeta, CairoMakie and AlgebraOfGraphics.

## People differ

The _load_ is the number of virus copies that reach the treatment plant in a day. `total_load` gives the load from everyone infected on a day, in units of the average person. With a coefficient of variation of 1, some people shed several times the average.

```julia
using Wastewater, ComposableRecurrences, PolymeraseChainReaction
using Distributions, Statistics, StableRNGs
using CairoMakie, AlgebraOfGraphics, DataFramesMeta

rng = StableRNG(3)
days = 1:60
infections = [2 * exp(0.12 * min(t, 40) - 0.08 * max(t - 40, 0)) for t in days]
people = total_load.(infections, 1.0)
load_df = DataFrame(
    day = days, middle = infections,
    low = quantile.(people, 0.05) ./ infections,
    high = quantile.(people, 0.95) ./ infections
)
draw(
    data(load_df) * mapping(:day, :low, :high) * visual(Band, alpha = 0.3) +
        mapping([1]) * visual(HLines);
    axis = (xlabel = "Day", ylabel = "Load as a share of the average")
)
```

![](oqbyegn.png){width=600px height=450px}

The band holds 90% of loads. It is wide early on, when a few people decide the load, and narrow near the peak.

## Outliers

`outlier_load` is the extra load on a day that infections do not explain. These 60 days have one that is worth more than an average person.

```julia
extra = rand.(rng, fill(outlier_load(), 60))
draw(
    data(DataFrame(day = days, extra = extra)) * mapping(:day, :extra) *
        visual(Stem);
    axis = (xlabel = "Day", ylabel = "Extra load, in people")
)
```

![](ceccrni.png){width=600px height=450px}

On most days it is nothing, and on day 52 it is as if about 360 more people were infected.

## The load of one person, from samples

A person sheds over many days, so the load follows infections with a delay. The _shedding weights_ give the share of a person's total viral output on each day since infection. For a real analysis you can integrate them from a within-host trajectory with `shedding_weights` in [ViralLoads.jl](https://github.com/EpiAware/ViralLoads.jl). This page uses a fixed ten-day vector so the example stays self-contained. The copies per person and the flow then give the concentration.

```julia
weights = [0.0, 0.05, 0.15, 0.2, 0.2, 0.15, 0.1, 0.08, 0.05, 0.02]
sewer = Convolution(weights; lags = 0:9)
load_per_case = 1.0e11
flow = [1.5e8 * (1 + 0.8 * (t % 13 == 0) + 0.15 * sin(t)) for t in days]
average = sewer(infections; gain = load_per_case ./ flow)
concentration = sewer(rand.(rng, people); gain = load_per_case ./ flow) .+
    load_per_case .* extra ./ median(flow)
```

```ansi
60-element Vector{Float64}:
      7.37644072010945e-5
     46.654083378433
    189.92473193115413
    472.402332418274
    840.8840027357228
   1053.5494722719914
   1192.233015256533
   1454.3010656107554
   2033.432574676396
   2800.2788679893574
      ⋮
 281276.5816673289
  77822.4195881846
  82210.64216193992
  81343.14781976712
  68964.13031921053
  55015.23321276238
  46599.05990065037
  44317.47515111547
  46357.653202961665
```

Samples are taken three times a week, and `measured_concentration` gives the distribution of what the laboratory reports, here with an error of 20%.

```julia
sampled = [t for t in days if t > 3 && t % 7 in (1, 3, 5)]
samples = rand.(rng, measured_concentration.(concentration[sampled], 0.2))
draw(
    data(DataFrame(day = days, average = average)) *
        mapping(:day, :average) * visual(Lines, color = :grey) +
        data(DataFrame(day = sampled, sample = samples)) *
        mapping(:day, :sample) * visual(Scatter, markersize = 12);
    axis = (xlabel = "Day", ylabel = "Copies per litre", yscale = log10)
)
```

![](cmkyufv.png){width=600px height=450px}

The line is what average people would give, and its dips are wet days. The high sample on day 52 is the outlier, and not a burst of infections.

In practice the load of one person is what is missing. `calibrated_load` works it out from these samples and case counts, here with every infection reported.

```julia
usual = sampled .!= 52
calibrated_load(
    (samples .* flow[sampled])[usual], infections; days = sampled[usual],
    lags = 0:9, weights
)
```

```ansi
9.853369487497522e10
```

It gives about 9.9e10 copies, close to the 1e11 that made the samples. The outlier is left out, as one very high sample would raise the result for everyone.

## From a compartmental model

A compartmental model needs a continuous delay from infection to the sewer, which you supply. `lower` from LoweredDistributions turns it into compartments.

```julia
using LoweredDistributions, LinearAlgebra

stages = PhaseType(lower(Gamma(3.0, 1.5)))
one_day = exp(Matrix(stages.S'))      # what stays in each compartment, and where
function leaving(infections)
    inside = zeros(size(stages.S, 1))
    return map(infections) do new
        inside = inside .+ new .* stages.α
        before = sum(inside)
        inside = one_day * inside
        before - sum(inside)
    end
end
```

```ansi
leaving (generic function with 1 method)
```

The rest is the same, with the people who leave the last compartment that day in place of the convolution. Their number is not whole, which `total_load` allows.

```julia
arrivals = leaving(infections)
loads = rand.(rng, total_load.(arrivals, 1.0))
model_df = DataFrame(
    day = days, average = load_per_case .* arrivals ./ flow,
    concentration = load_per_case .* loads ./ flow
)
draw(
    data(model_df[5:end, :]) * (
        mapping(:day, :average) * visual(Lines, color = :grey) +
            mapping(:day, :concentration) * visual(Scatter)
    );
    axis = (xlabel = "Day", ylabel = "Copies per litre", yscale = log10)
)
```

![](pefxdth.png){width=600px height=450px}

The points are before the laboratory's error, so their spread is the difference between people alone. It shrinks as more are infected.
