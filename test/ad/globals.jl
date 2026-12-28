# The gradient of a log density that reads ordinary, non-const globals, for
# the backend named on the command line. `test/ad/scenarios.jl` runs it in a
# fresh process, where nothing has been compiled before.
using ADFixtures: backends
using DifferentiationInterface: gradient, AutoForwardDiff
using Distributions: logpdf
using Wastewater

infections = [0.2, 3.0, 40.0]
loads = (0.1, 4.0, 35.0)
extra = 3.0e-7

function score(θ)
    # Enzyme refuses Base's own `.*` between a fitted number and an untyped
    # global vector, so each is multiplied by itself.
    people = [total_load(θ[1] * infections[i], θ[2]) for i in 1:3]
    spike = outlier_load(; scale = θ[3], shape = θ[4])
    return logpdf(people[1], loads[1]) + logpdf(people[2], loads[2]) +
        logpdf(people[3], loads[3]) + logpdf(spike, extra)
end

θ = [1.1, 0.9, 2.0e-8, 4.0]
backend = only(b.backend for b in backends() if b.name == ARGS[1])
found = gradient(score, backend, θ)
reference = gradient(score, AutoForwardDiff(), θ)
isapprox(found, reference; rtol = 1.0e-6) ||
    error("got $found, and ForwardDiff gives $reference")
