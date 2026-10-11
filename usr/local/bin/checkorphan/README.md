# Check Orphan

Finds and optionally removes orphan packages on Arch Linux using libalpm.

## What it does

1. Loads the local package database via libalpm
2. Iterates all packages, filters for `ALPM_PKG_REASON_DEPEND`
3. Calls `alpm_pkg_compute_requiredby()` — packages with empty list are orphans
4. Prompts to remove orphans with `run0 pacman -Rns`

## Building

```bash
cmake -S src -B build
cmake --build build -j$(nproc)
```

Install:

```bash
cmake --install build --prefix ~/.local
```

## Requirements

- CMake 3.16+
- C++17 compiler
- libalpm

## Technical details

- Zero subprocess calls in the detection path — pure libalpm
- Single linear pass through package cache
- Results sorted before display for deterministic output
- LTO + binary strip on install
