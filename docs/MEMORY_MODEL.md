# Memory Model and Safety Policy

C++ does not provide Rust's compile-time borrow checker. This project therefore adopts explicit ownership rules, safe standard-library abstractions, static analysis, sanitizers, and code review. These practices reduce risk; they do not constitute a formal proof of memory safety.

## 1. Ownership rules

1. Prefer value semantics when copying or moving an object is appropriate.
2. Use `std::unique_ptr<T>` for exclusive heap ownership.
3. Use `std::shared_ptr<T>` only when multiple independent owners genuinely need to extend the same object's lifetime.
4. Use `std::weak_ptr<T>` to observe shared ownership without extending lifetime or to break ownership cycles.
5. Raw pointers and references are non-owning by default. Their lifetime relationship must be clear from the API and documented where it is not obvious.
6. Do not use owning raw pointers.
7. Do not call `new` or `delete` directly in application code. Resource acquisition must be wrapped immediately in an RAII type.

## 2. Borrowing and lifetime

- A borrowed reference, pointer, iterator, `std::span`, or `std::string_view` must not outlive its owner.
- Do not return views into temporary objects or local storage.
- Avoid storing borrowed views as object members unless the owner's lifetime is structurally guaranteed.
- Prefer APIs that make ownership transfer explicit with values or `std::unique_ptr`.
- Avoid reference captures in callbacks that may outlive the current scope.

## 3. Resource management

All resources must have deterministic cleanup through RAII, including files, sockets, threads, windows, graphics objects, and GPU buffers.

GPU resources require special care: CPU-side wrapper destruction must schedule or perform GPU-resource release while the graphics context and device are still valid. Resource lifetime and renderer shutdown order must be explicit.

## 4. Concurrency

- Establish ownership and synchronization before introducing worker threads.
- Avoid unsynchronized shared mutable state.
- Prefer message passing, immutable data, and clear thread ownership.
- Never detach threads whose lifetime is not independently managed.
- Thread shutdown and task cancellation must be deterministic.

## 5. Allocation strategy

- Start with standard allocators and standard containers.
- Measure allocation count, allocation size, fragmentation, and frame-time impact.
- Consider frame arenas, pools, or `std::pmr` only for measured allocation patterns.
- Arena-backed objects and views must not escape the arena's lifetime.
- Do not introduce a custom allocator without benchmarks and tests.

## 6. Required checks

- Compiler warnings are treated as errors for project targets.
- Run CTest for every change.
- Use AddressSanitizer and UndefinedBehaviorSanitizer on supported toolchains.
- Add static analysis (clang-tidy) to the development workflow.
- Review exception safety and cleanup paths.
- Test failure paths, not only successful initialization.

## 7. Non-negotiable review questions

For every owning type or resource wrapper:

- Who owns it?
- When does its lifetime end?
- Can it be moved?
- Can it be copied?
- Can a borrowed reference outlive it?
- What happens if initialization fails halfway?
- Is destruction safe if the resource was only partially initialized?

A change that cannot answer these questions is not ready to merge.
