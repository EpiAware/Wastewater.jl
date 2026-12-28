# PACKAGE-OWNED — scaffold writes this once and never overwrites it.
#
# Per-backend AD gradient test items. Each backend is its own `@testitem`,
# tagged so the per-backend CI can select it with a tag filter (e.g. `julia
# test/ad/runtests.jl enzyme_reverse`). Harness wiring lives in the managed
# `setup.jl`; the SCENARIOS come from the package's own `ADFixtures`
# registry. Each backend also runs `globals.jl` in a fresh process.

@testitem "ForwardDiff gradients (marginal)" tags = [:ad, :forwarddiff] setup = [ADHelpers] begin
    test_working_backend("ForwardDiff")
end

@testitem "ReverseDiff (tape) gradients (marginal)" tags = [:ad, :reversediff] setup = [ADHelpers] begin
    test_working_backend("ReverseDiff (tape)")
end

@testitem "ReverseDiff (compiled) gradients (marginal)" tags = [:ad, :reversediff_compiled] setup = [ADHelpers] begin
    test_working_backend("ReverseDiff (compiled)")
end

@testitem "Enzyme forward gradients (marginal)" tags = [:ad, :enzyme, :enzyme_forward] setup = [ADHelpers] begin
    test_working_backend("Enzyme forward")
end

@testitem "Enzyme reverse gradients (marginal)" tags = [:ad, :enzyme, :enzyme_reverse] setup = [ADHelpers] begin
    test_working_backend("Enzyme reverse")
end

@testitem "Mooncake reverse gradients (marginal)" tags = [:ad, :mooncake, :mooncake_reverse] setup = [ADHelpers] begin
    test_working_backend("Mooncake reverse")
end

@testitem "Mooncake forward gradients (marginal)" tags = [:ad, :mooncake, :mooncake_forward] setup = [ADHelpers] begin
    test_working_backend("Mooncake forward")
end

@testsnippet FreshProcess begin
    # The script fails when the gradient differs from ForwardDiff.
    function runs_with_globals(backend)
        script = joinpath(@__DIR__, "globals.jl")
        project = Base.active_project()
        return success(
            pipeline(
                `$(Base.julia_cmd()) --project=$project $script $backend`;
                stdout, stderr
            )
        )
    end
end

@testitem "ForwardDiff with globals" tags = [:ad, :forwarddiff] setup = [FreshProcess] begin
    @test runs_with_globals("ForwardDiff")
end

@testitem "ReverseDiff (tape) with globals" tags = [:ad, :reversediff] setup = [FreshProcess] begin
    @test runs_with_globals("ReverseDiff (tape)")
end

@testitem "ReverseDiff (compiled) with globals" tags = [:ad, :reversediff_compiled] setup = [FreshProcess] begin
    @test runs_with_globals("ReverseDiff (compiled)")
end

@testitem "Enzyme forward with globals" tags = [:ad, :enzyme, :enzyme_forward] setup = [FreshProcess] begin
    @test runs_with_globals("Enzyme forward")
end

@testitem "Enzyme reverse with globals" tags = [:ad, :enzyme, :enzyme_reverse] setup = [FreshProcess] begin
    @test runs_with_globals("Enzyme reverse")
end

@testitem "Mooncake reverse with globals" tags = [:ad, :mooncake, :mooncake_reverse] setup = [FreshProcess] begin
    @test runs_with_globals("Mooncake reverse")
end

@testitem "Mooncake forward with globals" tags = [:ad, :mooncake, :mooncake_forward] setup = [FreshProcess] begin
    @test runs_with_globals("Mooncake forward")
end

@testsnippet BeyondBounds begin
    using ADFixtures, DifferentiationInterface
    using ForwardDiff, ReverseDiff, Enzyme, Mooncake

    # Prepared at good values and at the point itself, as a compiled tape has
    # to choose again when it is replayed.
    function test_beyond_bounds(name)
        backend = only(
            b.backend for b in ADFixtures.backends() if b.name == name
        )
        @testset "$(case.name)" for case in ADFixtures.bounds()
            (; score, θ, good) = case
            prep = prepare_gradient(score, backend, good)
            @test isnan(value_and_gradient(score, prep, backend, θ)[1])
            prep = prepare_gradient(score, backend, θ)
            value, found = value_and_gradient(score, prep, backend, good)
            @test value ≈ score(good)
            @test found ≈ ForwardDiff.gradient(score, good)
        end
    end
end

@testitem "ForwardDiff beyond the bounds" tags = [:ad, :forwarddiff] setup = [BeyondBounds] begin
    test_beyond_bounds("ForwardDiff")
end

@testitem "ReverseDiff (tape) beyond the bounds" tags = [:ad, :reversediff] setup = [BeyondBounds] begin
    test_beyond_bounds("ReverseDiff (tape)")
end

@testitem "ReverseDiff (compiled) beyond the bounds" tags = [:ad, :reversediff_compiled] setup = [BeyondBounds] begin
    test_beyond_bounds("ReverseDiff (compiled)")
end

@testitem "Enzyme forward beyond the bounds" tags = [:ad, :enzyme, :enzyme_forward] setup = [BeyondBounds] begin
    test_beyond_bounds("Enzyme forward")
end

@testitem "Enzyme reverse beyond the bounds" tags = [:ad, :enzyme, :enzyme_reverse] setup = [BeyondBounds] begin
    test_beyond_bounds("Enzyme reverse")
end

@testitem "Mooncake reverse beyond the bounds" tags = [:ad, :mooncake, :mooncake_reverse] setup = [BeyondBounds] begin
    test_beyond_bounds("Mooncake reverse")
end

@testitem "Mooncake forward beyond the bounds" tags = [:ad, :mooncake, :mooncake_forward] setup = [BeyondBounds] begin
    test_beyond_bounds("Mooncake forward")
end
