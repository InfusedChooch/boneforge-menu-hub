#include "HudOverlay.h"
#include "GameWindow.h"
#include <algorithm>
#include <cmath>
#include <cwchar>

namespace drg {
namespace {
constexpr int halfSize = 40;
constexpr int size = halfSize * 2 + 1;
struct Pixel { BYTE blue, green, red, alpha; };

void blendOver(Pixel& destination, const Rgba& source) {
    const auto over = [&](float color, BYTE channel) {
        return static_cast<BYTE>(std::lround(color * source[3] * 255.f + channel * (1.f - source[3])));
    };
    destination = {over(source[2], destination.blue), over(source[1], destination.green),
        over(source[0], destination.red), over(1.f, destination.alpha)};
}

void drawReticle(Pixel* pixels, float gap, float length, float width, float outline, bool dot, const Rgba& color) {
    const float inner = (std::max)(0.f, gap - outline);
    const float outer = gap + length + outline;
    const float crossWidth = width / 2.f + outline;
    const float dotRadius = width * .65f + outline;
    for (int y = -halfSize; y <= halfSize; ++y) {
        for (int x = -halfSize; x <= halfSize; ++x) {
            const int major = (std::max)(std::abs(x), std::abs(y));
            const int minor = (std::min)(std::abs(x), std::abs(y));
            if ((major >= inner && major <= outer && minor <= crossWidth) ||
                (dot && x * x + y * y <= dotRadius * dotRadius))
                blendOver(pixels[(y + halfSize) * size + x + halfSize], color);
        }
    }
}

template<class Paint>
bool drawWindow(HWND window, POINT position, SIZE dimensions, Paint paint) {
    BITMAPINFO bitmap{};
    bitmap.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    bitmap.bmiHeader.biWidth = dimensions.cx;
    bitmap.bmiHeader.biHeight = -dimensions.cy;
    bitmap.bmiHeader.biPlanes = 1;
    bitmap.bmiHeader.biBitCount = 32;
    bitmap.bmiHeader.biCompression = BI_RGB;
    HDC surface = CreateCompatibleDC(nullptr);
    if (!surface) return false;
    void* bits = nullptr;
    HBITMAP image = CreateDIBSection(surface, &bitmap, DIB_RGB_COLORS, &bits, nullptr, 0);
    const auto previous = image ? SelectObject(surface, image) : nullptr;
    bool drawn = false;
    if (previous && previous != HGDI_ERROR) {
        POINT source{0, 0};
        BLENDFUNCTION alpha{AC_SRC_OVER, 0, 255, AC_SRC_ALPHA};
        auto pixels = static_cast<Pixel*>(bits);
        std::fill_n(pixels, dimensions.cx * dimensions.cy, Pixel{});
        if (paint(surface, pixels))
            drawn = UpdateLayeredWindow(window, nullptr, &position, &dimensions, surface, &source, 0, &alpha, ULW_ALPHA) != FALSE;
        SelectObject(surface, previous);
    }
    if (image) DeleteObject(image);
    DeleteDC(surface);
    return drawn;
}

void hide(HWND window) {
    if (window && IsWindowVisible(window)) ShowWindow(window, SW_HIDE);
}

HWND newOverlayWindow(const wchar_t* title, POINT position, SIZE dimensions) {
    return CreateWindowExW(WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW |
        WS_EX_TOPMOST, L"STATIC", title, WS_POPUP, position.x, position.y,
        dimensions.cx, dimensions.cy, nullptr, nullptr, GetModuleHandleW(nullptr), nullptr);
}

bool samePosition(POINT a, POINT b) { return a.x == b.x && a.y == b.y; }

POINT readoutPosition(const ScreenBounds& game, SIZE dimensions, ReadoutCorner corner) {
    constexpr long margin = 12;
    const bool right = corner == ReadoutCorner::TopRight || corner == ReadoutCorner::BottomRight;
    const bool bottom = corner == ReadoutCorner::BottomLeft || corner == ReadoutCorner::BottomRight;
    return {game.x + (right ? game.width - dimensions.cx - margin : margin),
            game.y + (bottom ? game.height - dimensions.cy - margin : margin)};
}

bool drawCrosshair(HWND window, POINT position, const Profile& profile) {
    return drawWindow(window, position, {size, size}, [&](HDC, Pixel* pixels) {
        const float gap = profile.get(crosshairGap);
        const float length = profile.get(crosshairSize);
        const float width = profile.get(crosshairThickness);
        const bool dot = profile.enabled(crosshairDot);
        if (profile.enabled(crosshairOutline))
            drawReticle(pixels, gap, length, width, profile.get(crosshairOutlineThickness), dot,
                profile.get(crosshairOutlineColor));
        drawReticle(pixels, gap, length, width, 0, dot, profile.get(crosshairColor));
        return true;
    });
}

std::wstring readoutCaption(const Profile& profile, const ScreenBounds& game) {
    std::wstring caption;
    auto append = [&](const std::wstring& value) {
        if (!caption.empty()) caption += L"  |  ";
        caption += value;
    };
    if (profile.enabled(visuals[0])) append(L"Boneforge");
    if (profile.enabled(visuals[2]))
        append(std::to_wstring(game.width) + L" x " + std::to_wstring(game.height));
    if (profile.enabled(visuals[3])) {
        SYSTEMTIME local{};
        GetLocalTime(&local);
        wchar_t time[16]{};
        std::swprintf(time, ARRAYSIZE(time), L"%02u:%02u:%02u", static_cast<unsigned>(local.wHour),
            static_cast<unsigned>(local.wMinute), static_cast<unsigned>(local.wSecond));
        append(time);
    }
    return caption;
}

bool drawReadouts(HWND window, POINT position, SIZE dimensions, const std::wstring& caption) {
    return drawWindow(window, position, dimensions, [&](HDC surface, Pixel* pixels) {
        HFONT font = CreateFontW(-16, 0, 0, 0, FW_SEMIBOLD, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
            OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, ANTIALIASED_QUALITY, DEFAULT_PITCH, L"Segoe UI");
        if (!font) return false;
        HGDIOBJ previousFont = SelectObject(surface, font);
        if (!previousFont || previousFont == HGDI_ERROR) {
            DeleteObject(font);
            return false;
        }
        SetBkMode(surface, TRANSPARENT);
        SetTextColor(surface, RGB(255, 255, 255));
        RECT line{10, 0, dimensions.cx - 10, dimensions.cy};
        const bool rendered = DrawTextW(surface, caption.c_str(), -1, &line,
            DT_SINGLELINE | DT_VCENTER | DT_NOPREFIX | DT_END_ELLIPSIS) != 0;
        GdiFlush();
        SelectObject(surface, previousFont);
        DeleteObject(font);
        if (!rendered) return false;
        // GDI writes a glyph mask into RGB. Convert it to premultiplied color.
        for (long i = 0; i < dimensions.cx * dimensions.cy; ++i) {
            const float coverage = pixels[i].green / 255.f;
            pixels[i] = {23, 20, 16, 199};
            blendOver(pixels[i], {1.f, .90f, .70f, coverage});
        }
        return true;
    });
}
}

HudOverlay::~HudOverlay() { close(); }

void HudOverlay::close() {
    if (crosshairWindow) DestroyWindow(crosshairWindow);
    if (readoutWindow) DestroyWindow(readoutWindow);
    crosshairWindow = readoutWindow = nullptr;
}

bool HudOverlay::update(const Profile& profile, bool crosshair, bool readouts, const std::optional<ScreenBounds>& game) {
    crosshair = crosshair && profile.enabled(crosshairEnabled);
    if (!crosshair) hide(crosshairWindow);
    if (!readouts) hide(readoutWindow);
    if (!crosshair && !readouts) return true;
    if (!game) {
        hide(crosshairWindow);
        hide(readoutWindow);
        return true;
    }
    if (crosshair) {
        const POINT position{game->x + game->width / 2 - halfSize, game->y + game->height / 2 - halfSize};
        if (!crosshairWindow)
            crosshairWindow = newOverlayWindow(L"Boneforge DRG crosshair", position, {size, size});
        if (!crosshairWindow) return false;
        if (!IsWindowVisible(crosshairWindow) || !samePosition(lastCrosshair, position)) {
            if (!drawCrosshair(crosshairWindow, position, profile)) return false;
            lastCrosshair = position;
            if (focusedGameBounds()) ShowWindow(crosshairWindow, SW_SHOWNOACTIVATE);
        }
    }
    if (readouts) {
        const auto caption = readoutCaption(profile, *game);
        if (caption.empty() || game->width < 100 || game->height < 52) {
            hide(readoutWindow);
            return true;
        }
        const SIZE dimensions{(std::min)(360L, game->width - 24), 28};
        const POINT position = readoutPosition(*game, dimensions, profile.readoutCorner());
        if (!readoutWindow) readoutWindow = newOverlayWindow(L"Boneforge DRG readouts", position, dimensions);
        if (!readoutWindow) return false;
        if (!IsWindowVisible(readoutWindow) || caption != lastCaption || !samePosition(lastReadout, position) ||
            lastReadoutWidth != dimensions.cx) {
            if (!drawReadouts(readoutWindow, position, dimensions, caption)) return false;
            lastCaption = caption;
            lastReadout = position;
            lastReadoutWidth = dimensions.cx;
            if (focusedGameBounds()) ShowWindow(readoutWindow, SW_SHOWNOACTIVATE);
        }
    }
    return true;
}
}
