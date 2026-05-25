# CSXCAD Julia Wrapper

This directory contains an initial Julia/CxxWrap wrapper skeleton for the CSXCAD library.

## Build

From `/home/kjwiik/proj/openEMS-Project/CSXCAD/julia`:

```bash
julia --project=. deps/build.jl
```

If CMake cannot find CxxWrap, provide its install location explicitly:

```bash
cmake -S . -B build -DCMAKE_PREFIX_PATH=/path/to/CxxWrap
```

or set:

```bash
cmake -S . -B build -DCxxWrap_DIR=/path/to/CxxWrap
```

## Notes

- The wrapper is currently minimal: it exposes `ContinuousStructure`, `CSRectGrid`, `CSProperties`, and enums.
- The CMake script builds the native `CSXCAD` library from `../src` and then builds the Julia module.
- Additional bindings can be added incrementally by registering more methods in `src/CSXCAD_wrap.cpp`.
