#include "hk/core/engine.hpp"

#include <iostream>

int main() {
    hk::core::Engine engine;

    if (engine.is_initialized()) {
        std::cerr << "New engine must not be initialized.\n";
        return 1;
    }

    if (!engine.initialize() || !engine.is_initialized()) {
        std::cerr << "Engine initialization failed.\n";
        return 1;
    }

    // Initialization is intentionally idempotent.
    if (!engine.initialize() || !engine.is_initialized()) {
        std::cerr << "Repeated initialization changed engine state.\n";
        return 1;
    }

    engine.shutdown();
    if (engine.is_initialized()) {
        std::cerr << "Shutdown did not reset engine state.\n";
        return 1;
    }

    // Shutdown is safe to call more than once.
    engine.shutdown();
    if (engine.is_initialized()) {
        std::cerr << "Repeated shutdown changed engine state.\n";
        return 1;
    }

    return 0;
}
