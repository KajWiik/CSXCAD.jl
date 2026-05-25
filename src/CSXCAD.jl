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

export set_openems_root
export ContinuousStructure, CSRectGrid, CSProperties, CSPrimitives,
       CSPropMaterial, CSPropMetal, CSPropExcitation,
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
       # CSPrimBox / CSPrimCylinder methods
       get_coord, set_coord, get_bound_box, get_radius, set_radius

end
