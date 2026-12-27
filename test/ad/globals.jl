# The gradient of a log density that reads ordinary, non-const globals, for
# the backend named on the command line. `test/ad/scenarios.jl` runs it in a
# fresh process, where nothing has been compiled before.
using ADFixtures: backends
using DifferentiationInterface: gradient, AutoForwardDiff
using Distributions: logpdf
using Wastewater

days = 0:3
infections = [10.0, 20.0, 40.0, 60.0, 80.0]
limit = 25.0

# Enzyme refuses Base's own `./` between a fitted vector and an untyped
# global, so the flow is a number here.
flow = 2.0
samples = (25.0, 70.0)

function score(θ)
    shed = shedding(days, exp.(θ[1:4]); load_per_case = exp(θ[5]))
    load = shed(infections; history = [5.0, 5.0, 5.0])
    low = measured(load[1] / flow; cv = exp(θ[6]), limit)
    high = measured(load[4] / flow; cv = exp(θ[6]), limit)
    return logpdf(low, samples[1]) + logpdf(high, samples[2])
end

θ = log.([0.1, 0.4, 0.3, 0.2, 3.0, 0.4])
backend = only(b.backend for b in backends() if b.name == ARGS[1])
found = gradient(score, backend, θ)
reference = gradient(score, AutoForwardDiff(), θ)
isapprox(found, reference; rtol = 1.0e-6) ||
    error("got $found, and ForwardDiff gives $reference")
