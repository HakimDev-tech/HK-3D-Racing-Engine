# HK 3D Racing Engine

A C++-based 3D racing engine focused on deterministic resource ownership, measurable performance, and scalability across modest desktop hardware.

> The project is being built incrementally. The first milestone is a small, testable C++ foundation—not a premature full renderer or physics stack.

## Project principles

- **Performance is an architectural constraint.** The reference machine is an Intel HD Graphics 4400 system running Windows 10. Hardware capabilities must be measured before selecting rendering features.
- **Memory safety by design.** Prefer explicit ownership, RAII, value semantics, and narrow interfaces. Avoid manual lifetime management.
- **Measure before optimizing.** Keep reproducible benchmarks and track frame time, memory use, and CPU/GPU costs.
- **Graceful scalability.** Expensive visual features must be independently configurable and must not affect gameplay correctness.
- **Incremental engineering.** Every milestone should build, run, and have tests.

## Initial technology baseline

| Area | Initial choice |
|---|---|
| Language | C++20 |
| Build | CMake |
| Tests | CTest |
| Initial graphics target | OpenGL 3.3 (subject to driver verification) |
| Window/input | GLFW (planned) |
| Math | GLM (planned) |
| Physics | Bullet Physics (planned) |

Third-party dependencies will be introduced only when required by a milestone.

## Repository layout

```text
HK-3D-Racing-Engine/
├── CMakeLists.txt
├── include/
│   └── hk/
│       └── core/
├── src/
│   ├── core/
│   └── main.cpp
├── tests/
└── docs/
    ├── ARCHITECTURE.md
    └── MEMORY_MODEL.md
```

## Build

Requirements: CMake 3.20+ and a C++20 compiler.

```powershell
cmake -S . -B build -DCMAKE_BUILD_TYPE=Debug
cmake --build build --config Debug
ctest --test-dir build -C Debug --output-on-failure
```

## Status

**Milestone 0 — Foundation:** repository structure, build system, core lifecycle, and memory-safety rules.

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [docs/MEMORY_MODEL.md](docs/MEMORY_MODEL.md), and [docs/ROADMAP.md](docs/ROADMAP.md).
