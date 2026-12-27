# Prototype: a formula and a table become priors, and a function from parameters to one value for each row.
module Formulas
using StatsModels, Tables, Distributions, ComposableTimeSeries, KernelFunctions, TransformVariables
using ComposableTimeSeries: RandomWalk, AR, HSGP, simulate, parameter_space, nnoise
const TV = TransformVariables
export effects, priors, rw, ar, gp
const HALF = truncated(Normal(0, 0.5); lower = 0)

# ---- time series terms: any block from ComposableTimeSeries.
# `block(f, n, settings...)` says which block `f(week, settings...)` stands for, over `n` steps. Nothing else is needed.
function block end
defaults(f) = (;)                 # priors to use in place of the general ones
separate(f) = ()                  # parameters that each group has its own of, as well as its own draws
for f in (:rw, :ar, :gp); @eval $f(x...) = error($("`$f` is for use in a formula")); end
block(::typeof(rw), n) = RandomWalk()
block(::typeof(ar), n, p = 1) = AR(p; stationary = true)
block(::typeof(gp), n) = HSGP(Matern32Kernel(); m = min(n, 20), n); defaults(::typeof(gp)) = (; ℓ = LogNormal(log(5), 0.5)); separate(::typeof(gp)) = (:β,)
isblock(f) = !isempty(methods(block, Tuple{typeof(f), Vararg{Any}}))
# a prior for each kind of range a block can give a parameter. Any other range is estimated on the real line and mapped by the block's own link.
prior(::TV.Identity) = Normal(); prior(::TV.TVExp) = HALF; prior(::TV.TVLogistic) = Uniform(0, 1); prior(t::TV.TVInterval) = Uniform(t.lo, t.hi)
prior(t::TV.ArrayTransformation) = fill(prior(t.inner_transformation), t.dims); prior(t::TV.TransformTuple) = map(prior, getfield(t, :inner)); prior(t::NamedTuple) = map(prior, t)
prior(t) = fill(Normal(), TV.dimension(t))
natural(::Union{TV.Identity, TV.TVExp, TV.TVLogistic, TV.TVInterval, TV.ArrayTransformation, TV.TransformTuple}, x) = x; natural(t, x) = TV.transform(t, x)
isempty_space(t) = TV.dimension(t isa NamedTuple ? as(t) : t) == 0

# How it was built: names, levels and the formula. Never needed for the values.
abstract type Part end
struct Info; name::Symbol; parts::NamedTuple; rows::Int; formula::FormulaTerm; schema::Any; end
struct Fixed <: Part; X::Matrix{Float64}; names::Vector{String}; term::Any; end
struct Groups{Z} <: Part; row::Vector{Int}; x::Z; n::Int; levels::Vector; by::Any; col::Symbol; end
struct Series{B, F} <: Part; f::F; block::B; step::Vector{Int}; series::Vector{Int}; n::Int; first::Any; unit::Any; levels::Vector; col::Symbol; by::Any; end
priors(p::Fixed) = fill(Normal(0, 1), size(p.X, 2))
priors(p::Groups) = (σ = HALF, z = fill(Normal(), p.n))
function priors(p::Series)
    space = parameter_space(p.block); S = length(p.levels); keep = Tuple(k for k in keys(space) if !isempty_space(space[k]))
    own = NamedTuple{keep}(map(k -> (x = prior(space[k]); S > 1 && k in separate(p.f) ? repeat(x, 1, S) : x), keep)); own = merge(own, defaults(p.f)); k = nnoise(p.block)
    return k == 0 ? own : merge(own, (; z = k == 1 ? (S == 1 ? fill(Normal(), p.n) : fill(Normal(), p.n, S)) : S == 1 ? fill(Normal(), k, p.n) : fill(Normal(), k, p.n, S)))
end

