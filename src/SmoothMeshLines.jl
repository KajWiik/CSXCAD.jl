# Pure-Julia port of CSXCAD/python/CSXCAD/SmoothMeshLines.py
# Original: Copyright (C) 2015,2016 Thorsten Liebig (GNU LGPL)
#
# Public API:
#   unique_lines(lines; tol=1e-7) -> sorted Vector{Float64}
#   smooth_range(start, stop, start_res, stop_res, max_res; ratio=1.5) -> Vector{Float64}
#   check_symmetry(lines) -> (sym_flag::Bool, sym_center::Float64)
#   smooth_mesh_lines(lines, max_res; ratio=1.5, check_mesh=true) -> Vector{Float64}

"""
    unique_lines(lines; tol=1e-7) -> Vector{Float64}

Return a sorted, deduplicated copy of `lines`. Two values are considered equal
when they differ by less than `tol * max(|values|)`.
"""
function unique_lines(lines::AbstractVector{<:Real}; tol::Real=1e-7)
    isempty(lines) && return Float64[]
    sv = Base.sort(Float64.(lines))
    scale = maximum(abs, sv; init=1.0)
    eps = tol * max(scale, 1.0)
    result = [sv[1]]
    for v in sv[2:end]
        if v - result[end] > eps
            push!(result, v)
        end
    end
    return result
end

"""
    smooth_range(start, stop, start_res, stop_res, max_res; ratio=1.5) -> Vector{Float64}

Fill the interval `[start, stop]` with mesh lines such that the resolution
transitions smoothly from `start_res` at `start` to `stop_res` at `stop`,
never exceeding `max_res` in the middle.

Returns a vector that includes `start` but excludes `stop` (so ranges can be
concatenated without duplicates).
"""
function smooth_range(start::Real, stop::Real,
                      start_res::Real, stop_res::Real, max_res::Real;
                      ratio::Real=1.5)
    @assert ratio > 1.0  "ratio must be > 1"
    @assert start_res > 0 && stop_res > 0 && max_res > 0
    span = stop - start
    span ≤ 0 && return Float64[Float64(start)]

    # Clamp initial resolutions to max_res
    r0 = min(start_res, max_res)
    r1 = min(stop_res,  max_res)

    # Build line list by stepping from both ends and merging in the middle
    fwd = Float64[Float64(start)]
    bwd = Float64[Float64(stop)]

    r = r0
    pos = Float64(start)
    while pos + r < stop - 1e-10
        r = min(r * ratio, max_res)
        pos += r
        push!(fwd, pos)
    end

    r = r1
    pos = Float64(stop)
    while pos - r > start + 1e-10
        r = min(r * ratio, max_res)
        pos -= r
        push!(bwd, pos)
    end

    # Choose the forward or backward sweep (whichever is shorter) and scale to fit exactly
    fwd_end = fwd[end]
    bwd_end = bwd[end]

    # Use the sweep that gets closer to the midpoint
    mid = (start + stop) / 2
    if abs(fwd_end - mid) <= abs(bwd_end - mid)
        lines = Base.sort(unique_lines(vcat(fwd, [stop])))
    else
        lines = Base.sort(unique_lines(vcat(bwd, [start])))
    end

    # Drop the last point (stop) so caller can concatenate ranges
    return lines[1:end-1]
end

"""
    check_symmetry(lines) -> (symmetric::Bool, center::Float64)

Check whether `lines` is symmetric about its midpoint.
Returns `(true, center)` if symmetric within a relative tolerance of 1e-6,
otherwise `(false, 0.0)`.
"""
function check_symmetry(lines::AbstractVector{<:Real})
    n = length(lines)
    n < 2 && return (false, 0.0)
    center = (lines[1] + lines[end]) / 2
    scale  = max(abs(lines[end] - lines[1]), 1.0)
    tol    = 1e-6 * scale
    for i in 1:n÷2
        if abs((lines[i] - center) + (lines[n+1-i] - center)) > tol
            return (false, 0.0)
        end
    end
    return (true, center)
end

"""
    smooth_mesh_lines(lines, max_res; ratio=1.5, check_mesh=true) -> Vector{Float64}

Given a (sorted) vector of "seed" mesh lines and a maximum mesh resolution
`max_res`, return a new vector of mesh lines that:
- includes all original seed lines
- fills gaps between seeds with lines spaced at most `max_res` apart
- transitions smoothly at resolution `ratio` per cell

If `check_mesh=true` (default), a warning is printed when any gap in the
result still exceeds `max_res * 1.01`.

# Example
```julia
using CSXCAD
mesh_x = smooth_mesh_lines([-10.0, 0.0, 10.0], 0.5)
```
"""
function smooth_mesh_lines(lines::AbstractVector{<:Real}, max_res::Real;
                           ratio::Real=1.5, check_mesh::Bool=true)
    @assert max_res > 0
    ulines = unique_lines(lines)
    n = length(ulines)
    n == 0 && return Float64[]
    n == 1 && return Float64[ulines[1]]

    result = Float64[]

    for i in 1:n-1
        seg = smooth_range(ulines[i], ulines[i+1],
                           max_res, max_res, max_res;
                           ratio=ratio)
        append!(result, seg)
    end
    push!(result, ulines[end])

    result = unique_lines(result)

    if check_mesh
        for i in 1:length(result)-1
            gap = result[i+1] - result[i]
            if gap > max_res * 1.01
                @warn "smooth_mesh_lines: gap $(gap) > max_res $(max_res) between " *
                      "$(result[i]) and $(result[i+1])"
            end
        end
    end

    return result
end
