# PACKAGE-OWNED — scaffold writes this once and never overwrites it.
#
# AD-fixture registry implementing the EpiAwarePackageTools `ADRegistry`
# contract: scenarios (each with a ForwardDiff reference), a backend list,
# and broken/skip bookkeeping, consumed by the shared harness
# (`test/ad/setup.jl`). Each package log density gets one scenario here.
module ADFixtures

using ADTypes: AutoForwardDiff, AutoReverseDiff, AutoEnzyme, AutoMooncake,
    AutoMooncakeForward
using DifferentiationInterface: DifferentiationInterface
import DifferentiationInterfaceTest as DIT
import ForwardDiff, ReverseDiff, Enzyme, Mooncake
using Distributions: logpdf, truncated
using Wastewater: calibrated_load, outlier_load, total_load

export scenarios, backends, broken_scenario_names,
    backend_broken_scenarios, backend_skip_scenarios, reference_skip_scenarios,
    bounds

# ForwardDiff reference gradient for a scenario function.
function _reference(f, θ, contexts)
    return DifferentiationInterface.gradient(
        f, AutoForwardDiff(), θ, contexts...
    )
end

# A scenario with its reference, when one is asked for.
function _scenario(f, θ, contexts...; name, with_reference)
    res1 = with_reference ? _reference(f, θ, contexts) : nothing
    return DIT.Scenario{:gradient, :out}(f, θ, contexts...; name, res1)
end

# Every input is on the log scale, so that the zeroed inputs some backends
# prepare with are valid.

# The log density of loads from infections that grow steadily, in the log
# infections on day 0, their growth, the log variation between people and the
# log loads themselves, which a fit estimates too.
function _every_parameter(θ)
    loads = exp.(θ[4:end])
    infections = [exp(θ[1] + θ[2] * t) for t in eachindex(loads)]
    return sum(logpdf.(total_load.(infections, exp(θ[3])), loads))
end

# The same with the growth written as a parameter times a range. Enzyme alone
# gives 0 there with no error, and a rule in EpiAwareADTools puts it right.
function _dotted_growth(θ)
    loads = exp.(θ[4:end])
    infections = exp(θ[1]) .* exp.(θ[2] .* (1:length(loads)))
    return sum(logpdf.(total_load.(infections, exp(θ[3])), loads))
end

# One load in the log infections, the log variation and the log load.
function _one_load(θ)
    return logpdf(total_load(exp(θ[1]), exp(θ[2])), exp(θ[3]))
end

# Loads drawn from standard normals, in the log infections, the log variation
# and the normals.
function _drawn(θ)
    return sum(abs2, total_load.(exp.(θ[1:3]), exp(θ[4]), θ[5:7]))
end

# Extra loads in their log values, the log scale and the log shape.
function _outliers(θ)
    d = outlier_load(; scale = exp(θ[1]), shape = exp(θ[2]))
    return sum(logpdf.(d, exp.(θ[3:end])))
end

# The same with nothing below 0.
function _outliers_from_0(θ)
    d = truncated(
        outlier_load(; scale = exp(θ[1]), shape = exp(θ[2])); lower = 0
    )
    return logpdf(d, exp(θ[3]))
end

# The load of one person in the log loads, cases and ascertainment.
function _calibrated(θ)
    return log(
        calibrated_load(
            exp.(θ[1:2]), exp.(θ[3:6]); days = 2:2:4, lags = -1:1,
            ascertainment = exp(θ[7])
        )
    )
end

# The two laws as in a fit, where a sampler may try any value, on the natural
# scale so that values beyond the bounds can be given.
function _any_load(θ)
    return logpdf(total_load(θ[1], θ[2]; check_args = false), θ[3])
end
function _any_drawn(θ)
    return total_load(θ[1], θ[2], θ[3]; check_args = false)
end
function _any_outlier(θ)
    d = outlier_load(; scale = θ[1], shape = θ[2], check_args = false)
    return logpdf(d, θ[3])
end

