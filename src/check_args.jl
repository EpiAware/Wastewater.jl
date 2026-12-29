# On the plain value, as ForwardDiff can count a 0 with a derivative as above 0.
_above_0(x) = primal(x) > 0 && isfinite(primal(x))

# Arrays need a dot after the function's name. The types alone decide this.
_refuse_arrays(name) = nothing
_refuse_arrays(name, number, others...) = _refuse_arrays(name, others...)
@noinline function _refuse_arrays(name, ::AbstractArray, others...)
    throw(
        ArgumentError(
            "$name takes one number for each argument. For several, put a " *
                "dot after its name, as in $name.(...)"
        )
    )
end

@noinline function _throw_outside(message)
    throw(
        ArgumentError(
            message * ". In a fit, where a sampler can try such a value, " *
                "check_args = false scores it as NaN"
        )
    )
end

# `x`, or `NaN` when it or one of the `others` is not above 0 and finite, as a
# law can give a number for some values that it does not accept. It goes in the
# shape, and the scale is then 1: a compiled tape recorded with a scale of
# `NaN` would leave out a term of the `Gamma` density when it is replayed.
_or_nan(x, others...) = _in_one_step(_choose, x, others...)
function _choose(x, others...)
    ok = _above_0(x) && all(_above_0, others)
    return ok ? float(x) : oftype(float(x), NaN)
end
_or_1(x) = _in_one_step(_choose_1, x)
_choose_1(x) = _above_0(x) ? float(x) : one(float(x))

# A compiled ReverseDiff tape would keep the choice made where it was recorded,
# so there the call is one node, which chooses again on every replay. A number
# on a tape is not held in plain bits. Every other backend differentiates the
# choice as it is.
function _in_one_step(f::F, args...) where {F}
    isbits(args) && return f(args...)
    return forward_differentiated((_, args...) -> f(args...), Normal(), args...)
end
