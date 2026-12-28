@testitem "an outlier is rare and very large" begin
    using Distributions

    d = outlier_load()
    @test d === GeneralizedExtremeValue(0.0, 2.0e-8, 4.0)
    # The distribution function written out.
    F(x) = exp(-(1 + 4x / 2.0e-8)^(-1 / 4))
    for x in (1.0e-8, 0.4, 5_000.0)
        @test cdf(d, x) ≈ F(x)
    end
    @test quantile(d, 0.99) < 1
    @test minimum(d) ≈ -5.0e-9
    @test minimum(truncated(d; lower = 0)) == 0
end

@testitem "outlier_load is inferred" begin
    using Distributions

    f(scale, shape) = logpdf(outlier_load(; scale, shape), 2.0)
    g(scale, shape) = logpdf(
        outlier_load(; scale, shape, check_args = false), 2.0
    )
    @test @inferred(f(0.1, 4)) isa Float64
    @test @inferred(g(0.1, 4)) === f(0.1, 4)
    @test @inferred(outlier_load()) isa GeneralizedExtremeValue{Float64}
end

@testitem "outlier_load says what is wrong" begin
    using Distributions

    for x in (0, -1.0, Inf, NaN), settings in ((; scale = x), (; shape = x))
        @test_throws "outlier_load(scale" outlier_load(; settings...)
        d = outlier_load(; settings..., check_args = false)
        @test isnan(logpdf(d, 2.0))
    end
end
