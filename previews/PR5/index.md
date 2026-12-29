# Wastewater

Relate the load in a sewer to the number of people infected, allowing for differences between people and for odd samples.

## Why Wastewater?
- Work out how many copies one infected person sheds in total, from samples and case counts.

- Allow for people who shed more or less than the average, with one formula for few infections and many.

- Keep a single odd sample from looking like a burst of infections.

- Use each part in a model of your own, as the results are ordinary numbers and Distributions.jl distributions.

## Installation

With Julia 1.13 or later:

```julia
using Pkg
Pkg.add(url = "https://github.com/EpiAware/Wastewater.jl")
```

With Julia 1.12, clone the repository:

```sh
git clone https://github.com/EpiAware/Wastewater.jl
```

Then, from the folder that holds the clone, instantiate its environment:

```julia
using Pkg
Pkg.activate("Wastewater.jl")
Pkg.instantiate()
```

## Getting started

The [tutorial](/tutorials/sewer#sewer) follows an outbreak from infections to samples.

A concentration alone cannot say how many people are infected, as more people shedding less give the same sample. Case counts settle the scale:

```julia
using Wastewater, Distributions, Statistics

cases = [52, 60, 71, 85, 96, 110, 131]         # reported each day
flow = fill(1.5e8, 7)                          # litres a day
concentration = [3.6e4, 3.9e4, 4.9e4, 5.4e4, 6.6e4, 7.5e4, 8.6e4]   # copies per litre

load_per_case = calibrated_load(concentration .* flow, cases)
```

```ansi
9.605584216306635e10
```

People differ, so the load from a few of them varies a lot, and from many of them hardly at all. The coefficient of variation between people is 1 here, and loads are in units of the average person:

```julia
people = total_load.([2, 200], 1.0)
quantile.(people, 0.05), quantile.(people, 0.95)
```

```ansi
([0.3553615106986621, 177.32048703304125], [4.743864518390577, 223.8162339154042])
```

`outlier_load` is the extra load on a day that infections do not explain. It is almost always nothing, and now and then very large:

```julia
extra = outlier_load()
quantile.(extra, (0.5, 0.99, 0.999))
```

```ansi
(1.666048417546161e-8, 0.4900582449930539, 4990.005832494976)
```

## The other steps

| Step                                                     | Use                                                                                                             |
|:-------------------------------------------------------- |:--------------------------------------------------------------------------------------------------------------- |
| Infections to the load, from shedding weights you supply | [`Convolution`](https://composablerecurrences.epiaware.org/dev/) from ComposableRecurrences                     |
| Load to concentration                                    | divide by the flow                                                                                              |
| The laboratory's error and its limit                     | `measured_concentration` from [PolymeraseChainReaction](https://github.com/EpiAware/PolymeraseChainReaction.jl) |

## Related packages
- [EpiSewer](https://github.com/adrian-lison/EpiSewer) by Adrian Lison and colleagues estimates transmission from wastewater in R, and [EpiSewer.jl](https://github.com/seabbs/EpiSewer.jl) is its Julia port.

- [PolymeraseChainReaction.jl](https://github.com/EpiAware/PolymeraseChainReaction.jl) is for the laboratory measurement.

- [ComposableRecurrences.jl](https://composablerecurrences.epiaware.org/dev/) supplies the `Convolution` that turns infections into a load.

- [ComposedDistributions.jl](https://composeddistributions.epiaware.org/dev/) follows one person, for example from infection through symptoms.

## Where to learn more
- [GitHub Repository](https://github.com/EpiAware/Wastewater.jl)

## Contributing

We welcome contributions and new contributors! Please open an issue or pull request on [GitHub](https://github.com/EpiAware/Wastewater.jl). This package follows [ColPrac](https://github.com/SciML/ColPrac) and is formatted with [Runic](https://github.com/fredrikekre/Runic.jl).

## How to cite

If you use Wastewater in your work, please cite it. Citation metadata lives in `CITATION.cff` in the repository root, which GitHub renders as a "Cite this repository" button on the [repository page](https://github.com/EpiAware/Wastewater.jl).

## Code of conduct

Please note that the Wastewater project is released with a [Contributor Code of Conduct](https://github.com/EpiAware/.github/blob/main/CODE_OF_CONDUCT.md). By contributing, you agree to abide by its terms.
