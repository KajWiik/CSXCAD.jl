#include <jlcxx/jlcxx.hpp>
#include <jlcxx/stl.hpp>
#include <jlcxx/tuple.hpp>
#include "ContinuousStructure.h"
#include "CSRectGrid.h"
#include "CSProperties.h"
#include "CSPropMaterial.h"
#include "CSPropMetal.h"
#include "CSPropExcitation.h"
#include "CSPrimitives.h"
#include "CSPrimBox.h"
#include "CSPrimCylinder.h"

// SuperType specializations must be declared before JLCXX_MODULE so CxxWrap
// can generate the upcast glue needed to call base-class methods on derived refs.
namespace jlcxx {
    template<> struct SuperType<CSPropMaterial>   { typedef CSProperties type; };
    template<> struct SuperType<CSPropMetal>      { typedef CSProperties type; };
    template<> struct SuperType<CSPropExcitation> { typedef CSProperties type; };
    template<> struct SuperType<CSPrimBox>        { typedef CSPrimitives type; };
    template<> struct SuperType<CSPrimCylinder>   { typedef CSPrimitives type; };
}

JLCXX_MODULE define_julia_module(jlcxx::Module& mod)
{
    // --- Enums ---
    mod.add_enum<CSProperties::PropertyType, int>("PropertyType",
        std::vector<const char*>{"ANY", "UNKNOWN", "MATERIAL", "METAL", "EXCITATION",
            "PROBEBOX", "RESBOX", "DUMPBOX", "DISPERSIVEMATERIAL", "LORENTZMATERIAL",
            "DEBYEMATERIAL", "DISCRETE_MATERIAL", "LUMPED_ELEMENT", "CONDUCTINGSHEET",
            "ABSORBING_BC"},
        std::vector<int>{
            (int)CSProperties::ANY, (int)CSProperties::UNKNOWN, (int)CSProperties::MATERIAL,
            (int)CSProperties::METAL, (int)CSProperties::EXCITATION, (int)CSProperties::PROBEBOX,
            (int)CSProperties::RESBOX, (int)CSProperties::DUMPBOX, (int)CSProperties::DISPERSIVEMATERIAL,
            (int)CSProperties::LORENTZMATERIAL, (int)CSProperties::DEBYEMATERIAL,
            (int)CSProperties::DISCRETE_MATERIAL, (int)CSProperties::LUMPED_ELEMENT,
            (int)CSProperties::CONDUCTINGSHEET, (int)CSProperties::ABSORBING_BC});

    mod.add_enum<CSPrimitives::PrimitiveType, int>("PrimitiveType",
        std::vector<const char*>{"POINT", "BOX", "MULTIBOX", "SPHERE", "SPHERICALSHELL",
            "CYLINDER", "CYLINDRICALSHELL", "POLYGON", "LINPOLY", "ROTPOLY",
            "POLYHEDRON", "CURVE", "WIRE", "USERDEFINED", "POLYHEDRONREADER"},
        std::vector<int>{
            (int)CSPrimitives::POINT, (int)CSPrimitives::BOX, (int)CSPrimitives::MULTIBOX,
            (int)CSPrimitives::SPHERE, (int)CSPrimitives::SPHERICALSHELL, (int)CSPrimitives::CYLINDER,
            (int)CSPrimitives::CYLINDRICALSHELL, (int)CSPrimitives::POLYGON, (int)CSPrimitives::LINPOLY,
            (int)CSPrimitives::ROTPOLY, (int)CSPrimitives::POLYHEDRON, (int)CSPrimitives::CURVE,
            (int)CSPrimitives::WIRE, (int)CSPrimitives::USERDEFINED, (int)CSPrimitives::POLYHEDRONREADER});

    mod.add_enum<CoordinateSystem, int>("CoordinateSystem",
        std::vector<const char*>{"CARTESIAN", "CYLINDRICAL", "UNDEFINED_CS"},
        std::vector<int>{(int)CARTESIAN, (int)CYLINDRICAL, (int)UNDEFINED_CS});

    // --- CSRectGrid (no cross-type dependencies) ---
    mod.add_type<CSRectGrid>("CSRectGrid")
        .constructor<>()
        .method("add_disc_line", &CSRectGrid::AddDiscLine)
        .method("add_disc_lines", [](CSRectGrid& grid, int direct, const std::vector<double>& vals, const std::string& distFunc) -> std::string {
            return grid.AddDiscLines(direct, static_cast<int>(vals.size()), const_cast<double*>(vals.data()), distFunc);
        })
        .method("clear", &CSRectGrid::clear)
        .method("clear_lines", &CSRectGrid::ClearLines)
        .method("set_delta_unit", &CSRectGrid::SetDeltaUnit)
        .method("get_delta_unit", &CSRectGrid::GetDeltaUnit)
        .method("set_line", &CSRectGrid::SetLine)
        .method("get_qty_lines", &CSRectGrid::GetQtyLines)
        .method("get_line", &CSRectGrid::GetLine)
        .method("get_lines", [](CSRectGrid& grid, int direct, bool sorted) -> std::vector<double> {
            unsigned int qty = 0;
            double* lines = grid.GetLines(direct, nullptr, qty, sorted);
            std::vector<double> result(lines, lines + qty);
            delete[] lines;
            return result;
        })
        .method("get_dimension", &CSRectGrid::GetDimension)
        .method("set_mesh_type", &CSRectGrid::SetMeshType)
        .method("get_mesh_type", &CSRectGrid::GetMeshType)
        .method("increase_resolution", &CSRectGrid::IncreaseResolution)
        .method("sort", &CSRectGrid::Sort)
        .method("snap2line_number", [](CSRectGrid& grid, int ny, double value) {
            bool inside = false;
            unsigned int idx = grid.Snap2LineNumber(ny, value, inside);
            return std::make_tuple(idx, inside);
        })
        .method("get_sim_area", [](CSRectGrid& grid) -> std::vector<double> {
            double* area = grid.GetSimArea();
            std::vector<double> result(area, area + 6);
            delete[] area;
            return result;
        })
        .method("is_valid", &CSRectGrid::isValid);

    // --- Stage 1: Register CSProperties and CSPrimitives type shells (no cross-references yet) ---
    auto csPropertiesType = mod.add_type<CSProperties>("CSProperties");
    auto csPrimitivesType = mod.add_type<CSPrimitives>("CSPrimitives");

    // --- Stage 2: Add methods to CSProperties (CSPrimitives is now registered) ---
    csPropertiesType
        .method("get_type", &CSProperties::GetType)
        .method("get_type_string", &CSProperties::GetTypeString)
        .method("get_name", &CSProperties::GetName)
        .method("set_name", &CSProperties::SetName)
        .method("exist_attribute", &CSProperties::ExistAttribute)
        .method("get_attribute_value", &CSProperties::GetAttributeValue)
        .method("set_attribute_value", &CSProperties::SetAttributeValue)
        .method("remove_attribute", &CSProperties::RemoveAttribute)
        .method("get_visibility", &CSProperties::GetVisibility)
        .method("set_visibility", &CSProperties::SetVisibility)
        .method("get_qty_primitives", &CSProperties::GetQtyPrimitives)
        .method("get_primitive", &CSProperties::GetPrimitive);

    // --- Stage 3: Add methods to CSPrimitives (CSProperties is now registered) ---
    csPrimitivesType
        .method("get_id", &CSPrimitives::GetID)
        .method("get_type", &CSPrimitives::GetType)
        .method("get_type_name", &CSPrimitives::GetTypeName)
        .method("get_property", &CSPrimitives::GetProperty)
        .method("set_priority", &CSPrimitives::SetPriority)
        .method("get_priority", &CSPrimitives::GetPriority)
        .method("get_dimension", &CSPrimitives::GetDimension)
        .method("is_inside", [](CSPrimitives& prim, const std::vector<double>& coord, double tol) {
            return prim.IsInside(coord.data(), tol);
        })
        .method("set_coordinate_system", &CSPrimitives::SetCoordinateSystem)
        .method("get_coordinate_system", &CSPrimitives::GetCoordinateSystem);

    // --- CSProperties subclasses ---
    mod.add_type<CSPropMaterial>("CSPropMaterial", jlcxx::julia_base_type<CSProperties>())
        .method("get_epsilon", &CSPropMaterial::GetEpsilon)
        .method("set_epsilon", static_cast<void(CSPropMaterial::*)(double,int)>(&CSPropMaterial::SetEpsilon))
        .method("get_mue", &CSPropMaterial::GetMue)
        .method("set_mue", static_cast<void(CSPropMaterial::*)(double,int)>(&CSPropMaterial::SetMue))
        .method("get_sigma", &CSPropMaterial::GetSigma)
        .method("set_sigma", static_cast<void(CSPropMaterial::*)(double,int)>(&CSPropMaterial::SetSigma));

    mod.add_type<CSPropMetal>("CSPropMetal", jlcxx::julia_base_type<CSProperties>());

    mod.add_type<CSPropExcitation>("CSPropExcitation", jlcxx::julia_base_type<CSProperties>())
        .method("set_number", &CSPropExcitation::SetNumber)
        .method("get_number", &CSPropExcitation::GetNumber)
        .method("set_frequency", static_cast<void(CSPropExcitation::*)(double)>(&CSPropExcitation::SetFrequency))
        .method("get_frequency", &CSPropExcitation::GetFrequency)
        .method("set_enabled", &CSPropExcitation::SetEnabled)
        .method("get_enabled", &CSPropExcitation::GetEnabled);

    // --- CSPrimitives subclasses ---
    mod.add_type<CSPrimBox>("CSPrimBox", jlcxx::julia_base_type<CSPrimitives>())
        .method("set_coord", static_cast<void(CSPrimBox::*)(int,double)>(&CSPrimBox::SetCoord))
        .method("get_coord", &CSPrimBox::GetCoord)
        .method("get_bound_box", [](CSPrimBox& box, bool preserveOrientation) {
            double bbox[6];
            bool ok = box.GetBoundBox(bbox, preserveOrientation);
            if(!ok) return std::vector<double>{};
            return std::vector<double>(bbox, bbox + 6);
        })
        .method("update", &CSPrimBox::Update);

    mod.add_type<CSPrimCylinder>("CSPrimCylinder", jlcxx::julia_base_type<CSPrimitives>())
        .method("set_radius", static_cast<void(CSPrimCylinder::*)(double)>(&CSPrimCylinder::SetRadius))
        .method("get_radius", &CSPrimCylinder::GetRadius)
        .method("set_coord", static_cast<void(CSPrimCylinder::*)(int,double)>(&CSPrimCylinder::SetCoord))
        .method("get_coord", &CSPrimCylinder::GetCoord)
        .method("get_bound_box", [](CSPrimCylinder& cyl, bool preserveOrientation) {
            double bbox[6];
            bool ok = cyl.GetBoundBox(bbox, preserveOrientation);
            if(!ok) return std::vector<double>{};
            return std::vector<double>(bbox, bbox + 6);
        });

    // --- ContinuousStructure ---
    mod.add_type<ContinuousStructure>("ContinuousStructure")
        .constructor<>()
        .method("write2xml", static_cast<bool(ContinuousStructure::*)(std::string, bool, bool)>(&ContinuousStructure::Write2XML))
        .method("readfromxml", static_cast<std::string(ContinuousStructure::*)(std::string)>(&ContinuousStructure::ReadFromXML))
        .method("get_grid", &ContinuousStructure::GetGrid)
        .method("set_coord_input_type", &ContinuousStructure::SetCoordInputType)
        .method("get_coord_input_type", &ContinuousStructure::GetCoordInputType)
        .method("clear", &ContinuousStructure::clear)
        .method("update", &ContinuousStructure::Update)
        .method("get_qty_properties", &ContinuousStructure::GetQtyProperties)
        .method("get_qty_primitives", &ContinuousStructure::GetQtyPrimitives)
        .method("get_qty_primitives", [](ContinuousStructure& cs) -> size_t { return cs.GetQtyPrimitives(); })
        .method("get_property", &ContinuousStructure::GetProperty)
        .method("add_property", &ContinuousStructure::AddProperty)
        // Factory methods — objects are owned by ContinuousStructure (returned as non-owning pointers)
        .method("_add_material_cpp", [](ContinuousStructure& cs, const std::string& name) -> CSPropMaterial* {
            auto* p = new CSPropMaterial(cs.GetParameterSet());
            p->SetName(name.c_str());
            cs.AddProperty(p);
            return p;
        })
        .method("_add_metal_cpp", [](ContinuousStructure& cs, const std::string& name) -> CSPropMetal* {
            auto* p = new CSPropMetal(cs.GetParameterSet());
            p->SetName(name.c_str());
            cs.AddProperty(p);
            return p;
        })
        .method("_add_excitation_cpp", [](ContinuousStructure& cs, const std::string& name, int number) -> CSPropExcitation* {
            auto* p = new CSPropExcitation(cs.GetParameterSet(), (unsigned int)number);
            p->SetName(name.c_str());
            cs.AddProperty(p);
            return p;
        })
        .method("_add_box_cpp", [](ContinuousStructure& cs, CSProperties& prop) -> CSPrimBox* {
            return new CSPrimBox(cs.GetParameterSet(), &prop);
        })
        .method("_add_cylinder_cpp", [](ContinuousStructure& cs, CSProperties& prop) -> CSPrimCylinder* {
            return new CSPrimCylinder(cs.GetParameterSet(), &prop);
        });
}
