using Test
using CSXCAD

@testset "CSXCAD.jl" begin

    @testset "Module exports" begin
        for sym in [:ContinuousStructure, :CSRectGrid, :CSProperties, :CSPrimitives,
                    :CSPropMaterial, :CSPropMetal, :CSPropExcitation,
                    :CSPrimBox, :CSPrimCylinder,
                    :PropertyType, :PrimitiveType, :CoordinateSystem,
                    :add_material, :add_metal, :add_excitation, :add_box, :add_cylinder]
            @test isdefined(CSXCAD, sym)
        end
    end

    @testset "Enums" begin
        @test Int(MATERIAL) >= 0
        @test Int(METAL) >= 0
        @test Int(EXCITATION) >= 0
        @test Int(BOX) >= 0
        @test Int(CYLINDER) >= 0
        @test Int(CARTESIAN) >= 0
        @test Int(CYLINDRICAL) >= 0
        @test Int(MATERIAL) != Int(METAL)
        @test Int(BOX) != Int(CYLINDER)
    end

    @testset "ContinuousStructure" begin
        cs = ContinuousStructure()
        @test cs isa ContinuousStructure
        @test get_qty_properties(cs) == 0
        @test get_coord_input_type(cs) == CARTESIAN
    end

    @testset "CSRectGrid" begin
        cs = ContinuousStructure()
        grid = get_grid(cs)[]

        set_delta_unit(grid, 1e-3)
        @test get_delta_unit(grid) ≈ 1e-3

        for x in [0.0, 5.0, 10.0, 15.0, 20.0]
            add_disc_line(grid, 0, x)
        end
        @test get_qty_lines(grid, 0) == 5

        lines = get_lines(grid, 0, true)
        @test length(lines) == 5
        @test lines[1] ≈ 0.0
        @test lines[end] ≈ 20.0

        add_disc_line(grid, 1, 0.0)
        add_disc_line(grid, 1, 5.0)
        @test get_qty_lines(grid, 1) == 2

        clear_lines(grid, 0)
        @test get_qty_lines(grid, 0) == 0
    end

    @testset "Properties" begin
        cs = ContinuousStructure()

        mat = add_material(cs, "substrate")
        @test mat isa CSPropMaterial

        metal = add_metal(cs, "PEC")
        @test metal isa CSPropMetal

        exc = add_excitation(cs, "port1", 0)
        @test exc isa CSPropExcitation

        @test get_qty_properties(cs) == 3

        @test get_name(mat) == "substrate"
        @test get_name(metal) == "PEC"
        @test get_name(exc) == "port1"

        # Rename
        set_name(mat, "dielectric")
        @test get_name(mat) == "dielectric"

        # Material parameters (direction 0 = isotropic)
        set_epsilon(mat, 10.2, 0)
        @test get_epsilon(mat, 0) ≈ 10.2

        set_mue(mat, 1.5, 0)
        @test get_mue(mat, 0) ≈ 1.5

        set_sigma(mat, 1e-3, 0)
        @test get_sigma(mat, 0) ≈ 1e-3

        # Excitation number
        @test get_number(exc) == 0
    end

    @testset "Primitives" begin
        cs = ContinuousStructure()
        metal = add_metal(cs, "PEC")
        mat   = add_material(cs, "substrate")
        set_epsilon(mat, 4.4, 0)

        # Box: start=[0,0,0], stop=[10,5,2]
        box = add_box(cs, metal, [0.0, 0.0, 0.0], [10.0, 5.0, 2.0])
        @test box isa CSPrimBox
        @test get_qty_primitives(metal) == 1
        # Coord layout: 0=x_start, 1=x_stop, 2=y_start, 3=y_stop, 4=z_start, 5=z_stop
        @test get_coord(box, 0) ≈ 0.0
        @test get_coord(box, 1) ≈ 10.0
        @test get_coord(box, 2) ≈ 0.0
        @test get_coord(box, 3) ≈ 5.0
        @test get_coord(box, 4) ≈ 0.0
        @test get_coord(box, 5) ≈ 2.0

        # Priority
        set_priority(box, 10)
        @test get_priority(box) == 10

        # Cylinder: axis from [0,0,0] to [0,0,5], radius=1.5, owned by mat
        cyl = add_cylinder(cs, mat, [0.0, 0.0, 0.0], [0.0, 0.0, 5.0], 1.5)
        @test cyl isa CSPrimCylinder
        @test get_radius(cyl) ≈ 1.5
        @test get_qty_primitives(mat) == 1
        # Axis coord layout: 0=ax_start, 1=ax_stop, 2=ay_start, 3=ay_stop, 4=az_start, 5=az_stop
        @test get_coord(cyl, 4) ≈ 0.0
        @test get_coord(cyl, 5) ≈ 5.0
    end

    @testset "XML round-trip" begin
        cs = ContinuousStructure()
        grid = get_grid(cs)[]
        set_delta_unit(grid, 1e-3)
        for x in [0.0, 5.0, 10.0]; add_disc_line(grid, 0, x); end
        for y in [0.0, 5.0];       add_disc_line(grid, 1, y); end
        for z in [0.0, 2.0];       add_disc_line(grid, 2, z); end

        metal = add_metal(cs, "PEC")
        add_box(cs, metal, [0.0, 0.0, 0.0], [5.0, 5.0, 2.0])

        tmpfile = tempname() * ".xml"
        try
            ok = write2xml(cs, tmpfile, false, false)
            @test ok == true
            @test isfile(tmpfile)

            cs2 = ContinuousStructure()
            errmsg = readfromxml(cs2, tmpfile)
            @test isempty(errmsg)
            @test get_qty_properties(cs2) == 1
        finally
            isfile(tmpfile) && rm(tmpfile)
        end
    end

end
