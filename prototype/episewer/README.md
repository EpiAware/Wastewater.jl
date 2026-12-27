# EpiSewer's main model, from low level packages

This is the code behind [ProjectProposals#19](https://github.com/EpiAware/ProjectProposals/issues/19).
It is for reference, and is not meant to be merged.

- `model.jl` has the data, the template and the score, with no Turing or Wren in them.
- `fit.jl` fits it with Wren, and checks it on the days that were held back.
- `Formulas.jl` and `parts.jl` stand in for ComposableFormulas and the two additions in ProjectProposals#25.

It ran on Wastewater `e3ec9dc` and ComposableRecurrences `ae04a93`, with ReportingDelays not needed.
Set `EPISEWER_DATA` to the `data/example_zurich` folder of [EpiSewer.jl](https://github.com/seabbs/EpiSewer.jl), then run `fit.jl`.

One chain of 300 draws took 22 minutes with ForwardDiff.
The score turns away impossible values itself, because an error from a distribution stops the whole fit.

Not in it: outlier spikes, different shedding between people, EpiSewer's second curve for R, and R's priors on the length scales.
