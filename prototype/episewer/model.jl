# EpiSewer's main model from low level packages. Reference only: see README.md
include("Formulas.jl"); include("parts.jl")
using .Formulas, StatsModels, Wren, ForwardDiff, Random, Statistics
using DistributionsInference: to_wren, from_inference
# the effects of a formula, as something DistributionsInference can fit
flatp(nt, at = "") = reduce(vcat, [nt[k] isa NamedTuple ? flatp(nt[k], at * string(k) * ".") : [(at * string(k)) => nt[k]] for k in keys(nt)])
const EF = typeof(effects(@formula(log(R) ~ 1 + age), (; age = [:a, :b]))).name.wrapper
DI.parameter_rows(e::EF) = [p isa AbstractArray ? (name = Symbol(n), value = float.(mean.(p)), prior = product_distribution(p), support = (minimum(first(p)), maximum(first(p)))) : (name = Symbol(n), value = float(mean(p)), prior = p, support = (minimum(p), maximum(p))) for (n, p) in flatp(priors(e))]
take(p::NamedTuple, x, i) = map(q -> take(q, x, i), p); take(p::AbstractArray, x, i) = (r = x[(i[] + 1):(i[] + length(p))]; i[] += length(p); r); take(p, x, i) = (i[] += 1; x[i[]])
DI.reconstruct_rows(e::EF, x::AbstractVector) = e(take(priors(e), x, Ref(0)))
using Wastewater, ComposableRecurrences, CensoredDistributions, ConvolvedDistributions, ReparameterisedDistributions, Dates; using ComposableRecurrences: Transform, TimeVarying, delay_masses
rd(f) = [split(l, ",") for l in readlines(joinpath(ENV["EPISEWER_DATA"], "$f.csv"))[2:end]]
date = [Date(x[1]) for x in rd("measurements")]; all_ = [x[2] == "NA" ? missing : parse(Float64, x[2]) for x in rd("measurements")]; flow = [parse(Float64, x[2]) for x in rd("flows")]
kept = [dayofweek(d) in (1, 4) ? c : missing for (d, c) in zip(date, all_)]; println(length(date), " days, used ", count(!ismissing, kept), " held back ", count(!ismissing, all_) - count(!ismissing, kept))
# --- what you supply
byday(d, last) = (x = pdf.(Ref(double_interval_censored(d, Uniform(0, 1); upper = last + 1, interval = 1)), 0:last); x ./ sum(x))
gt = byday(Gamma(((3.0 - 1) / 2.4)^2, 2.4^2 / 2.0), 10); weights = byday(convolved(Gamma(8.5, 0.4), Gamma(0.929639, 7.241397)), 40)
shed = shedding(0:40, weights; load_per_case = 1.1e11)
# --- the model
lead = 40; n = lead + length(date); day = 1:n
softplus(x) = log1p(exp(4x)) / 4
# more spread than chance alone when few are infected: a log normal with mean ι
softcap(x, cap = 0.5, k = 10) = cap - log1p(exp(k * (cap - x))) / k
noisy(ι, θ) = (cv = softcap(sqrt(1 / ι + θ.extra^2)); v = log1p(cv^2); exp(log(ι) - v / 2 + θ.z * sqrt(v)))
template = (
    level = with_priors(effects(@formula(level ~ 1 + gp(day)), (; day)); fixed = product_distribution([Normal(1.0, 0.1)])),
    start = with_priors(effects(@formula(log(start) ~ 1 + rw(day)), (; day = 1:11)); fixed = product_distribution([Normal(log(817), log(10) / 2)])),
    extra = uncertain(0.05; value = truncated(Normal(0, 0.05); lower = 0)),
    z = [(name = :z, value = zeros(n), prior = product_distribution(fill(Normal(), n)), support = (-Inf, Inf))],
    cv = uncertain(0.3; value = truncated(Normal(0, 1); lower = 0)),
)
function infections(m)
    noise = Transform(noisy, (; m.extra, z = TimeVarying(only(m.z).value)))
    return Recurrence(gt; modifiers = (noise,))(softplus.(m.level); history = m.start)
end
concentration(m) = shed(infections(m); history = m.start)[(lead + 1):end] ./ flow
function score(m, seen)
    x = concentration(m); all(v -> 1e-6 < v < 1e9, x) && isfinite(m.cv) && 1e-4 < m.cv < 1e3 || return oftype(sum(x), -Inf)
    return sum(logpdf(measured(x[t]; m.cv), seen[t]) for t in eachindex(x) if !ismissing(seen[t]))
end
