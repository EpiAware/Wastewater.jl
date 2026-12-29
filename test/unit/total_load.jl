@testitem "the total is the sum over people" begin
    using Distributions, StableRNGs

    rng = StableRNG(1)
    for (n, cv) in ((1, 1.0), (3, 0.5), (200, 1.5))
        d = total_load(n, cv)
        @test d isa Gamma
        @test mean(d) ≈ n
        @test std(d) ≈ cv * sqrt(n)
        person = total_load(1, cv)
        sums = [sum(rand(rng, person, n)) for _ in 1:100_000]
        for p in (0.05, 0.5, 0.95)
            @test cdf(d, quantile(sums, p)) ≈ p atol = 0.01
        end
    end
end

@testitem "part of an infection has a load too" begin
    using Distributions

    # As in a compartmental model or early in an outbreak.
    d = total_load(1.0e-3, 1.0)
    @test mean(d) ≈ 1.0e-3
    @test isfinite(logpdf(d, 1.0e-4))
    # Two halves of an infection add up to one.
    half, whole = total_load(0.5, 1.0), total_load(1.0, 1.0)
    @test shape(half) + shape(whole) / 2 ≈ shape(whole)
    @test scale(half) == scale(whole)
end

@testitem "total_load is inferred and broadcasts" begin
    using Distributions

    f(n, cv) = logpdf(total_load(n, cv), 2.0)
    g(n, cv) = logpdf(total_load(n, cv; check_args = false), 2.0)
    @test @inferred(f(3, 1)) isa Float64
    @test @inferred(g(3, 1)) === f(3, 1)
    @test @inferred(g(3.0f0, 1.0f0)) isa AbstractFloat
    ds = total_load.([0.5, 3.0], 1.0)
    @test isconcretetype(eltype(ds))
    @test sum(logpdf.(ds, 2.0)) ≈ f(0.5, 1.0) + f(3.0, 1.0)
end

@testitem "total_load says what is wrong" begin
    using Distributions

    for n in (0, -1.0, Inf, NaN)
        @test_throws "leave out the days" total_load(n, 1.0)
        @test isnan(logpdf(total_load(n, 1.0; check_args = false), 2.0))
    end
    for cv in (0, -1.0, Inf, NaN)
        @test_throws "total_load(20, 1.0)" total_load(3.0, cv)
        @test isnan(logpdf(total_load(3.0, cv; check_args = false), 2.0))
    end
end

@testitem "a load drawn from a standard normal has the same law" begin
    using Distributions

    # The exact draw is the quantile of the gamma distribution.
    normal = Normal()
    exact(n, cv, z) = quantile(total_load(n, cv), cdf(normal, z))
    zs = quantile.(normal, 0.05:0.01:0.95)
    for (n, cv, far) in ((1, 1.0, 0.03), (4, 2.0, 0.03), (1.0e3, 1.0, 1.0e-5))
        close = [abs(total_load(n, cv, z) - exact(n, cv, z)) / cv^2 for z in zs]
        @test maximum(close) < far * n / cv^2
    end
    # The mean and the standard deviation, over a fine grid of the normal.
    grid = quantile.(normal, (0.5:1:100_000) ./ 100_000)
    loads = total_load.(3, 1.0, grid)
    @test mean(loads) ≈ 3 rtol = 2.0e-3
    @test std(loads) ≈ sqrt(3) rtol = 2.0e-2
    # Above 0 and rising in `z`, however few people there are.
    for n in (1.0e-6, 0.01, 1.0)
        few = total_load.(n, 1.0, -8:0.5:8)
        @test all(>(0), few)
        @test all(>(0), diff(few))
    end
end

@testitem "a drawn load is inferred and says what is wrong" begin
    @test @inferred(total_load(3, 1, 0.5)) isa Float64
    @test @inferred(total_load(3.0f0, 1.0f0, 0.5f0)) isa Float32
    checked = total_load(3, 1.0, 0.5)
    @test total_load(3, 1.0, 0.5; check_args = false) === checked
    for x in (0, -1.0, Inf, NaN)
        @test_throws "leave out the days" total_load(x, 1.0, 0.5)
        @test_throws "total_load(20, 1.0)" total_load(3.0, x, 0.5)
        @test isnan(total_load(x, 1.0, 0.5; check_args = false))
        @test isnan(total_load(3.0, x, 0.5; check_args = false))
    end
end

@testitem "total_load says how to give several values, and cv" begin
    for check_args in (true, false), z in ((), (0.5,))
        @test_throws "total_load.(...)" total_load(
            [2.0, 3.0], 1.0, z...; check_args
        )
    end
    @test_throws "total_load.(...)" total_load(2.0, 1.0, [0.5, 1.0])
    @test_throws "total_load(20, 1.0)" total_load(20)
    @test_throws "not a keyword" total_load(20; cv = 1.0)
end
