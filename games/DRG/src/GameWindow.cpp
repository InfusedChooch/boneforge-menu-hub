#include "GameWindow.h"
#include <windows.h>
#include <string_view>

namespace drg {
namespace {
bool isGameProcess(HWND window) {
    DWORD pid = 0;
    GetWindowThreadProcessId(window, &pid);
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
    if (!process) return false;

    wchar_t path[1024];
    DWORD length = ARRAYSIZE(path);
    const bool found = QueryFullProcessImageNameW(process, 0, path, &length) != FALSE;
    CloseHandle(process);
    if (!found) return false;

    const std::wstring_view image(path, length);
    const auto name = image.substr(image.find_last_of(L"\\/") + 1);
    constexpr std::wstring_view shippingExe = L"FSD-Win64-Shipping.exe";
    return CompareStringOrdinal(name.data(), static_cast<int>(name.size()),
                                shippingExe.data(), static_cast<int>(shippingExe.size()), TRUE)
        == CSTR_EQUAL;
}

std::optional<GameWindow> describeGameWindow(HWND window) {
    if (!window || !IsWindowVisible(window) || GetWindow(window, GW_OWNER)) return std::nullopt;
    wchar_t className[64];
    if (!GetClassNameW(window, className, ARRAYSIZE(className)) ||
        std::wstring_view(className) != L"UnrealWindow" || !isGameProcess(window))
        return std::nullopt;

    RECT rect{};
    if (!GetClientRect(window, &rect)) return std::nullopt;
    return GameWindow{rect.right - rect.left, rect.bottom - rect.top, IsIconic(window) != FALSE};
}

BOOL CALLBACK inspectGameWindow(HWND window, LPARAM result) {
    auto& game = *reinterpret_cast<std::optional<GameWindow>*>(result);
    game = describeGameWindow(window);
    return !game;
}
}

std::optional<GameWindow> readGameWindow() {
    std::optional<GameWindow> game;
    EnumWindows(inspectGameWindow, reinterpret_cast<LPARAM>(&game));
    return game;
}

std::optional<ScreenBounds> focusedGameBounds() {
    const HWND window = GetForegroundWindow();
    const auto game = describeGameWindow(window);
    if (!game || game->minimized || game->width < 1 || game->height < 1) return std::nullopt;
    POINT origin{};
    if (!ClientToScreen(window, &origin)) return std::nullopt;
    return ScreenBounds{origin.x, origin.y, game->width, game->height};
}
}
