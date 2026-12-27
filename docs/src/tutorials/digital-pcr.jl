# # [Measured by digital PCR](@id digital-pcr)
#
# A digital PCR machine splits a sample into thousands of tiny partitions, and reports how many held any virus.
# This page follows a made-up outbreak from infections to that count.
# It uses `shedding` from this package and `digital_pcr` from PolymeraseChainReaction.
#
# ## From infections to the sewer
#
# You supply the shedding weights, for example from a published study.
# The ones here are made up.

using Wastewater, PolymeraseChainReaction, Distributions
using CairoMakie, AlgebraOfGraphics, DataFramesMeta, StableRNGs

days = 1:60
infections = [50 * exp(0.08 * min(t, 40) - 0.06 * max(t - 40, 0)) for t in days]
weights = [0.0, 0.05, 0.15, 0.2, 0.2, 0.15, 0.1, 0.08, 0.05, 0.02]
shed = shedding(0:9, weights; load_per_case = 1.0e11)
flow = 1.5e8                          # litres a day
in_sewage = shed(infections) ./ flow  # copies per litre
extrema(in_sewage[2:end])

# ## From the sewer to the machine
#
# The laboratory takes a small volume of sewage and concentrates the virus in it.
# `digital_pcr` needs the copies in each microlitre of the reaction, so work out how much one copy per litre of sewage becomes.

sewage = 0.04           # litres of sewage processed
recovered = 0.5         # share of the copies that survive processing
extract = 80.0          # microlitres of extract they end up in
in_reaction = 0.25      # share of the reaction that is extract
per_litre = sewage * recovered / extract * in_reaction

# These four numbers come from the laboratory's own procedure.
# Multiplying by them gives the reaction, and `digital_pcr` gives the count.

partitions = 20_000
volume = 0.00085        # microlitres in each partition
positives = digital_pcr.(in_sewage .* per_litre; partitions, volume)
count_df = DataFrame(
    day = days, middle = mean.(positives),
    low = quantile.(positives, 0.05), high = quantile.(positives, 0.95)
)
draw(
    data(count_df) * mapping(:day, :low, :high) * visual(Band, alpha = 0.3) +
        data(count_df) * mapping(:day, :middle) * visual(Lines, linewidth = 2);
    axis = (xlabel = "Day", ylabel = "Positive partitions")
)

# The band holds 90% of counts for a known concentration.
# It is wide compared with the count early on, when only a few copies reach the machine.
#
# ## Samples differ by more than the count
#
# Two samples of the same sewage do not hold the same amount of virus.
# `digital_pcr` covers the chance in the count alone, and `measured` can stand for the rest.
# Drawing the concentration first and the count second gives made-up data with both.

rng = StableRNG(1)
sampled = 4:4:60
amounts = rand.(rng, measured.(in_sewage[sampled]; cv = 0.3))
counts = rand.(rng, digital_pcr.(amounts .* per_litre; partitions, volume))
draw(
    data(count_df) * mapping(:day, :low, :high) * visual(Band, alpha = 0.3) +
        data(DataFrame(day = sampled, count = counts)) *
        mapping(:day, :count) * visual(Scatter, markersize = 12);
    axis = (xlabel = "Day", ylabel = "Positive partitions")
)

# Most counts near the peak fall outside the band, because a 30% difference between samples is larger than the chance in the count.
# A model that leaves out the first kind of error would be too sure of its answer.
#
# ## Scoring a model of your own
#
# In a fitted model the amount in each sample is estimated along with everything else.
# The score then has two parts, one for the amounts and one for the counts.

function score(growth, amounts, counts, sampled)
    infections = [50 * exp(growth * t) for t in 1:maximum(sampled)]
    expected = shed(infections; at = sampled) ./ flow
    reaction = amounts .* per_litre
    return sum(logpdf.(measured.(expected; cv = 0.3), amounts)) +
        sum(logpdf.(digital_pcr.(reaction; partitions, volume), counts))
end

early = sampled .<= 40
round.(
    score.(
        (0.08, 0.06), Ref(amounts[early]), Ref(counts[early]),
        Ref(sampled[early])
    ); digits = 1
)

# The growth rate that made the data, 0.08 a day, scores higher than 0.06.
