include("model.jl"); t0 = time()
chain = Wren.nuts(Xoshiro(1), to_wren(template, kept; loglik = score), 300, 1; adtype = Wren.AutoForwardDiff(), progress = false, initial_stepsize = 0.01); println("s ", round(time() - t0))
fits = from_inference(template, chain; each = true); X = reduce(hcat, [[rand(Xoshiro(7i + t), measured(x; m.cv)) for (t, x) in enumerate(concentration(m))] for (i, m) in enumerate(fits)])
held(ix) = mean(quantile(X[t, :], 0.05) <= all_[t] <= quantile(X[t, :], 0.95) for t in ix); out = [t for t in eachindex(all_) if ismissing(kept[t]) && !ismissing(all_[t])]; println("held back held ", held(out), " of ", length(out), " used ", held([t for t in eachindex(kept) if !ismissing(kept[t])]))
R = reduce(hcat, [softplus.(m.level)[(lead + 1):end] for m in fits]); for t in (1, 30, 60, 90, 120); println(date[t], " R ", round.(quantile(R[t, :], (0.05, 0.5, 0.95)); digits = 2), " infections ", round.(Int, quantile([infections(m)[lead + t] for m in fits], (0.05, 0.5, 0.95)))); end
println("cv ", quantile([m.cv for m in fits], (0.05, 0.5, 0.95)), " extra ", quantile([m.extra for m in fits], (0.05, 0.5, 0.95)))
