@testitem "measured is a Gamma with the mean and error given" begin
    using Distributions, QuadGK

    # The Gamma density written out, with shape 1 / cv^2.
    k = 1 / 0.3^2
    θ = 50.0 / k
    logγ = quadgk(x -> x^(k - 1) * exp(-x), 0, 40, Inf)[1] |> log
    density(x) = (k - 1) * log(x) - x / θ - logγ - k * log(θ)
    d = measured(50.0; cv = 0.3)
    @test mean(d) ≈ 50
    @test std(d) ≈ 15
    for x in (5.0, 40.0, 50.0, 120.0)
        @test logpdf(d, x) ≈ density(x) rtol = 1.0e-6
    end

    # At the limit, the probability of anything below it.
    seen = measured(50.0; cv = 0.3, limit = 40.0)
    below = quadgk(x -> exp(density(x)), 0, 40)[1]
    @test logpdf(seen, 40.0) ≈ log(below) rtol = 1.0e-6
    @test logpdf(seen, 60.0) ≈ density(60.0) rtol = 1.0e-6
    @test logpdf(seen, 39.0) == -Inf
    @test logpdf(d, -1.0) == -Inf
end

@testitem "samples below the limit come back as the limit" begin
    using Distributions, StableRNGs

    seen = measured(50.0; cv = 0.3, limit = 40.0)
    xs = rand(StableRNG(1), seen, 100_000)
    @test minimum(xs) == 40
    @test isapprox(mean(==(40), xs), exp(logpdf(seen, 40.0)); atol = 0.005)
end

@testitem "measured works with truncation and interval censoring" begin
    using CensoredDistributions, Distributions

    d = measured(50.0; cv = 0.3)
    cut = truncated(d; upper = 60.0)
    @test logpdf(cut, 50.0) ≈ logpdf(d, 50.0) - logcdf(d, 60.0)
    @test logpdf(cut, 61.0) == -Inf
    seen = measured(50.0; cv = 0.3, limit = 40.0)
    @test logpdf(truncated(seen; upper = 60.0), 50.0) ≈ logpdf(cut, 50.0)

    # Rounded down to whole tens, then reported with a limit.
    rounded = censored(interval_censored(d, 10.0); lower = 40.0)
    @test exp(logpdf(rounded, 50.0)) ≈ cdf(d, 60.0) - cdf(d, 50.0)
end

@testitem "measured is inferred and broadcasts" begin
    using Distributions

    f(x) = logpdf(measured(x; cv = 0.3, limit = 1.0), 2.0)
    g(x) = logpdf(measured(x; cv = 0.3), 2.0)
    @test @inferred(f(3.0)) isa Float64
    @test @inferred(g(3.0)) isa Float64
    seen = measured.([2.0, 3.0]; cv = 0.3, limit = 1.0)
    @test isconcretetype(eltype(seen))
    @test sum(logpdf.(seen, 2.0)) ≈ f(2.0) + f(3.0)
end

@testitem "measured says what is wrong" begin
    @test_throws "history" measured(0.0; cv = 0.3)
    @test_throws "history" measured(NaN; cv = 0.3)
    @test_throws "cv = 0.3" measured(10.0; cv = 0.0)
    @test_throws UndefKeywordError measured(10.0)
end
