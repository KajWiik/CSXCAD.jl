cmake_minimum_required(VERSION 3.5...3.10)
project(CSXCAD_julia)

execute_process(
    COMMAND git describe --tags --always --dirty --abbrev=7
    WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}/..
    OUTPUT_VARIABLE GITREV
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET
)
if(GITREV STREQUAL "")
    set(GITREV "v0.0.0")
endif()
set(VERSION "${GITREV}")
add_definitions(-DGIT_VERSION="${VERSION}")

# Requires CxxWrap to be discoverable by CMake.
# If CxxWrap is installed in a custom location, set CMAKE_PREFIX_PATH or CxxWrap_DIR.
find_package(CxxWrap QUIET)

if(CxxWrap_FOUND)
    set(CXXWRAP_LIBRARIES CxxWrap::cxxwrap_julia)
else()
    message(STATUS "CxxWrap not found via find_package; attempting fallback from Julia artifact")
    if(NOT DEFINED CXXWRAP_INCLUDE_DIR OR NOT DEFINED CXXWRAP_LIB_DIR)
        set(CXXWRAP_INCLUDE_DIR "" CACHE PATH "Path to CxxWrap include directory")
        set(CXXWRAP_LIB_DIR "" CACHE PATH "Path to CxxWrap library directory")
    endif()
    find_path(CXXWRAP_INCLUDE_DIR jlcxx/jlcxx.hpp PATHS ${CXXWRAP_INCLUDE_DIR})
    find_library(CXXWRAP_LIBRARY cxxwrap_julia libcxxwrap_julia PATHS ${CXXWRAP_LIB_DIR})
    if(NOT CXXWRAP_INCLUDE_DIR)
        message(FATAL_ERROR "Could not find CxxWrap include directory. Set CXXWRAP_INCLUDE_DIR to the Julia libcxxwrap_julia_jll artifact include path.")
    endif()
    if(NOT CXXWRAP_LIBRARY)
        message(FATAL_ERROR "Could not find libcxxwrap_julia library. Set CXXWRAP_LIB_DIR to the Julia libcxxwrap_julia_jll artifact lib path.")
    endif()
    set(CXXWRAP_LIBRARIES ${CXXWRAP_LIBRARY})
endif()

# Build the underlying CSXCAD library from the repository sources.
add_subdirectory(${CMAKE_SOURCE_DIR}/.. csxcad_src)

include_directories(${CMAKE_SOURCE_DIR}/../src)

add_library(CSXCAD_julia MODULE
    src/CSXCAD_wrap.cpp
)

target_compile_features(CSXCAD_julia PRIVATE cxx_std_11)

target_link_libraries(CSXCAD_julia PRIVATE ${CXXWRAP_LIBRARIES} CSXCAD)

if(NOT DEFINED JULIA_INCLUDE_DIR OR JULIA_INCLUDE_DIR STREQUAL "")
    execute_process(
        COMMAND julia -e "print(joinpath(Sys.BINDIR, \"..\", \"include\", \"julia\"))"
        OUTPUT_VARIABLE JULIA_INCLUDE_DIR
        OUTPUT_STRIP_TRAILING_WHITESPACE
    )
endif()
message(STATUS "Julia include dir: ${JULIA_INCLUDE_DIR}")

target_include_directories(CSXCAD_julia PRIVATE ${CMAKE_SOURCE_DIR}/../src ${CXXWRAP_INCLUDE_DIR} ${JULIA_INCLUDE_DIR})

set_target_properties(CSXCAD_julia PROPERTIES
    PREFIX ""
    OUTPUT_NAME "CSXCAD_julia"
)
