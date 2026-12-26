#pragma once

namespace hk::core {

class Engine final {
public:
    [[nodiscard]] bool initialize() noexcept;
    void shutdown() noexcept;

    [[nodiscard]] bool is_initialized() const noexcept;

private:
    bool initialized_{false};
};

} // namespace hk::core
