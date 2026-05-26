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

    @testset "New property types (ProbeBox, DumpBox, LumpedElement)" begin
        cs = ContinuousStructure()

        # ProbeBox
        probe = add_probe(cs, "probe1"; probe_type=0, weight=1.5, normal_dir=2)
        @test probe isa CSPropProbeBox
        @test get_name(probe) == "probe1"
        @test get_probe_type(probe) == 0
        @test get_weighting(probe) ≈ 1.5
        @test get_normal_dir(probe) == 2
        add_box(cs, probe, [0.0, 0.0, 0.0], [1.0, 1.0, 0.0])
        @test get_qty_primitives(probe) == 1

        # ProbeBox with FD samples
        probe2 = add_probe(cs, "probe_fd"; probe_type=0, freqs=[1e9, 2e9, 3e9])
        @test probe2 isa CSPropProbeBox

        # DumpBox
        dump = add_dump(cs, "dump1"; dump_type=0, dump_mode=1, file_type=1)
        @test dump isa CSPropDumpBox
        @test get_name(dump) == "dump1"
        @test get_dump_type(dump) == 0
        @test get_dump_mode(dump) == 1
        @test get_file_type(dump) == 1
        add_box(cs, dump, [-5.0, -5.0, -5.0], [5.0, 5.0, 5.0])
        @test get_qty_primitives(dump) == 1

        # DumpBox with FD samples
        dump_fd = add_dump(cs, "dump_fd"; dump_type=10, freqs=[2.4e9])
        @test dump_fd isa CSPropDumpBox

        # LumpedElement
        le = add_lumped_element(cs, "R_load"; direction=2, caps=true, R=50.0)
        @test le isa CSPropLumpedElement
        @test get_name(le) == "R_load"
        @test get_resistance(le) ≈ 50.0
        @test get_direction(le) == 2
        @test get_caps(le) == true
        add_box(cs, le, [0.0, 0.0, 0.0], [1.0, 1.0, 1.0])

        le2 = add_lumped_element(cs, "LC"; direction=0, caps=false, L=1e-9, C=1e-12)
        @test get_inductance(le2) ≈ 1e-9
        @test get_capacity(le2)  ≈ 1e-12
        @test get_caps(le2) == false
    end

    @testset "Extended CSPropExcitation" begin
        cs = ContinuousStructure()
        exc = add_excitation(cs, "exc_test", 0)
        @test exc isa CSPropExcitation

        set_excit_type(exc, Int32(0))
        @test get_excit_type(exc) == 0

        set_excitation(exc, 1.0, Int32(0))
        set_excitation(exc, 0.0, Int32(1))
        set_excitation(exc, 0.0, Int32(2))
        @test get_excitation(exc, Int32(0)) ≈ 1.0
        @test get_excitation(exc, Int32(1)) ≈ 0.0

        set_delay(exc, 1e-9)
        @test get_delay(exc) ≈ 1e-9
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

    @testset "SmoothMeshLines – unique_lines" begin
        @test unique_lines([3.0, 1.0, 2.0, 1.0]) == [1.0, 2.0, 3.0]
        @test unique_lines(Float64[]) == Float64[]
        @test unique_lines([5.0]) == [5.0]
        # near-duplicates within tolerance are merged
        v = [0.0, 1e-10, 1.0]
        u = unique_lines(v)
        @test length(u) == 2
        @test u[1] ≈ 0.0
        @test u[2] ≈ 1.0
    end

    @testset "SmoothMeshLines – check_symmetry" begin
        sym_lines = [-10.0, -5.0, 0.0, 5.0, 10.0]
        ok, c = check_symmetry(sym_lines)
        @test ok == true
        @test c ≈ 0.0

        # [0, 1, 3.5, 5]: outer pair symmetric about 2.5, inner pair not
        asym_lines = [0.0, 1.0, 3.5, 5.0]
        ok2, _ = check_symmetry(asym_lines)
        @test ok2 == false

        # Single-element edge case
        ok3, _ = check_symmetry([42.0])
        @test ok3 == false
    end

    @testset "SmoothMeshLines – smooth_range" begin
        lines = smooth_range(0.0, 10.0, 0.5, 0.5, 2.0)
        # Should start at 0, not include 10
        @test lines[1] ≈ 0.0
        @test lines[end] < 10.0
        # All steps ≤ max_res * ratio (first step might be smaller)
        diffs = diff(lines)
        @test all(d -> d > 0, diffs)         # monotone
        @test all(d -> d ≤ 2.0 * 1.5 + 1e-9, diffs)  # within bounds

        # Degenerate: stop == start
        @test smooth_range(5.0, 5.0, 0.5, 0.5, 1.0) == [5.0]
    end

    @testset "SmoothMeshLines – smooth_mesh_lines" begin
        seeds = [-10.0, 0.0, 10.0]
        result = smooth_mesh_lines(seeds, 2.0)
        # All seed lines must be present
        for s in seeds
            @test any(x -> abs(x - s) < 1e-9, result)
        end
        # No gap larger than max_res * 1.01
        diffs = diff(result)
        @test all(d -> d ≤ 2.0 * 1.01 + 1e-9, diffs)
        # Result is sorted
        @test issorted(result)

        # With ratio keyword
        result2 = smooth_mesh_lines(seeds, 1.5; ratio=1.3)
        @test issorted(result2)
        diffs2 = diff(result2)
        @test all(d -> d ≤ 1.5 * 1.01 + 1e-9, diffs2)
    end

end
