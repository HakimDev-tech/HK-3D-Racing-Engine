# Roadmap

The roadmap is evidence-driven. A milestone is complete only when its acceptance criteria are met on the reference machine.

## Milestone 0 — Foundation

- [x] C++20 and CMake project structure
- [x] Minimal engine lifecycle
- [x] CTest lifecycle test
- [x] Initial memory-safety policy
- [ ] Build and run on the reference PC
- [ ] Record compiler, RAM, GPU driver, and storage baseline

## Milestone 1 — Platform and diagnostics

- [ ] Detect OS, CPU, RAM, GPU, driver, and graphics capabilities
- [ ] Window and input layer
- [ ] High-resolution monotonic timer
- [ ] Logging and assertion facilities
- [ ] Reproducible benchmark harness

## Milestone 2 — Rendering proof of concept

- [ ] Verify OpenGL 3.3 context on reference hardware
- [ ] Render a minimal scene and measure frame time
- [ ] GPU capability tiers and feature switches
- [ ] Asset upload and resource lifetime model

## Milestone 3 — Racing foundations

- [ ] Vehicle simulation prototype
- [ ] Camera and input response
- [ ] Collision and suspension evaluation
- [ ] Track blockout and spatial partitioning

## Milestone 4 — Scalable world and visuals

- [ ] LOD, culling, instancing, and streaming
- [ ] PBR material pipeline
- [ ] Shadow and reflection tiers
- [ ] Vehicle paint and advanced effects
- [ ] Audio systems (no music)

## Acceptance principles

- No milestone is accepted based only on compilation.
- Performance is measured on the reference machine.
- Track average FPS, 1% lows, frame-time variance, CPU/GPU time, RAM, and VRAM where measurable.
- A feature must have a documented fallback or be disabled on unsupported hardware.