# ---- what is needed to work out the values, and nothing else: numbers and indices
struct FixedValues; X::Matrix{Float64}; end
struct GroupValues{W}; row::Vector{Int}; weight::W; end
struct SeriesValues{B, S, E, Many}; block::B; space::S; at::Vector{Int}; series::Int; end      # `at`: the place of each row in a steps x series matrix. E: parameters separate for each series. Many: more than one series
core(p::Fixed) = FixedValues(p.X); core(p::Groups) = GroupValues(p.row, p.x)
core(p::Series) = (s = parameter_space(p.block); SeriesValues{typeof(p.block), typeof(s), separate(p.f), length(p.levels) > 1}(p.block, s, p.step .+ p.n .* (p.series .- 1), length(p.levels)))
values_of(p::FixedValues, β) = p.X * β
draws(z, i, ::Val{false}) = z; draws(z::AbstractMatrix, i, ::Val{true}) = z[:, i]; draws(z::AbstractArray{<:Any, 3}, i, ::Val{true}) = z[:, :, i]
@generated function parameters(p::SeriesValues{B, <:NamedTuple{K}, E, M}, θ::NamedTuple{G}, i) where {B, K, E, M, G}
    get = [k in G ? (k in E ? :(draws(θ.$k, i, Val($M))) : :(natural(p.space.$k, θ.$k))) : :(Float64[]) for k in K]
    return :(NamedTuple{$K}(($(get...),)))
end
@generated one_path(p::SeriesValues{B, S, E, M}, θ::NamedTuple{G}, i) where {B, S, E, M, G} = :z in G ? :(simulate(p.block, parameters(p, θ, i), draws(θ.z, i, Val($M)))) : :(simulate(p.block, parameters(p, θ, i), nothing))
# A series is centred on its own average, so the intercept is the average level: sampling is easier than when it is the level in the first week.
const CENTRE = Ref(true)
centred(f) = CENTRE[] ? f .- sum(f) / length(f) : f
values_of(p::SeriesValues{<:Any, <:Any, <:Any, false}, θ) = centred(one_path(p, θ, 1))[p.at]
values_of(p::SeriesValues{<:Any, <:Any, <:Any, true}, θ) = centred(reduce(vcat, [one_path(p, θ, i) for i in 1:p.series]))[p.at]
struct Effects{N, C <: Tuple, L, I}; core::C; inv::L; info::I; end
Effects(name, parts, inv, rows, formula, schema) = (c = map(core, values(parts)); Effects{keys(parts), typeof(c), typeof(inv), Info}(c, inv, Info(name, parts, rows, formula, schema)))
inverse(::typeof(log)) = exp; inverse(::typeof(identity)) = identity; inverse(f) = error("no inverse known for the link `$f`")
logit(p) = log(p / (1 - p)); logistic(x) = 1 / (1 + exp(-x)); inverse(::typeof(logit)) = logistic
priors(E::Effects; given...) = (m = map(priors, E.info.parts); reduce((a, k) -> merge(a, NamedTuple{(k,)}((m[k] isa NamedTuple ? merge(m[k], given[k]) : given[k],))), keys(given); init = m))
# The sum is written out for each formula, so it is the code one would write by hand.
@generated function (E::Effects{N, C})(θ::NamedTuple) where {N, C}
    v = [Symbol(:v, i) for i in eachindex(N)]; group = [T <: GroupValues for T in C.parameters]
    set = [g ? :($(v[i]) = θ.$(N[i]).z[core[$i].row]) : :($(v[i]) = values_of(core[$i], θ.$(N[i]))) for (i, g) in enumerate(group)]
    add = [!g ? v[i] : C.parameters[i] <: GroupValues{Nothing} ? :(θ.$(N[i]).σ .* $(v[i])) : :(θ.$(N[i]).σ .* $(v[i]) .* core[$i].weight) for (i, g) in enumerate(group)]
    return quote; core = E.core; inv = E.inv; $(set...); inv.($(foldl((a, b) -> :($a .+ $b), add))); end
end

# ---- reading the formula
sym(t) = t isa Term ? t.sym : error("expected the name of a column, got `$t`")
levelsof(v) = v isa AbstractVector{<:Union{Missing, Number}} ? sort(unique(v)) : unique(v)
position(levels, v, col) = something(findfirst(isequal(v), levels), 0) |> i -> i == 0 ? throw(ArgumentError("`$v` is not a known value of `$col`; known values are $(join(levels, ", "))")) : i
stepof(v, first, unit) = Int((v - first) / unit) + 1
function series(t, d, lev)
    cols = [a.sym for a in t.args if a isa Term]; settings = [a.n for a in t.args if a isa ConstantTerm]; col = cols[1]; by = length(cols) > 1 ? cols[2] : nothing
    u = sort(unique(lev[col])); lo, hi = first(u), last(u); unit = length(u) > 1 ? minimum(diff(u)) : oneunit(lo - lo); n = stepof(hi, lo, unit)
    return place(t.f, block(t.f, n, settings...), d, n, lo, unit, by === nothing ? Any[nothing] : collect(Any, levelsof(lev[by])), col, by)
