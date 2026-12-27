# Wastewater <picture><source media="(prefers-color-scheme: dark)" srcset="docs/src/assets/logo-dark.svg"><img src="docs/src/assets/logo.svg" width="150" alt="Wastewater logo" align="right"></picture>

<!-- badges:start -->
| **Documentation** | **Build Status** | **Code Quality** | **License & DOI** | **Downloads** |
|:-----------------:|:----------------:|:----------------:|:-----------------:|:-------------:|
| [![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://wastewater.epiaware.org/stable/) [![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://wastewater.epiaware.org/dev/) | [![Test](https://github.com/EpiAware/Wastewater.jl/actions/workflows/test.yaml/badge.svg?branch=main)](https://github.com/EpiAware/Wastewater.jl/actions/workflows/test.yaml) [![codecov](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg)](https://codecov.io/gh/EpiAware/Wastewater.jl) [![AD](https://github.com/EpiAware/Wastewater.jl/actions/workflows/ad.yaml/badge.svg?branch=main)](https://github.com/EpiAware/Wastewater.jl/actions/workflows/ad.yaml) | [![code style: runic](https://img.shields.io/badge/code_style-%E1%9A%B1%E1%9A%A2%E1%9A%BE%E1%9B%81%E1%9A%B2-black)](https://github.com/fredrikekre/Runic.jl) [![Aqua QA](https://raw.githubusercontent.com/JuliaTesting/Aqua.jl/master/badge.svg)](https://github.com/JuliaTesting/Aqua.jl) [![JET](https://img.shields.io/badge/%E2%9C%88%EF%B8%8F%20tested%20with%20-%20JET.jl%20-%20red)](https://github.com/aviatesk/JET.jl) | [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT) | [![Downloads](https://img.shields.io/badge/dynamic/json?url=http%3A%2F%2Fjuliapkgstats.com%2Fapi%2Fv1%2Ftotal_downloads%2FWastewater&query=total_requests&label=Downloads)](https://juliapkgstats.com/pkg/Wastewater) [![Downloads](https://img.shields.io/badge/dynamic/json?url=http%3A%2F%2Fjuliapkgstats.com%2Fapi%2Fv1%2Fmonthly_downloads%2FWastewater&query=total_requests&suffix=%2Fmonth&label=Downloads)](https://juliapkgstats.com/pkg/Wastewater) |

| ForwardDiff | ReverseDiff (tape) | ReverseDiff (compiled) | Enzyme forward | Enzyme reverse | Mooncake reverse | Mooncake forward |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| [![cov ForwardDiff](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-forwarddiff)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-forwarddiff) | [![cov ReverseDiff](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-reversediff)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-reversediff) | [![cov ReverseDiff compiled](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-reversediff-compiled)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-reversediff-compiled) | [![cov Enzyme forward](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-enzyme-forward)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-enzyme-forward) | [![cov Enzyme reverse](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-enzyme-reverse)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-enzyme-reverse) | [![cov Mooncake reverse](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-mooncake-reverse)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-mooncake-reverse) | [![cov Mooncake forward](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-mooncake-forward)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-mooncake-forward) |
<!-- badges:end -->

Wastewater is a Julia package for relating infections to measurements of virus in sewage.

## Why Wastewater?

- Turn infections into the copies of virus reaching the sewer each day, using shedding weights you supply.
- Score samples that came back below the limit of the laboratory, instead of dropping them.
- Use each step in a model of your own, as the results are ordinary arrays and Distributions.jl distributions.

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

Infected people shed virus into the sewer over several days, and the flow of that day dilutes it.
`shedding` takes the weight on each day since infection, for example from a published study.
`measured` gives the distribution of what the laboratory reports.

```julia
using Wastewater, Distributions

infections = [50, 60, 75, 90, 110, 130, 160]   # new infections each day
flow = 1.5e8                                   # litres a day

# Copies shed on days 0 to 5 after infection, 1e11 in total for each person.
shed = shedding(0:5, [0.1, 0.25, 0.25, 0.2, 0.1, 0.1]; load_per_case = 1.0e11)
expected = shed(infections) ./ flow            # copies per litre

# A 30% error, and nothing reported below 10,000 copies per litre.
seen = measured.(expected; cv = 0.3, limit = 10_000)
samples = rand.(seen)                          # made-up samples
sum(logpdf.(seen, samples))                    # the score of real ones
```

The first days are low because nobody was infected before them here.
Give earlier infections as `shed(infections; history = earlier)`.
A sample below the limit is written as the limit itself.

## Related packages

- [EpiSewer](https://github.com/adrian-lison/EpiSewer) by Adrian Lison and colleagues estimates transmission from wastewater in R, and [EpiSewer.jl](https://github.com/seabbs/EpiSewer.jl) is its Julia port.
- [ComposableRecurrences.jl](https://composablerecurrences.epiaware.org/dev/) supplies the `Convolution` that `shedding` returns.
- [ReparameterisedDistributions.jl](https://reparameteriseddistributions.epiaware.org/stable/) builds the measurement from its mean and spread.
- [CensoredDistributions.jl](https://censoreddistributions.epiaware.org/stable/) handles readings that were rounded.
- [ComposedDistributions.jl](https://composeddistributions.epiaware.org/dev/) follows one person, for example from infection through symptoms.
- [PolymeraseChainReaction.jl](https://github.com/EpiAware/PolymeraseChainReaction.jl) is for the laboratory measurement itself.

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
