# Architecture

## Direction

HK 3D Racing Engine is a specialized racing engine, not a general-purpose engine. Its architecture should prioritize vehicle simulation, streamed racing environments, predictable frame times, and scalable rendering.

The implementation will remain modular so rendering, physics, audio, platform services, and gameplay can evolve independently.

## Initial layers

- **Platform:** window creation, input, timing, filesystem, and OS integration.
- **Core:** application lifecycle, diagnostics, resource ownership, and foundational utilities.
- **Renderer:** graphics device abstraction, resource upload, materials, lighting, visibility, and post-processing.
- **World:** spatial partitioning, streaming, scene data, and level-of-detail management.
- **Physics:** vehicle dynamics, collision queries, and rigid-body integration.
- **Audio:** engine, tire, environment, and spatial audio.
- **Gameplay:** racing rules, traffic behavior, AI, and game state.

Dependencies should point inward toward stable interfaces. Core systems must not depend on gameplay.

## Rendering constraints

OpenGL 3.3 is a candidate baseline because the reference machine uses Intel HD Graphics 4400. This is not yet a verified capability guarantee: the actual driver, context creation, extensions, and performance must be tested on the target PC before renderer architecture is frozen.

Expensive features (real-time reflections, cascaded shadows, parallax occlusion mapping, volumetrics, heat haze, and per-object motion blur) must be optional, independently budgeted, and validated on representative scenes.

## Performance policy

- Treat frame time as a budget, not just average FPS.
- Profile CPU and GPU separately.
- Track 1% low frame rate, memory use, draw calls, and streaming stalls.
- Use LOD, culling, instancing, and resource streaming as foundational systems.
- Do not lower simulation correctness to improve visual performance.
- Avoid premature custom allocators; introduce them only after profiling demonstrates a need.

## Milestone 0

The initial executable and tests establish the build pipeline and lifecycle only. No graphics or physics capability is claimed yet.
