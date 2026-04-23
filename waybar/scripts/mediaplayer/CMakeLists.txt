cmake_minimum_required(VERSION 3.10)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED True)

# Build Type Configuration
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    message(STATUS "Setting build type to 'Release' as none was specified.")
    set(CMAKE_BUILD_TYPE "Release" CACHE STRING "Choose the type of build." FORCE)
endif()

# Check for Interprocedural Optimization (LTO/IPO) Support
include(CheckIPOSupported)
check_ipo_supported(RESULT ipo_supported OUTPUT ipo_error)

# Dependency Checking
find_package(PkgConfig REQUIRED)

message(STATUS "Checking for required dependencies: glib-2.0, gobject-2.0, playerctl...")
pkg_check_modules(GLIB REQUIRED IMPORTED_TARGET glib-2.0 gobject-2.0)
pkg_check_modules(PLAYERCTL REQUIRED IMPORTED_TARGET playerctl)
message(STATUS "All dependencies found successfully!")

# Executable & Linking
add_executable(mediaplayer src/main.cpp)

target_link_libraries(mediaplayer
    PRIVATE
    PkgConfig::GLIB
    PkgConfig::PLAYERCTL
)

# Compiler Warnings (always applied)
target_compile_options(mediaplayer PRIVATE -Wall -Wextra)

if(CMAKE_BUILD_TYPE STREQUAL "Release")
    message(STATUS "Applying High-Performance Optimizations")

    target_compile_options(mediaplayer PRIVATE
        # Core speed optimizations
        -O3
        -march=native

        # Disable unused C++ features — no exceptions or RTTI in this binary
        -fno-exceptions
        -fno-rtti

        # Dead-code elimination: split functions/data into individual sections
        # so the linker can gc-sections prune unreferenced ones
        -ffunction-sections
        -fdata-sections

        # Hide all symbols by default — reduces dynamic symbol table overhead
        # and enables more aggressive inlining by the linker
        -fvisibility=hidden

        # Free one register on x86-64 for general use
        -fomit-frame-pointer
    )

    target_link_options(mediaplayer PRIVATE
        # Garbage-collect unreferenced sections (pairs with -ffunction/data-sections)
        -Wl,--gc-sections
    )

    # Strip debug symbols (non-Apple only)
    if(NOT APPLE)
        message(STATUS "Applying Linker Options: Strip symbols (-Wl,-s)")
        target_link_options(mediaplayer PRIVATE -Wl,-s)
    endif()

    # LTO (Link Time Optimization)
    if(ipo_supported)
        message(STATUS "Interprocedural Optimization (LTO) is SUPPORTED and ENABLED.")
        set_target_properties(mediaplayer PROPERTIES INTERPROCEDURAL_OPTIMIZATION TRUE)
    else()
        message(WARNING "Interprocedural Optimization (LTO) is NOT SUPPORTED: ${ipo_error}")
    endif()
endif()

# Installation Rule
install(TARGETS mediaplayer DESTINATION bin)
