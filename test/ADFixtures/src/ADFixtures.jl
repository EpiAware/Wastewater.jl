# PACKAGE-OWNED — scaffold writes this once and never overwrites it.
#
# AD-fixture registry implementing the EpiAwarePackageTools `ADRegistry`
# contract: scenarios (each with a ForwardDiff reference), a backend list,
# and broken/skip bookkeeping, consumed by the shared harness
# (`test/ad/setup.jl`). Each package log density gets one scenario here.
module ADFixtures

using ADTypes: AutoForwardDiff, AutoReverseDiff, AutoEnzyme, AutoMooncake,
    AutoMooncakeForward
using DifferentiationInterface: DifferentiationInterface, Constant
import DifferentiationInterfaceTest as DIT
import ForwardDiff, ReverseDiff, Enzyme, Mooncake
using CensoredDistributions: interval_censored
using Distributions: censored, logpdf, truncated
using Wastewater: measured, shedding

export scenarios, backends, broken_scenario_names,
    backend_broken_scenarios, backend_skip_scenarios, reference_skip_scenarios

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

# Concentrations from steady growth, for the parameters `θ`: the log
# infections on day 0, their growth, the log copies per person, the log
# error and the four log weights.
function _expected(θ, log_flow)
    shed = shedding(0:3, exp.(θ[5:8]); load_per_case = exp(θ[3]))
    # Enzyme returns a gradient of zero for a number times a range.
    infections = [exp(θ[1] + θ[2] * t) for t in eachindex(log_flow)]
    history = [exp(θ[1] + θ[2] * t) for t in -2:0]
    return shed(infections; history) ./ exp.(log_flow)
end

# The log density of samples with a limit, every parameter fitted at once.
function _every_parameter(θ, log_samples, log_flow, log_limit)
    seen = measured.(
        _expected(θ, log_flow); cv = exp(θ[4]), limit = exp(log_limit)
    )
    return sum(logpdf.(seen, exp.(log_samples)))
end

# The log density of one sample in the log expected amount and log error.
function _one_sample(θ, log_sample)
    return logpdf(measured(exp(θ[1]); cv = exp(θ[2])), exp(log_sample))
end

# One sample from a distribution cut off above.
function _truncated_sample(θ, log_sample, log_upper)
    d = measured(exp(θ[1]); cv = exp(θ[2]))
    return logpdf(truncated(d; upper = exp(log_upper)), exp(log_sample))
end

# One sample rounded to whole units, with a limit applied after rounding.
function _rounded_sample(θ, log_sample)
    d = interval_censored(measured(exp(θ[1]); cv = exp(θ[2])), 1.0)
    return logpdf(censored(d; lower = 2.0), exp(log_sample))
end

# The load alone, in the log weights and log copies per person.
function _load(θ, log_infections)
    shed = shedding(1:3, exp.(θ[1:3]); load_per_case = exp(θ[4]))
    return sum(log1p, shed(exp.(log_infections)))
end

# The load with the weights given as a range, in the log copies per person.
function _range_weights(θ, log_infections)
    shed = shedding(0:3, 1:4; load_per_case = exp(θ[1]))
    return sum(log1p, shed(exp.(log_infections)))
end

@doc raw"""
    scenarios(; with_reference = false, category = :marginal)

The AD gradient scenarios. Each is a `DIT.Scenario{:gradient, :out}` whose
`res1` carries a ForwardDiff reference when `with_reference = true`. Fixed
inputs, such as the samples and the flow, are numeric `Constant` contexts.
"""
function scenarios(; with_reference::Bool = false, category::Symbol = :marginal)
    out = DIT.Scenario{:gradient, :out}[]
    category === :marginal || return out
    θ = [
        log(20.0), 0.1, log(3.0), log(0.4),
        log(0.1), log(0.4), log(0.3), log(0.2),
    ]
    log_flow = log.([2.0, 2.5, 1.8, 2.1, 2.4, 2.0])
    # The first and fourth samples are at the limit.
    log_samples = log.([25.0, 31.0, 40.0, 25.0, 45.0, 60.0])
    push!(
        out,
        _scenario(
            _every_parameter, θ, Constant(log_samples), Constant(log_flow),
            Constant(log(25.0)); name = "every parameter", with_reference
        ),
        _scenario(
            _one_sample, [log(5.0), log(0.3)], Constant(log(6.0));
            name = "measured logpdf", with_reference
        ),
        _scenario(
            _truncated_sample, [log(5.0), log(0.3)], Constant(log(6.0)),
            Constant(log(9.0)); name = "truncated logpdf", with_reference
        ),
        _scenario(
            _rounded_sample, [log(5.0), log(0.3)], Constant(log(6.0));
            name = "rounded with a limit logpdf", with_reference
        ),
        _scenario(
            _load, log.([0.2, 0.5, 0.3, 2.0]),
            Constant(log.([10.0, 20.0, 40.0, 30.0]));
            name = "load", with_reference
        ),
        _scenario(
            _range_weights, [log(2.0)], Constant(log.([10.0, 20.0, 40.0]));
            name = "load with a range of weights", with_reference
        )
    )
    return out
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
