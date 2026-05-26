module CSXCAD

using CxxWrap
import Libdl
using Preferences

const libname = "CSXCAD_julia"
const libpath = joinpath(@__DIR__, "..", "build", libname * "." * Libdl.dlext)

@wrapmodule(() -> libpath)

"""
    set_openems_root(path)

Persist the openEMS install prefix for this package.
The native `libCSXCAD` will be loaded from `\$path/lib` on every future
`using CSXCAD`, without needing a rebuild.

Example:
    CSXCAD.set_openems_root("/opt/openEMS")
"""
function set_openems_root(path::AbstractString)
    set_preferences!(CSXCAD, "openems_root" => path; force = true)
    @info "CSXCAD: openems_root set to \"$path\". Restart Julia to take effect."
end

# Resolution order:
#   1. LocalPreferences.toml  (set via set_openems_root)
#   2. OPENEMS_ROOT_DIR environment variable
#   3. ~/.local/openEMS
function _openems_root()
    pref = @load_preference("openems_root", nothing)
    pref !== nothing && return pref
    ev = get(ENV, "OPENEMS_ROOT_DIR", nothing)
    ev !== nothing && return ev
    return joinpath(homedir(), ".local", "openEMS")
end

function __init__()
    root = _openems_root()
    lib  = joinpath(root, "lib", "libCSXCAD")
    try
        Libdl.dlopen(lib, Libdl.RTLD_GLOBAL)
    catch e
        @warn "CSXCAD: could not pre-load libCSXCAD from \"$lib\"\n" *
              "  Set the path with: CSXCAD.set_openems_root(\"/path/to/openEMS\")" exception=e
    end
    @initcxx
end

# --- Julia-level factory helpers (auto-dereference the returned C++ pointer) ---

"""
    add_material(cs, name) -> CxxRef{CSPropMaterial}

Create a `CSPropMaterial` property named `name`, register it with `cs`, and
return a non-owning reference. The `ContinuousStructure` owns the object.
"""
function add_material(cs::ContinuousStructure, name::AbstractString)
    return _add_material_cpp(cs, name)[]
end

"""
    add_metal(cs, name) -> CxxRef{CSPropMetal}

Create a `CSPropMetal` property named `name`, register it with `cs`, and
return a non-owning reference.
"""
function add_metal(cs::ContinuousStructure, name::AbstractString)
    return _add_metal_cpp(cs, name)[]
end

"""
    add_excitation(cs, name, number=0) -> CxxRef{CSPropExcitation}

Create a `CSPropExcitation` property named `name` with excitation type
`number` (0 = soft E-field, default), register it with `cs`, and return a
non-owning reference.
"""
function add_excitation(cs::ContinuousStructure, name::AbstractString, number::Integer=0)
    return _add_excitation_cpp(cs, name, Int32(number))[]
end

"""
    add_box(cs, prop, start, stop) -> CxxRef{CSPrimBox}

Create a box primitive owned by property `prop` with corners `start=[x0,y0,z0]`
and `stop=[x1,y1,z1]`. The primitive is auto-registered with `prop`.
"""
function add_box(cs::ContinuousStructure, prop,
                 start_pt::AbstractVector{<:Real}, stop_pt::AbstractVector{<:Real})
    box = _add_box_cpp(cs, prop)[]
    set_coord(box, 0, Float64(start_pt[1]))
    set_coord(box, 1, Float64(stop_pt[1]))
    set_coord(box, 2, Float64(start_pt[2]))
    set_coord(box, 3, Float64(stop_pt[2]))
    set_coord(box, 4, Float64(start_pt[3]))
    set_coord(box, 5, Float64(stop_pt[3]))
    return box
end

"""
    add_cylinder(cs, prop, start, stop, radius) -> CxxRef{CSPrimCylinder}

Create a cylinder primitive owned by property `prop`. The cylinder axis runs
from `start=[ax,ay,az]` to `stop=[bx,by,bz]` with the given `radius`.
"""
function add_cylinder(cs::ContinuousStructure, prop,
                      start_pt::AbstractVector{<:Real}, stop_pt::AbstractVector{<:Real},
                      radius::Real)
    cyl = _add_cylinder_cpp(cs, prop)[]
    set_coord(cyl, 0, Float64(start_pt[1]))
    set_coord(cyl, 1, Float64(stop_pt[1]))
    set_coord(cyl, 2, Float64(start_pt[2]))
    set_coord(cyl, 3, Float64(stop_pt[2]))
    set_coord(cyl, 4, Float64(start_pt[3]))
    set_coord(cyl, 5, Float64(stop_pt[3]))
    set_radius(cyl, Float64(radius))
    return cyl
end

"""
    add_probe(cs, name; probe_type=0, weight=1.0, normal_dir=0, freqs=[]) -> CxxRef{CSPropProbeBox}

Create a `CSPropProbeBox` named `name` and register it with `cs`.

- `probe_type=0`: voltage probe (integrate E along axis)
- `probe_type=1`: current probe (integrate H around loop)
- `probe_type=10/11`: mode probe
- `weight`: probe weighting factor
- `normal_dir`: integration normal direction (0=x, 1=y, 2=z)
- `freqs`: vector of FD sample frequencies

Add a box to the probe: `add_box(cs, probe, start, stop)`.
"""
function add_probe(cs::ContinuousStructure, name::AbstractString;
                   probe_type::Integer=0, weight::Real=1.0,
                   normal_dir::Integer=0, freqs::AbstractVector{<:Real}=Float64[])
    p = _add_probe_cpp(cs, name, Int32(probe_type))[]
    set_weighting(p, Float64(weight))
    set_normal_dir(p, UInt32(normal_dir))
    for f in freqs
        add_fd_sample(p, Float64(f))
    end
    return p
