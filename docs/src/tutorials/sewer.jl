# # [From infections to samples](@id sewer)
#
# A wastewater sample reflects people infected over the past days or weeks.
# This page follows a made-up outbreak from infections to the numbers a laboratory reports.
#
# ## Infections reach the sewer over several days
#
# The shedding weights say how one person's virus is spread over the days since infection.
# You supply them, and the ones here are made up.

using Wastewater, Distributions
using CairoMakie, AlgebraOfGraphics, DataFramesMeta, StableRNGs

days = 1:60
infections = [50 * exp(0.08 * min(t, 40) - 0.06 * max(t - 40, 0)) for t in days]
weights = [0.0, 0.05, 0.15, 0.2, 0.2, 0.15, 0.1, 0.08, 0.05, 0.02]
shed = shedding(0:9, weights; load_per_case = 1.0e11)

# Calling the result with infections gives the copies reaching the sewer each day.

load = shed(infections)
share(x) = x ./ maximum(x)
load_df = vcat(
    DataFrame(day = days, share = share(infections), series = "Infections"),
    DataFrame(day = days, share = share(load), series = "Copies in the sewer")
)
draw(
    data(load_df) * mapping(:day, :share, color = :series => "Series") *
        visual(Lines, linewidth = 2);
    axis = (xlabel = "Day", ylabel = "Share of the peak"),
    legend = (position = :bottom,)
)

# The load follows infections by a few days, and has a later and rounder peak.
#
# ## Flow dilutes the load
#
# Rain changes the flow, so the same load can give different concentrations.
# Dividing by the flow in litres a day gives copies per litre.

flow = [1.5e8 * (1 + 0.8 * (t % 13 == 0) + 0.15 * sin(t)) for t in days]
expected = load ./ flow
draw(
    data(DataFrame(day = days, expected = expected)) *
        mapping(:day, :expected) * visual(Lines, linewidth = 2);
    axis = (xlabel = "Day", ylabel = "Expected copies per litre")
)

# The sharp dips are wet days, and not days with fewer infections.
#
# ## The laboratory adds error and a limit
#
# `measured` gives the distribution of one sample.
# Here the error is 30%, and nothing below 100,000 copies per litre is reported.
# Samples are taken twice a week.

sampled = [t for t in days if t > 1 && t % 7 in (1, 4)]
seen = measured.(expected[sampled]; cv = 0.3, limit = 1.0e5)
samples = rand.(StableRNG(1), seen)
sample_df = DataFrame(
    day = sampled, sample = samples,
    reported = ifelse.(samples .> 1.0e5, "Reported", "Below the limit")
)
draw(
    data(DataFrame(day = days, expected = expected)) *
        mapping(:day, :expected) * visual(Lines, color = :grey) +
        data(sample_df) *
        mapping(:day, :sample, color = :reported => "Sample") *
        visual(Scatter, markersize = 12);
    axis = (xlabel = "Day", ylabel = "Copies per litre"),
    legend = (position = :bottom,)
)

# Early samples sit at the limit, which says only that the concentration was at most that.
# They still count in the score, as the probability of being at or below the limit.

sum(logpdf.(seen, samples))

# ## Scoring a model of your own
#
# Put the steps in a function that takes the data as arguments.
# This one scores steady growth over the first 40 days, for a range of growth rates.

function score(growth, samples, sampled, flow)
    infections = [50 * exp(growth * t) for t in eachindex(flow)]
    expected = shed(infections; at = sampled) ./ flow[sampled]
    return sum(logpdf.(measured.(expected; cv = 0.3, limit = 1.0e5), samples))
end

early = sampled .<= 40
rates = 0.06:0.001:0.1
scores = [
    score(r, samples[early], sampled[early], flow[1:40]) for r in rates
]
draw(
    data(DataFrame(rate = rates, score = scores .- maximum(scores))) *
        mapping(:rate, :score) * visual(Lines, linewidth = 2) +
        mapping([0.08]) * visual(VLines, linestyle = :dash);
    axis = (xlabel = "Growth rate per day", ylabel = "Score below the best")
)

# The score is highest near the growth rate used to make the data, the dashed line.
# The copies shed per person are fixed here, because they cannot be told apart from the number of infections.
#
# ## Following one person
#
# Some studies count days from symptoms and not from infection.
# Scaled to add up to 1, the weights are the distribution of the time until a copy is shed.
# They can then follow an incubation period in a tree from ComposedDistributions.

using CensoredDistributions, ComposableRecurrences, ComposedDistributions

person = sequential(
    :incubation => Gamma(4.0, 1.2),
    :sewer => DiscreteNonParametric(0:4, [0.1, 0.3, 0.3, 0.2, 0.1])
)
from_infection = Convolution(observed_distribution(person); lags = 20)

# This is a `Convolution` like the one `shedding` returns, and `gain` holds the copies per person.

one_person = from_infection([1.0; zeros(19)]; gain = 1.0e11)
draw(
    data(DataFrame(day = 0:19, copies = one_person)) *
        mapping(:day, :copies) * visual(BarPlot);
    axis = (
        xlabel = "Days since infection", ylabel = "Expected copies per person",
    )
)

# Copies arrive over a longer time than after symptoms alone, because incubation periods differ between people.
#
# ## Compartments
#
# A compartmental model needs a continuous delay, so a list of daily weights cannot be turned into compartments.
# When you have a continuous delay until a copy is shed, `lower` from LoweredDistributions gives the compartments.

using LoweredDistributions

lower(sequential(:incubation => Gamma(4.0, 1.2), :sewer => Gamma(2.0, 1.5)))

# The load each day is the number of people leaving the last compartment times the copies per person.
