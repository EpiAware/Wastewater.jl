# [Tutorials](@id tutorials)

## A first example

`shedding` turns infections into copies of virus reaching the sewer, and `measured` gives the distribution of a sample.

```@example first
using Wastewater, Distributions

shed = shedding(0:3, [1, 4, 3, 2]; load_per_case = 1.0e11)
expected = shed([10, 20, 40, 60]; history = [5, 6, 8]) ./ 1.5e8
```

The expected concentrations are in copies per litre, for a flow of 150 million litres a day.
A sample that day is spread around its expected value:

```@example first
seen = measured(last(expected); cv = 0.3, limit = 5.0e3)
quantile.(seen, (0.05, 0.5, 0.95))
```

## Tutorials

- [From infections to samples](@ref sewer) follows an outbreak through the sewer and the laboratory.
- [Measured by digital PCR](@ref digital-pcr) replaces the percentage error with the count a digital PCR machine reports.

## Learning more

- The full interface is in the [Public API](@ref public-api).
- To report a problem or ask a question, open an issue on the [GitHub repository](https://github.com/EpiAware/Wastewater.jl).
