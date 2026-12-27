# Two small additions, tried from outside the packages
using ComposedDistributions, DistributionsInference, Distributions
using DistributionsInference: parameter_rows, estimated_rows, reconstruct_rows, extra_prior_state, extra_logprior
const DI = DistributionsInference; const CD = ComposedDistributions
# 1. ComposedDistributions: a plain number is a leaf
CD._compose_child(x::Real) = Dirac(float(x))
CD.uncertain(x::Real; prior...) = uncertain(Dirac(float(x)); prior...)
# 2. DistributionsInference: things that can be fitted, fitted together under their names
const Parts = NamedTuple
named(k, row) = merge(row, (; name = Symbol(k, ".", row.name)))
DI.parameter_rows(t::Parts) = [named(k, r) for k in keys(t) for r in parameter_rows(t[k])]
DI.estimated_rows(t::Parts) = [named(k, r) for k in keys(t) for r in estimated_rows(t[k])]
lens(t) = map(DI._flat_length, t)
starts(n) = NamedTuple{keys(n)}((0, cumsum(values(n))[1:(end - 1)]...))
slices(t, x) = (n = lens(t); map((a, l) -> view(x, (a + 1):(a + l)), starts(n), n))
number(d) = d; number(d::Dirac) = d.value         # a number comes back as a number
rebuild(p, x) = isempty(x) ? p : reconstruct_rows(p, x)
DI.reconstruct_rows(t::Parts, x::AbstractVector) = map((p, v) -> number(rebuild(p, v)), t, slices(t, x))
DI.extra_prior_state(t::Parts) = map(extra_prior_state, t)
DI.extra_logprior(t::Parts, m, x::AbstractVector, s) = sum(map((p, v, a) -> extra_logprior(p, nothing, v, a), t, slices(t, x), s))
