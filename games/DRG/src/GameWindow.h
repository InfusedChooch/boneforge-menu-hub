#pragma once

#include <optional>

namespace drg {
struct GameWindow {
    long width, height;
    bool minimized;
};
struct ScreenBounds { long x, y, width, height; };

std::optional<GameWindow> readGameWindow();
std::optional<ScreenBounds> focusedGameBounds();
}
