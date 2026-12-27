# Compile the README's first calls when the package is precompiled, so they
# run quickly the first time.
@setup_workload begin
    infections = [10.0, 20.0, 40.0, 60.0]
    flow = fill(1.5e8, 4)
    @compile_workload begin
        shed = shedding(0:2, [0.2, 0.5, 0.3]; load_per_case = 1.0e11)
        copies = shed(infections; history = [5.0, 5.0])
        seen = measured.(copies ./ flow; cv = 0.3, limit = 1.0e4)
        samples = rand.(seen)
        sum(logpdf.(seen, samples))
    end
end
