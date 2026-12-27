@testitem "the package loads with documentation" begin
    using Wastewater

    @test Wastewater isa Module
    @test Base.Docs.hasdoc(Wastewater, :Wastewater)
end
