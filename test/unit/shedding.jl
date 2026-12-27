@testitem "the load matches a sum written by hand" begin
    days, weights = 0:5, [0.1, 0.25, 0.25, 0.2, 0.1, 0.1]
    infections = [50 * exp(0.08 * t) for t in 1:20]
    history = [40.0, 45.0, 48.0]
    shed = shedding(days, weights; load_per_case = 1.0e11)
    seen = shed(infections; history)
    past = [history; infections]
    by_hand = map(1:20) do t
        total = 0.0
        for (d, w) in zip(days, weights)
            i = t + 3 - d
            i >= 1 && (total += 1.0e11 * w * past[i])
        end
        total
    end
    @test seen ≈ by_hand rtol = 1.0e-12
end

@testitem "weights on any scale give the load per person" begin
    # One infection sheds `load_per_case` copies in total.
    for (days, weights) in ((0:3, [1, 4, 3, 2]), (2:4, [0.2, 0.9, 0.4]))
        shed = shedding(days, weights; load_per_case = 7.0)
        load = shed([1.0; zeros(9)])
        @test sum(load) ≈ 7
        @test load[days .+ 1] ≈ 7 .* weights ./ sum(weights)
        @test all(iszero, load[1:first(days)])
    end
end

@testitem "days can be a column of a table" begin
    shed = shedding([0, 1, 2], [0.2, 0.5, 0.3]; load_per_case = 2.0)
    range = shedding(0:2, [0.2, 0.5, 0.3]; load_per_case = 2.0)
    @test shed([1.0, 2.0, 3.0]) == range([1.0, 2.0, 3.0])
end

@testitem "the load is a Convolution" begin
    using ComposableRecurrences: Convolution

    shed = shedding(0:2, [0.2, 0.5, 0.3]; load_per_case = 1.0e9)
    @test shed isa Convolution
    infections, flow = [10.0, 20.0, 40.0, 30.0], [2.0, 2.5, 1.8, 2.1]
    expected = shed(infections) ./ flow
    @test shed(infections; gain = 1 ./ flow) ≈ expected
    @test shed(infections; at = [1, 4]) ./ flow[[1, 4]] ≈ expected[[1, 4]]
    @test sprint(show, MIME"text/plain"(), shed) == "Convolution(3 lags)"
end

@testitem "shedding is inferred" begin
    f(w) = shedding(0:2, w; load_per_case = 1.0e9)([1.0, 2.0, 3.0])
    @test @inferred(f([0.2, 0.5, 0.3])) isa Vector{Float64}
end

@testitem "shedding says what is wrong" begin
    build(days, weights) = shedding(days, weights; load_per_case = 1.0)
    @test_throws DimensionMismatch build(0:2, [0.5, 0.5])
    @test_throws "day of infection" build(-1:1, [0.2, 0.5, 0.3])
    @test_throws "weight of 0" build([0, 2, 3], [0.2, 0.5, 0.3])
    @test_throws "negative" build(0:1, [0.5, -0.5])
    @test_throws "negative or NaN" build(0:1, [0.5, NaN])
    @test_throws "more than 0" build(0:1, [0.0, 0.0])
    @test_throws "at least one day" build(0:-1, Float64[])
    @test_throws UndefKeywordError shedding(0:1, [0.5, 0.5])
end

@testitem "a tree for one person gives the same load" begin
    using ComposableRecurrences: Convolution
    using CensoredDistributions: CensoredDistributions
    using ComposedDistributions: observed_distribution, sequential
    using Distributions, StableRNGs

    # Days counted from symptoms, after an incubation period. Each copy
    # follows one path through the tree, so sampled paths give the kernel.
    incubation = Gamma(4.0, 0.8)
    weights = DiscreteNonParametric(0:3, [0.1, 0.4, 0.3, 0.2])
    person = sequential(:incubation => incubation, :sewer => weights)
    shed = Convolution(observed_distribution(person); lags = 15)
    load = shed([1.0; zeros(14)]; gain = 5.0)

    rng = StableRNG(1)
    n = 200_000
    counts = zeros(15)
    for _ in 1:n
        t = rand(rng) + rand(rng, incubation) + rand(rng, weights)
        day = floor(Int, t) + 1
        day <= 15 && (counts[day] += 5 / n)
    end
    @test maximum(abs, load .- counts) < 0.02
end