end
function place(f, b, d, n, lo, unit, levels, col, by)
    step = [stepof(x, lo, unit) for x in d[col]]; all(in(1:n), step) || throw(ArgumentError("`$col` goes past the steps it was built with"))
    return Series(f, b, step, by === nothing ? ones(Int, length(step)) : [position(levels, x, by) for x in d[by]], n, lo, unit, levels, col, by)
end
label(t) = Symbol(t.f, "_", join((string(a) for a in t.args if a isa Term), "_"))
columns(t::Term) = [t.sym]; columns(t::InteractionTerm) = reduce(vcat, map(columns, t.terms)); columns(t) = Symbol[]     # a function of a column is worked out from the raw values
function effects(f::FormulaTerm, table; levels = table)
    d = Tables.columntable(table); lev = Tables.columntable(levels); lhs = f.lhs
    lk, name = lhs isa FunctionTerm ? (lhs.f, sym(lhs.args[1])) : (identity, sym(lhs))
    rhs = f.rhs isa Tuple ? collect(Any, f.rhs) : Any[f.rhs]
    special(t) = t isa FunctionTerm && (isblock(t.f) || t.f === (|)); plain = filter(!special, rhs)
    any(t -> t isa ConstantTerm, plain) || pushfirst!(plain, ConstantTerm(1))
    lvl(c) = haskey(lev, c) ? levelsof(lev[c]) : levelsof(d[c])
    cols = unique(reduce(vcat, map(columns, plain); init = Symbol[]))
    hints = Dict{Symbol, Any}(c => DummyCoding(; levels = lvl(c)) for c in cols if !(d[c] isa AbstractVector{<:Number}))
    for (c, _) in hints; foreach(v -> position(lvl(c), v, c), unique(d[c])); end
    src = all(c -> haskey(lev, c), cols) && !isempty(cols) ? lev : d
    term = apply_schema(FormulaTerm(ConstantTerm(0), Tuple(plain)), schema(Tuple(plain), src, hints), StatisticalModel).rhs
    parts = Pair{Symbol, Any}[]; X = modelcols(term, d); M = X isa AbstractMatrix ? X : reduce(hcat, filter(!isempty, collect(X isa Tuple ? X : (X,))))
    nm = coefnames(term); size(M, 2) > 0 && push!(parts, :fixed => Fixed(Matrix{Float64}(M), nm isa String ? [nm] : vec(collect(String, nm)), term))
    for t in filter(special, rhs)
        if t.f === (|)
            c = sym(t.args[2]); L = collect(Any, lvl(c)); a = t.args[1]; x = a isa ConstantTerm ? nothing : Float64.(d[sym(a)])
            push!(parts, (a isa ConstantTerm ? c : Symbol(sym(a), "_", c)) => Groups([position(L, v, c) for v in d[c]], x, length(L), L, a, c))
        else; push!(parts, label(t) => series(t, d, haskey(lev, sym(t.args[1])) ? lev : merge(lev, d))); end
    end
    return Effects(name, (; parts...), inverse(lk), length(first(d)), f, lev)
end
again(p::Fixed, d) = (X = modelcols(p.term, d); Fixed(Matrix{Float64}(X isa AbstractMatrix ? X : reduce(hcat, X)), p.names, p.term))
again(p::Groups, d) = Groups([position(p.levels, v, p.col) for v in d[p.col]], p.x === nothing ? nothing : Float64.(d[sym(p.by)]), p.n, p.levels, p.by, p.col)
again(p::Series, d) = place(p.f, p.block, d, p.n, p.first, p.unit, p.levels, p.col, p.by)
effects(E::Effects, table) = (d = Tables.columntable(table); n = E.info; Effects(n.name, map(p -> again(p, d), n.parts), E.inv, length(first(d)), n.formula, n.schema))
function Base.show(io::IO, E::Effects)
    n = E.info; println(io, n.name, ": ", n.rows, " values")
    for (k, p) in pairs(n.parts); println(io, "  ", rpad(k, 16), p isa Fixed ? join(p.names, ", ") : p isa Groups ? "$(p.n) groups, similar to each other" : "$(p.n) steps" * (p.by === nothing ? "" : ", for each $(p.by)")); end
end
end
