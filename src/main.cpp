#include "hk/core/engine.hpp"

#include <iostream>

int main() {
    hk::core::Engine engine;

    if (!engine.initialize()) {
        std::cerr << "HK 3D Racing Engine initialization failed.\n";
        return 1;
    }

    std::cout << "HK 3D Racing Engine foundation initialized.\n";
    engine.shutdown();

    return 0;
}
