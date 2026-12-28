# Compile the README's first calls when the package is precompiled, so they
# run quickly the first time.
@setup_workload begin
    load, cases = [2.0e12, 4.0e12, 6.0e12], [10, 20, 30]
    @compile_workload begin
        calibrated_load(load, cases)
        people = total_load.([10.0, 20.0], 1.0)
        sum(logpdf.(people, rand.(people)))
        logpdf(outlier_load(), rand(outlier_load()))
    end
end
