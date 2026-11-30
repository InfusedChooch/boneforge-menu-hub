#pragma once

#include "Profile.h"
#include "GameWindow.h"
#include <windows.h>

namespace drg {
class HudOverlay {
public:
    HudOverlay() = default;
    ~HudOverlay();
    HudOverlay(const HudOverlay&) = delete;
    HudOverlay& operator=(const HudOverlay&) = delete;
    bool update(const Profile& profile, bool crosshair, bool readouts, const std::optional<ScreenBounds>& game);
    void close();

private:
    HWND crosshairWindow = nullptr;
    HWND readoutWindow = nullptr;
    POINT lastCrosshair{}, lastReadout{};
    long lastReadoutWidth = 0;
    std::wstring lastCaption;
};
}
