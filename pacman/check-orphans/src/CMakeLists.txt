cmake_minimum_required(VERSION 3.16)
project(check-orphans VERSION 1.0.0 LANGUAGES CXX)

# ── Standard ────────────────────────────────────────────────────────────────
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# ── Default to Release if not specified ─────────────────────────────────────
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

message(STATUS "Build type: ${CMAKE_BUILD_TYPE}")

# ── Sources ──────────────────────────────────────────────────────────────────
add_executable(check-orphans check-orphans.cpp)

# ── Threads (pthreads) ───────────────────────────────────────────────────────
find_package(Threads REQUIRED)
target_link_libraries(check-orphans PRIVATE Threads::Threads)

# ── Compiler-specific flags ──────────────────────────────────────────────────
target_compile_options(check-orphans PRIVATE
  # --- Shared (all build types) ---
  -pipe                        # use pipes between compiler stages, not temp files
  -march=native                # emit instructions for the host CPU (AVX2, BMI2, etc.)
  -mtune=native                # tune scheduling for the host CPU pipeline

  # --- Release flags ---
  $<$<CONFIG:Release>:
    -O3                        # full optimization
    -funroll-loops             # unroll loops with known/small trip counts
    -fomit-frame-pointer       # free RBP register for use in hot paths
    -ffunction-sections        # each function in its own section (enables --gc-sections)
    -fdata-sections            # each variable in its own section
    -fno-plt                   # resolve PLT calls at load time (faster indirect calls)
    -fno-semantic-interposition # allow cross-TU inlining of non-hidden symbols
  >

  # --- Debug flags ---
  $<$<CONFIG:Debug>:
    -O0
    -g3                        # maximum debug info including macros
    -fsanitize=address,undefined # ASan + UBSan for catching bugs
    -fno-omit-frame-pointer    # keep frame pointers for stack unwinding
  >
)

# ── LTO (Release only) ───────────────────────────────────────────────────────
include(CheckIPOSupported)
check_ipo_supported(RESULT ipo_supported OUTPUT ipo_output)
if(ipo_supported)
  set_property(TARGET check-orphans PROPERTY
    INTERPROCEDURAL_OPTIMIZATION_RELEASE ON)
  message(STATUS "LTO: enabled")
else()
  message(WARNING "LTO not supported: ${ipo_output}")
endif()

# ── Linker flags (Release only) ──────────────────────────────────────────────
target_link_options(check-orphans PRIVATE
  $<$<CONFIG:Release>:
    -Wl,--gc-sections          # strip dead sections (pairs with -ffunction/data-sections)
    -Wl,-O1                    # linker symbol table optimizations
    -Wl,--as-needed            # only link libraries actually referenced
  >
  $<$<CONFIG:Debug>:
    -fsanitize=address,undefined
  >
)

# ── Strip on install (Release only) ──────────────────────────────────────────
install(TARGETS check-orphans
  RUNTIME DESTINATION bin
)
if(CMAKE_BUILD_TYPE STREQUAL "Release")
  add_custom_command(TARGET check-orphans POST_BUILD
    COMMAND ${CMAKE_STRIP} $<TARGET_FILE:check-orphans>
    COMMENT "Stripping binary..."
  )
endif()

# ── Summary ───────────────────────────────────────────────────────────────────
message(STATUS "Compiler     : ${CMAKE_CXX_COMPILER_ID} ${CMAKE_CXX_COMPILER_VERSION}")
message(STATUS "Install path : ${CMAKE_INSTALL_PREFIX}/bin")
