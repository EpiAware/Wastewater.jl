# Wastewater <picture><source media="(prefers-color-scheme: dark)" srcset="docs/src/assets/logo-dark.svg"><img src="docs/src/assets/logo.svg" width="150" alt="Wastewater logo" align="right"></picture>

<!-- badges:start -->
| **Documentation** | **Build Status** | **Code Quality** | **License & DOI** | **Downloads** |
|:-----------------:|:----------------:|:----------------:|:-----------------:|:-------------:|
| [![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://wastewater.epiaware.org/stable/) [![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://wastewater.epiaware.org/dev/) | [![Test](https://github.com/EpiAware/Wastewater.jl/actions/workflows/test.yaml/badge.svg?branch=main)](https://github.com/EpiAware/Wastewater.jl/actions/workflows/test.yaml) [![codecov](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg)](https://codecov.io/gh/EpiAware/Wastewater.jl) [![AD](https://github.com/EpiAware/Wastewater.jl/actions/workflows/ad.yaml/badge.svg?branch=main)](https://github.com/EpiAware/Wastewater.jl/actions/workflows/ad.yaml) | [![code style: runic](https://img.shields.io/badge/code_style-%E1%9A%B1%E1%9A%A2%E1%9A%BE%E1%9B%81%E1%9A%B2-black)](https://github.com/fredrikekre/Runic.jl) [![Aqua QA](https://raw.githubusercontent.com/JuliaTesting/Aqua.jl/master/badge.svg)](https://github.com/JuliaTesting/Aqua.jl) [![JET](https://img.shields.io/badge/%E2%9C%88%EF%B8%8F%20tested%20with%20-%20JET.jl%20-%20red)](https://github.com/aviatesk/JET.jl) | [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT) | [![Downloads](https://img.shields.io/badge/dynamic/json?url=http%3A%2F%2Fjuliapkgstats.com%2Fapi%2Fv1%2Ftotal_downloads%2FWastewater&query=total_requests&label=Downloads)](https://juliapkgstats.com/pkg/Wastewater) [![Downloads](https://img.shields.io/badge/dynamic/json?url=http%3A%2F%2Fjuliapkgstats.com%2Fapi%2Fv1%2Fmonthly_downloads%2FWastewater&query=total_requests&suffix=%2Fmonth&label=Downloads)](https://juliapkgstats.com/pkg/Wastewater) |

| ForwardDiff | ReverseDiff (tape) | ReverseDiff (compiled) | Enzyme forward | Enzyme reverse | Mooncake reverse | Mooncake forward |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| [![cov ForwardDiff](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-forwarddiff)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-forwarddiff) | [![cov ReverseDiff](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-reversediff)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-reversediff) | [![cov ReverseDiff compiled](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-reversediff-compiled)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-reversediff-compiled) | [![cov Enzyme forward](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-enzyme-forward)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-enzyme-forward) | [![cov Enzyme reverse](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-enzyme-reverse)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-enzyme-reverse) | [![cov Mooncake reverse](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-mooncake-reverse)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-mooncake-reverse) | [![cov Mooncake forward](https://codecov.io/gh/EpiAware/Wastewater.jl/graph/badge.svg?flag=ad-mooncake-forward)](https://app.codecov.io/gh/EpiAware/Wastewater.jl?flags%5B0%5D=ad-mooncake-forward) |
<!-- badges:end -->

Wastewater is a Julia package for measurements of virus in sewage.

## Why Wastewater?

- Keep the sewer and the laboratory measurement separate from the epidemic model, so either can be changed alone.
- Supply the shedding weights yourself, for example from a published study.
- Work with ordinary arrays and Distributions.jl distributions, which fit inside other models.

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

This version holds the package set-up, and loading it defines no functions.

```julia
using Wastewater
```

## Related packages

- [EpiSewer](https://github.com/adrian-lison/EpiSewer) by Adrian Lison and colleagues estimates transmission from wastewater in R, and [EpiSewer.jl](https://github.com/seabbs/EpiSewer.jl) is its Julia port.
- [ComposableRecurrences.jl](https://composablerecurrences.epiaware.org/dev/) computes convolutions and renewal equations.
- [CensoredDistributions.jl](https://censoreddistributions.epiaware.org/stable/) supplies censored distributions.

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
