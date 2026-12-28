# Wastewater <picture><source media="(prefers-color-scheme: dark)" srcset="docs/src/assets/logo-dark.svg"><img src="docs/src/assets/logo.svg" width="150" alt="Wastewater logo" align="right"></picture>

<!-- badges:start -->
| **Documentation** | **Build Status** | **Code Quality** | **License & DOI** | **Downloads** |
|:-----------------:|:----------------:|:----------------:|:-----------------:|:-------------:|
| [![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://wastewater.epiaware.org/stable/) [![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://wastewater.epiaware.org/dev/) | [![Test](https://github.com/EpiAware/Wastewater.jl/actions/workflows/test.yaml/badge.svg?branch=main)](https://github.com/EpiAware/Wastewater.jl/actions/workflows/test.yaml) [![codecov](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg)](https://codecov.io/gh/EpiAware/Wastewater.jl) [![AD](https://github.com/EpiAware/Wastewater.jl/actions/workflows/ad.yaml/badge.svg?branch=main)](https://github.com/EpiAware/Wastewater.jl/actions/workflows/ad.yaml) | [![code style: runic](https://img.shields.io/badge/code_style-%E1%9A%B1%E1%9A%A2%E1%9A%BE%E1%9B%81%E1%9A%B2-black)](https://github.com/fredrikekre/Runic.jl) [![Aqua QA](https://raw.githubusercontent.com/JuliaTesting/Aqua.jl/master/badge.svg)](https://github.com/JuliaTesting/Aqua.jl) [![JET](https://img.shields.io/badge/%E2%9C%88%EF%B8%8F%20tested%20with%20-%20JET.jl%20-%20red)](https://github.com/aviatesk/JET.jl) | [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT) | [![Downloads](https://img.shields.io/badge/dynamic/json?url=http%3A%2F%2Fjuliapkgstats.com%2Fapi%2Fv1%2Ftotal_downloads%2FWastewater&query=total_requests&label=Downloads)](https://juliapkgstats.com/pkg/Wastewater) [![Downloads](https://img.shields.io/badge/dynamic/json?url=http%3A%2F%2Fjuliapkgstats.com%2Fapi%2Fv1%2Fmonthly_downloads%2FWastewater&query=total_requests&suffix=%2Fmonth&label=Downloads)](https://juliapkgstats.com/pkg/Wastewater) |

| ForwardDiff | ReverseDiff (tape) | ReverseDiff (compiled) | Enzyme forward | Enzyme reverse | Mooncake reverse | Mooncake forward |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| [![cov ForwardDiff](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-forwarddiff)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-forwarddiff) | [![cov ReverseDiff](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-reversediff)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-reversediff) | [![cov ReverseDiff compiled](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-reversediff-compiled)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-reversediff-compiled) | [![cov Enzyme forward](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-enzyme-forward)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-enzyme-forward) | [![cov Enzyme reverse](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-enzyme-reverse)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-enzyme-reverse) | [![cov Mooncake reverse](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-mooncake-reverse)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-mooncake-reverse) | [![cov Mooncake forward](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-mooncake-forward)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-mooncake-forward) |
<!-- badges:end -->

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

The [tutorial](https://wastewater.epiaware.org/dev/tutorials/sewer/) follows an outbreak from infections to samples.

A concentration alone cannot say how many people are infected, as more people shedding less give the same sample.
Case counts settle the scale:

```julia
using Wastewater, Distributions, Statistics

cases = [52, 60, 71, 85, 96, 110, 131]         # reported each day
flow = fill(1.5e8, 7)                          # litres a day
concentration = [3.6e4, 3.9e4, 4.9e4, 5.4e4, 6.6e4, 7.5e4, 8.6e4]   # copies per litre

load_per_case = calibrated_load(concentration .* flow, cases)
```

People differ, so the load from a few of them varies a lot, and from many of them hardly at all.
The coefficient of variation between people is 1 here, and loads are in units of the average person:

```julia
people = total_load.([2, 200], 1.0)
quantile.(people, 0.05), quantile.(people, 0.95)
```

`outlier_load` is the extra load on a day that infections do not explain.
It is almost always nothing, and now and then very large:

```julia
extra = outlier_load()
quantile.(extra, (0.5, 0.99, 0.999))
```

## The other steps

| Step | Use |
|:--|:--|
| Infections to the load, from shedding weights you supply | [`Convolution`](https://composablerecurrences.epiaware.org/dev/) from ComposableRecurrences |
| Load to concentration | divide by the flow |
| The laboratory's error and its limit | `measured_concentration` from [PolymeraseChainReaction](https://github.com/EpiAware/PolymeraseChainReaction.jl) |

## Related packages

- [EpiSewer](https://github.com/adrian-lison/EpiSewer) by Adrian Lison and colleagues estimates transmission from wastewater in R, and [EpiSewer.jl](https://github.com/seabbs/EpiSewer.jl) is its Julia port.
- [PolymeraseChainReaction.jl](https://github.com/EpiAware/PolymeraseChainReaction.jl) is for the laboratory measurement.
- [ComposableRecurrences.jl](https://composablerecurrences.epiaware.org/dev/) supplies the `Convolution` that turns infections into a load.
- [ComposedDistributions.jl](https://composeddistributions.epiaware.org/dev/) follows one person, for example from infection through symptoms.

## Where to learn more

- [GitHub Repository](https://github.com/EpiAware/Wastewater.jl)

<!-- standard-sections:start -->
<!-- MANAGED by EpiAwarePackageTools.scaffold — do not edit between the
     markers. These standard sections are re-rendered on every update;
     edit the package-owned sections outside them, or CITATION.cff. -->

## Contributing

We welcome contributions and new contributors!
Please open an issue or pull request on [GitHub](https://github.com/EpiAware/Wastewater.jl).
This package follows [ColPrac](https://github.com/SciML/ColPrac) and is formatted with [Runic](https://github.com/fredrikekre/Runic.jl).

## How to cite

If you use Wastewater in your work, please cite it.
Citation metadata lives in `CITATION.cff` in the repository root, which GitHub renders as a "Cite this repository" button on the [repository page](https://github.com/EpiAware/Wastewater.jl).

## Code of conduct

Please note that the Wastewater project is released with a [Contributor Code of Conduct](https://github.com/EpiAware/.github/blob/main/CODE_OF_CONDUCT.md).
By contributing, you agree to abide by its terms.
<!-- standard-sections:end -->
