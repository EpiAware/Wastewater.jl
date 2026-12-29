@testitem "the load is recovered from exact data" begin
    cases = [10, 20, 40, 50, 30, 20, 10, 5]
    # Cases two days before each sample, half of them reported.
    days = [3, 5, 8]
    load = 7.0 .* cases[days .- 2] ./ 0.5
    @test calibrated_load(
        load, cases; days, lags = 2:2, ascertainment = 0.5
    ) ≈ 7
    @test calibrated_load(3.0 .* cases, cases; lags = 0:0) ≈ 3
end

@testitem "the load matches weighted least squares" begin
    using LinearAlgebra, StableRNGs

    rng = StableRNG(1)
    cases = rand(rng, 1:100, 30)
    days = 1:3:30
    load = 1.0e11 .* rand(rng, length(days)) .* cases[days]
    # One row for each sample and lag that has cases.
    rows = [
        (load[i], cases[days[i] - s], 1 / (abs(s) + 1))
            for i in eachindex(load) for s in -7:7 if 1 <= days[i] - s <= 30
    ]
    y, x, w = first.(rows), getindex.(rows, 2), last.(rows)
    slope = only((sqrt.(w) .* reshape(x, :, 1)) \ (sqrt.(w) .* y))
    @test calibrated_load(load, cases; days) ≈ slope
end

@testitem "the load is that of EpiSewer" begin
    # From `suggest_load_per_case` in EpiSewer, on the same made-up data and
    # with its rounding switched off.
    cases = [12, 15, 21, 24, 33, 41, 52, 49, 44, 38, 30, 26, 19, 14]
    load = [3.1, 5.2, 9.4, 8.7, 5.9, 3.3]
    days = [2, 4, 7, 9, 11, 14]
    episewer = 0.180416511522374
    @test calibrated_load(load, cases; days) ≈ episewer rtol = 1.0e-12
end

@testitem "lags beyond the cases are left out" begin
    cases = [10, 20, 40]
    load = 2.0 .* cases
    # Only the lag of 0 reaches any cases for a single day.
    @test calibrated_load([20.0], [10]; lags = -7:7) ≈ 2
    # Days with no cases do count.
    padded = [zeros(Int, 9); cases; zeros(Int, 9)]
    @test calibrated_load(load, padded; days = 10:12) ≈
        calibrated_load(load, cases)
    @test calibrated_load([load; 6.0], [cases; 0]; lags = 0:1) <
        calibrated_load(load, cases; lags = 0:1)
end

@testitem "calibrated_load is inferred" begin
    @test @inferred(calibrated_load([20, 30], [10, 15])) isa Float64
end

@testitem "calibrated_load says what is wrong" begin
    using Dates

    load, cases = [20.0, 30.0], [10, 15, 12]
    @test_throws DimensionMismatch calibrated_load(load, cases; days = 1:3)
    @test_throws DimensionMismatch calibrated_load(
        load, cases; lags = 0:1, weights = [1.0]
    )
    @test_throws "load must be" calibrated_load([20.0, NaN], cases)
    @test_throws "cases must be" calibrated_load(load, [10, -1, 3])
    @test_throws "weights must be" calibrated_load(
        load, cases; lags = 0:1, weights = [1.0, -1.0]
    )
    for ascertainment in (0, 1.2, NaN)
        @test_throws "0.5 for half" calibrated_load(load, cases; ascertainment)
    end
    for gap in (missing, NaN)
        @test_throws "calibrated_load(load[days], cases; days)" begin
            calibrated_load([20.0, gap], cases)
        end
        @test_throws "0 when there were none" calibrated_load(
            load, [10, gap, 3]
        )
    end
    @test_throws "first_date" calibrated_load(
        load, cases; days = Date(2025, 1, 1) .+ Day.(0:1)
    )
    @test_throws "no cases within" calibrated_load(load, zeros(3))
    @test_throws "no cases within" calibrated_load(load, cases; days = 40:41)
    @test isnan(calibrated_load(load, zeros(3); check_args = false))
end

@testitem "days with no sample are left out by their position" begin
    using Dates

    cases = [10, 20, 40, 50, 30]
    daily = [missing, 60.0, missing, 150.0, missing]
    days = findall(!ismissing, daily)
    load = calibrated_load(daily[days], cases; days, lags = 0:0)
    @test load === 3.0
    # The same from dates, as the docstring says.
    first_date = Date(2025, 1, 1)
    date = first_date .+ Day.([1, 3])
    @test Dates.value.(date .- first_date) .+ 1 == days
end
