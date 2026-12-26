#include "hk/core/engine.hpp"

#include <cassert>

int main() {
    hk::core::Engine engine;

    assert(!engine.is_initialized());
    assert(engine.initialize());
    assert(engine.is_initialized());

    // Initialization is intentionally idempotent.
    assert(engine.initialize());
    assert(engine.is_initialized());

    engine.shutdown();
    assert(!engine.is_initialized());

    // Shutdown is safe to call more than once.
    engine.shutdown();
    assert(!engine.is_initialized());

    return 0;
}