@doc raw"""
    scenarios(; with_reference = false, category = :marginal)

The AD gradient scenarios. Each is a `DIT.Scenario{:gradient, :out}` whose
`res1` carries a ForwardDiff reference when `with_reference = true`.
"""
function scenarios(; with_reference::Bool = false, category::Symbol = :marginal)
    out = DIT.Scenario{:gradient, :out}[]
    category === :marginal || return out
    add(f, θ, name) = push!(out, _scenario(f, θ; name, with_reference))
    # From well below one infection to several.
    loads = log.([0.02, 0.4, 0.9, 6.0])
    θ = vcat(log(0.01), 1.6, log(0.9), loads)
    add(_every_parameter, θ, "every parameter")
    add(_dotted_growth, θ, "growth times a range of days")
    cases = (
        ("one infection in a thousand days", 1.0e-3, 1.0, 1.0e-4),
        ("half an infection", 0.5, 1.0, 0.3), ("one person", 1.0, 1.0, 0.7),
        ("people nearly alike", 20.0, 0.05, 20.1),
        ("people very different", 20.0, 3.0, 12.0),
        ("many infections", 1.0e6, 1.0, 1.001e6),
    )
    for (name, infections, cv, load) in cases
        add(_one_load, log.([infections, cv, load]), name)
    end
    extra = log.([1.0e-8, 3.0e-7, 0.4, 5_000.0])
    add(_outliers, vcat(log(2.0e-8), log(4.0), extra), "outliers")
    add(_outliers_from_0, log.([2.0e-8, 4.0, 0.4]), "outliers from 0")
    add(
        _calibrated, log.([5.0, 9.0, 10.0, 20.0, 40.0, 30.0, 0.5]),
        "calibrated load"
    )
    add(
        _drawn, [log.([0.01, 1.0, 300.0]); 0.1; -5.0; 0.4; 2.0],
        "loads drawn from standard normals"
    )
    add(_any_load, [0.5, 1.0, 0.3], "load in a fit")
    add(_any_drawn, [0.5, 1.0, 0.3], "drawn load in a fit")
    add(_any_outlier, [0.02, 4.0, 0.3], "outlier in a fit")
    return out
end

@doc raw"""
    bounds()

The parameters of each law at and beyond their bounds, as `(; name, score, θ)`,
where the score is `NaN`.
"""
function bounds()
    good = (
        (_any_load, [0.5, 1.0, 0.3]), (_any_drawn, [0.5, 1.0, 0.3]),
        (_any_outlier, [0.02, 4.0, 0.3]),
    )
    return [
        (; name = "$score at $θ", score, θ, good = first)
            for (score, first) in good for i in 1:2
            for v in (0.0, -1.0e-6, -2.5, Inf, NaN)
            for θ in (setindex!(copy(first), v, i),)
    ]
end

@doc raw"""
    backends()

The AD backends to test, as `(; name, backend)` named tuples. Seeded to match
every backend `test/ad/scenarios.jl` emits a testitem for, so a fresh package
passes its AD suite out of the box; trim to the subset the package actually
supports.
"""
function backends()
    return [
        (name = "ForwardDiff", backend = AutoForwardDiff()),
        (
            name = "ReverseDiff (tape)",
            backend = AutoReverseDiff(compile = false),
        ),
        (
            name = "ReverseDiff (compiled)",
            backend = AutoReverseDiff(compile = true),
        ),
        (name = "Enzyme forward", backend = AutoEnzyme(mode = Enzyme.Forward)),
        (name = "Enzyme reverse", backend = AutoEnzyme(mode = Enzyme.Reverse)),
        (name = "Mooncake reverse", backend = AutoMooncake(config = nothing)),
        (name = "Mooncake forward", backend = AutoMooncakeForward()),
    ]
end

@doc raw"""
Scenarios broken on every backend, as `name => reason`.

Every entry states its cause, and a scenario that starts passing fails the
suite until it is removed from here.
"""
broken_scenario_names() = Dict{String, String}()

@doc raw"""
Per-backend broken scenarios, as `backend => Dict(scenario => reason)`, for
example `Dict("Enzyme reverse" => Dict("AR" => "needs runtime activity"))`.
"""
backend_broken_scenarios() = Dict{String, Dict{String, String}}()

@doc raw"""
Per-backend scenarios too unstable to run at all, in the same shape, with the
reason each cannot run.
"""
backend_skip_scenarios() = Dict{String, Dict{String, String}}()

# Optional, so it is not defined here: define `benchmark_scenario_names()` in
# this module to return the scenario names the docs benchmark page measures,
# when the full registry makes that build too slow. The managed page reads it
# when it exists.

@doc raw"""
Scenarios whose ForwardDiff reference is not cross-checked against finite
differences (non-smooth ones), as `name => reason`.
"""
reference_skip_scenarios() = Dict{String, String}()

end # module ADFixtures
