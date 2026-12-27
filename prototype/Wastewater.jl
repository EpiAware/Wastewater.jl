module Wastewater
using ComposableRecurrences, ReparameterisedDistributions, Distributions
export Shedding, load, dilute, measured, variable_load
struct Shedding{C, L}; op::C; load_per_case::L; end
from_day_0(days, w) = (length(days) == length(w) || throw(ArgumentError("$(length(days)) days but $(length(w)) weights")); first(days) >= 0 || throw(ArgumentError("days start at 0, the day of infection")); [d in days ? float(w[findfirst(==(d), days)]) : 0.0 for d in 0:last(days)])
Shedding(days, weights; load_per_case) = (w = from_day_0(days, weights); op = Convolution(w ./ sum(w)); Shedding{typeof(op), typeof(load_per_case)}(op, load_per_case))
load(s::Shedding, infections; kw...) = s.load_per_case .* s.op(infections; kw...)
dilute(load, flow) = load ./ flow
measured(c; cv, limit = nothing) = (d = reparameterise(Gamma; mean = c, sd = cv * c); limit === nothing ? d : censored(d; lower = limit))
Base.broadcastable(s::Shedding) = Ref(s)
variable_load(s::Shedding, load; cv) = (n = load / s.load_per_case; reparameterise(Gamma; mean = load, sd = cv * load / sqrt(n)))
end