end

"""
    add_dump(cs, name; dump_type=0, dump_mode=1, file_type=1, freqs=[]) -> CxxRef{CSPropDumpBox}

Create a `CSPropDumpBox` named `name` and register it with `cs`.

Common `dump_type` values (set by openEMS):
- 0: E-field time-domain, 1: H-field time-domain
- 2: J time-domain,  3: RCS
- 10: E-field FD, 11: H-field FD

`dump_mode`: 0=whole fields, 1=interpolated  
`file_type`: 0=CSV, 1=HDF5  

Add a box to the dump: `add_box(cs, dump, start, stop)`.
"""
function add_dump(cs::ContinuousStructure, name::AbstractString;
                  dump_type::Integer=0, dump_mode::Integer=1,
                  file_type::Integer=1, freqs::AbstractVector{<:Real}=Float64[])
    p = _add_dump_cpp(cs, name)[]
    set_dump_type(p, Int32(dump_type))
    set_dump_mode(p, Int32(dump_mode))
    set_file_type(p, Int32(file_type))
    for f in freqs
        add_fd_sample(p, Float64(f))
    end
    return p
end

"""
    add_lumped_element(cs, name; direction=2, caps=true, R=Inf, L=0.0, C=0.0) -> CxxRef{CSPropLumpedElement}

Create a `CSPropLumpedElement` named `name` and register it with `cs`.

- `direction`: 0=x, 1=y, 2=z  
- `caps`: add capacitive end caps (default `true`)  
- `R`, `L`, `C`: lumped element values (SI units)

Add a box: `add_box(cs, elem, start, stop)`.
"""
function add_lumped_element(cs::ContinuousStructure, name::AbstractString;
                            direction::Integer=2, caps::Bool=true,
                            R::Real=Inf, L::Real=0.0, C::Real=0.0)
    p = _add_lumped_element_cpp(cs, name)[]
    set_direction(p, Int32(direction))
    set_caps(p, caps)
    isfinite(R) && set_resistance(p, Float64(R))
    L != 0.0    && set_inductance(p, Float64(L))
    C != 0.0    && set_capacity(p, Float64(C))
    return p
end

include("SmoothMeshLines.jl")

export set_openems_root
export ContinuousStructure, CSRectGrid, CSProperties, CSPrimitives,
       CSPropMaterial, CSPropMetal, CSPropExcitation,
       CSPropProbeBox, CSPropDumpBox, CSPropLumpedElement,
       CSPrimBox, CSPrimCylinder,
       PropertyType, PrimitiveType, CoordinateSystem,
       # PropertyType enum values
       ANY, UNKNOWN, MATERIAL, METAL, EXCITATION, PROBEBOX, RESBOX, DUMPBOX,
       DISPERSIVEMATERIAL, LORENTZMATERIAL, DEBYEMATERIAL, DISCRETE_MATERIAL,
       LUMPED_ELEMENT, CONDUCTINGSHEET, ABSORBING_BC,
       # PrimitiveType enum values
       POINT, BOX, MULTIBOX, SPHERE, SPHERICALSHELL, CYLINDER, CYLINDRICALSHELL,
       POLYGON, LINPOLY, ROTPOLY, POLYHEDRON, CURVE, WIRE, USERDEFINED, POLYHEDRONREADER,
       # CoordinateSystem enum values
       CARTESIAN, CYLINDRICAL, UNDEFINED_CS,
       # Factory helpers
       add_material, add_metal, add_excitation, add_box, add_cylinder,
       add_probe, add_dump, add_lumped_element,
       # SmoothMeshLines
       smooth_mesh_lines, smooth_range, check_symmetry, unique_lines,
       # ContinuousStructure methods
       get_qty_properties, get_qty_primitives, get_grid, get_property, add_property,
       get_coord_input_type, set_coord_input_type, write2xml, readfromxml,
       # CSRectGrid methods
       add_disc_line, add_disc_lines, clear_lines, set_delta_unit, get_delta_unit,
       set_line, get_qty_lines, get_line, get_lines, get_sim_area, is_valid,
       get_dimension, set_mesh_type, get_mesh_type, sort, snap2line_number, increase_resolution,
       # CSProperties/CSPrimitives shared methods
       get_type, get_type_string, get_name, set_name,
       get_visibility, set_visibility,
       get_primitive,
       get_id, get_priority, set_priority, get_coordinate_system, set_coordinate_system,
       # CSPropMaterial methods
       get_epsilon, set_epsilon, get_mue, set_mue, get_sigma, set_sigma,
       # CSPropExcitation methods
       get_number, set_number, get_frequency, set_frequency, get_enabled, set_enabled,
       set_excit_type, get_excit_type, set_excitation, get_excitation,
       set_weight_function, get_weight_function, set_delay, get_delay,
       # CSPropProbeBox methods
       get_probe_type, set_probe_type, get_weighting, set_weighting,
       get_normal_dir, set_normal_dir, add_fd_sample, clear_fd_samples,
       # CSPropDumpBox methods
       get_dump_type, set_dump_type, get_dump_mode, set_dump_mode,
       get_file_type, set_file_type, get_multi_grid_level, set_multi_grid_level,
       # CSPropLumpedElement methods
       get_resistance, set_resistance, get_capacity, set_capacity,
       get_inductance, set_inductance, get_direction, set_direction, get_caps, set_caps,
       # CSPrimBox / CSPrimCylinder methods
       get_coord, set_coord, get_bound_box, get_radius, set_radius

end
