# Check Orphan

Finds and optionally removes orphan packages on Arch Linux.

## What it does

1. Queries all packages installed as dependencies (`pacman -Qdq`)
2. Checks each one with `pacman -Qi <pkg>` for its "Required By" field
3. Collects packages where Required By = `None`
4. Prompts to remove them with `sudo pacman -Rns`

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
- pacman (Arch Linux)
- pthread

## Technical details

- Multi-threaded via `std::thread`, thread count capped at hardware concurrency
- Per-thread orphan lists merged after join to avoid contention
- Results sorted before display for deterministic output
- Progress bar updates atomically
- LTO enabled when supported; binary stripped on install
