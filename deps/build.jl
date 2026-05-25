# This build script compiles the Julia CxxWrap module for CSXCAD.
# Run via `julia --project=.` from the `CSXCAD/julia` directory.

import Pkg
import Libdl

root_dir = dirname(@__FILE__)
project_dir = normpath(joinpath(root_dir, ".."))

cmake_build_dir = joinpath(project_dir, "build")

Pkg.instantiate()

artifact_dir = chomp(read(`julia --project=$project_dir -e 'import Pkg; Pkg.instantiate(); import libcxxwrap_julia_jll; println(libcxxwrap_julia_jll.artifact_dir)'`, String))
if !isdir(artifact_dir)
    error("Could not locate libcxxwrap_julia_jll artifact directory: $artifact_dir")
end

include_dir = joinpath(artifact_dir, "include")
lib_dir = joinpath(artifact_dir, "lib")

julia_include_dir = chomp(read(`julia -e 'import Libdl; println(joinpath(Sys.BINDIR, "..", "include", "julia"))'`, String))
if !isdir(julia_include_dir)
    error("Could not locate Julia include directory: $julia_include_dir")
end

run(`cmake -S $project_dir -B $cmake_build_dir -DCMAKE_BUILD_TYPE=Release -DCXXWRAP_INCLUDE_DIR=$include_dir -DCXXWRAP_LIB_DIR=$lib_dir -DJULIA_INCLUDE_DIR=$julia_include_dir -DFPARSER_ROOT_DIR=/usr -Dfparser_INCLUDE_DIR=/usr/include -Dfparser_LIBRARIES=/usr/lib/x86_64-linux-gnu/libfparser.so`)
run(`cmake --build $cmake_build_dir --config Release`)

println("Built CSXCAD Julia wrapper in: $cmake_build_dir")
