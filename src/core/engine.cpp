#include "hk/core/engine.hpp"

namespace hk::core {

bool Engine::initialize() noexcept {
    if (initialized_) {
        return true;
    }

    initialized_ = true;
    return true;
}

void Engine::shutdown() noexcept {
    initialized_ = false;
}

bool Engine::is_initialized() const noexcept {
    return initialized_;
}

} // namespace hk::core
