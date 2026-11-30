#include "Profile.h"
#include "GameWindow.h"
#include "HudOverlay.h"
#include <windows.h>
#include <commdlg.h>
#include <imgui.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <optional>
#include <stdexcept>
#include <string>

namespace {
std::filesystem::path chooseFile(HWND owner, bool save, bool legacy = false) {
    wchar_t name[MAX_PATH]{};
    OPENFILENAMEW dialog{sizeof dialog};
    dialog.hwndOwner = owner;
    dialog.lpstrFile = name;
    dialog.nMaxFile = MAX_PATH;
    if (!save) dialog.lpstrFilter = L"DRG profiles and presets\0*.bfh;*.bin\0All files\0*.*\0";
    else if (legacy) dialog.lpstrFilter = L"DRG profiles (*.bin)\0*.bin\0";
    else dialog.lpstrFilter = L"Boneforge HUD presets (*.bfh)\0*.bfh\0";
    dialog.lpstrDefExt = legacy ? L"bin" : L"bfh";
    dialog.lpstrTitle = save ? L"Save a new copy" : L"Open a preset or profile";
    dialog.Flags = OFN_EXPLORER | OFN_NOCHANGEDIR | OFN_PATHMUSTEXIST;
    if (!save) dialog.Flags |= OFN_FILEMUSTEXIST;
    if (save ? GetSaveFileNameW(&dialog) : GetOpenFileNameW(&dialog)) return name;
    if (CommDlgExtendedError()) throw std::runtime_error("The file dialog could not open.");
    return {};
}

void checkbox(drg::Profile& profile, drg::Flag field) {
    bool value = profile.enabled(field);
    if (ImGui::Checkbox(field.label, &value)) profile.set(field, value);
}

void slider(drg::Profile& profile, drg::Slider field) {
    auto value = profile.get(field);
    ImGui::SetNextItemWidth(ImGui::GetFontSize() * 6);
    if (ImGui::SliderFloat(field.label, &value, field.min, field.max, "%.1f", ImGuiSliderFlags_AlwaysClamp))
        profile.set(field, value);
}

void colorPicker(drg::Profile& profile, drg::Color field) {
    auto value = profile.get(field);
    if (ImGui::ColorEdit4(field.label, value.data(), ImGuiColorEditFlags_NoInputs))
        profile.set(field, value);
}

ImU32 drawColor(drg::Rgba rgba) {
    return ImGui::ColorConvertFloat4ToU32(ImVec4(rgba[0], rgba[1], rgba[2], rgba[3]));
}

void keyPicker(const char* label, drg::Profile& profile, drg::Binding binding) {
    const auto current = profile.key(binding);
    if (!ImGui::BeginCombo(label, drg::keyName(current).c_str())) return;
    for (unsigned key = 0; key <= 255; ++key) {
        ImGui::PushID(static_cast<int>(key));
        if (ImGui::Selectable(drg::keyName(key).c_str(), current == key))
            profile.setKey(binding, static_cast<std::uint8_t>(key));
        if (current == key) ImGui::SetItemDefaultFocus();
        ImGui::PopID();
    }
    ImGui::EndCombo();
}

drg::Profile profile = drg::Profile::newPreset();
std::string status;
std::string filename = "Unsaved HUD preset";
bool menuVisible = true;
std::optional<drg::Binding> captureKey;
drg::HudOverlay hudOverlay;
bool overlayEnabled = false;
bool readoutsEnabled = false;
bool overlayFailed = false;
bool hudPaused = false;
ATOM hudHotkey = 0;
bool hotkeyAttempted = false;
bool hotkeyRegistered = false;
bool hotkeyConflict = false;
constexpr wchar_t preferencesKey[] = L"Software\\Boneforge\\DRG";
constexpr wchar_t presetValue[] = L"LastHudPreset";

std::filesystem::path lastPreset() {
    wchar_t name[32768]{};
    DWORD size = sizeof name;
    if (RegGetValueW(HKEY_CURRENT_USER, preferencesKey, presetValue, RRF_RT_REG_SZ,
                    nullptr, name, &size) != ERROR_SUCCESS)
        return {};
    std::filesystem::path path(name);
    return path.is_absolute() ? path : std::filesystem::path{};
}

bool rememberPreset(const std::filesystem::path& path) {
    std::error_code error;
    const auto absolute = std::filesystem::absolute(path, error);
    if (error || absolute.native().size() >= 32768) return false;
    const auto bytes = static_cast<DWORD>((absolute.native().size() + 1) * sizeof(wchar_t));
    return RegSetKeyValueW(HKEY_CURRENT_USER, preferencesKey, presetValue, REG_SZ,
                          absolute.c_str(), bytes) == ERROR_SUCCESS;
}

void updateHudHotkey(HWND window, bool gameFocused) {
    if (!gameFocused) {
        if (hotkeyRegistered) UnregisterHotKey(window, hudHotkey);
        hotkeyRegistered = hotkeyAttempted = false;
        return;
    }
    if (hotkeyAttempted) return;
    hotkeyAttempted = true;
    if (!hudHotkey) hudHotkey = GlobalAddAtomW(L"BoneforgeDRG.LiveHudToggle");
    if (hudHotkey) hotkeyRegistered =
        RegisterHotKey(window, hudHotkey, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_INSERT) != FALSE;
    hotkeyConflict = !hotkeyRegistered;
}

std::uint32_t previewKey(drg::Binding binding) {
    if (!profile.isLegacy()) return profile.key(binding);
    return binding == drg::Binding::Menu ? drg::defaultMenuKey : drg::defaultCloseKey;
}

void drawPreviewKey(const char* label, drg::Binding binding) {
    ImGui::PushID(label);
    const auto key = captureKey == binding ? "Press a key..." : drg::keyName(previewKey(binding));
    if (ImGui::Button(key.c_str(), ImVec2(ImGui::GetFontSize() * 10, 0))) {
        status.clear();
        captureKey = binding;
    }
    ImGui::SameLine();
    ImGui::TextUnformatted(label);
    ImGui::PopID();
}

const std::optional<drg::GameWindow>& gameWindow() {
    static std::optional<drg::GameWindow> game;
    static double refreshAt = 0;
    const double now = ImGui::GetTime();
    if (now >= refreshAt) {
        game = drg::readGameWindow();
        refreshAt = now + .5;
    }
    return game;
}

void openProfile(const std::filesystem::path& path, bool restore = false) {
    auto incoming = drg::Profile::read(path);
    if (restore && incoming.isLegacy())
        throw std::runtime_error("Expected a Boneforge HUD preset.");
    profile = incoming;
    filename = path.filename().u8string();
    status.clear();
    if (!restore && !profile.isLegacy() && !rememberPreset(path))
        status = "Opened the preset. Windows could not remember it for next launch.";
    captureKey.reset();
}

void sampleHud(const drg::Profile& settings) {
    static int healthPercent = 72;
    static int shieldPercent = 60;
    ImGui::SeparatorText("HUD sample");
    const float unit = ImGui::GetFontSize();
    const ImVec2 start = ImGui::GetCursorScreenPos();
    const ImVec2 size(ImGui::GetContentRegionAvail().x, 8 * unit);
    ImGui::Dummy(size);
    auto* draw = ImGui::GetWindowDrawList();
    draw->PushClipRect(start, ImVec2(start.x + size.x, start.y + size.y), true);
    draw->AddRectFilled(start, ImVec2(start.x + size.x, start.y + size.y), IM_COL32(35, 44, 47, 255), 4);
    if (settings.enabled(drg::crosshairEnabled)) {
        ImVec2 c(start.x + size.x * .5f, start.y + size.y * .5f);
        const float scale = unit / 16.f;
        const float gap = settings.get(drg::crosshairGap) * scale;
        const float tip = gap + settings.get(drg::crosshairSize) * scale;
        const float thickness = settings.get(drg::crosshairThickness) * scale;
        auto reticle = [&](ImU32 color, float width) {
            for (float sign : {-1.f, 1.f}) {
                draw->AddLine(ImVec2(c.x + sign * gap, c.y), ImVec2(c.x + sign * tip, c.y), color, width);
                draw->AddLine(ImVec2(c.x, c.y + sign * gap), ImVec2(c.x, c.y + sign * tip), color, width);
            }
            if (settings.enabled(drg::crosshairDot)) draw->AddCircleFilled(c, width * .65f, color);
        };
        if (settings.enabled(drg::crosshairOutline))
            reticle(drawColor(settings.get(drg::crosshairOutlineColor)), thickness + 2.f * settings.get(drg::crosshairOutlineThickness) * scale);
        reticle(drawColor(settings.get(drg::crosshairColor)), thickness);
    }
    const bool healthVisible = settings.enabled(drg::health[0]) &&
        !(healthPercent == 100 && settings.enabled(drg::health[2]));
    if (healthVisible) {
        const float x = start.x + unit, y = start.y + size.y - unit;
        const float w = unit * 7;
        const float opacity = settings.healthOpacity();
        const int alpha = std::isfinite(opacity) ? static_cast<int>(std::clamp(opacity, 10.f, 100.f) * 2.55f) : 255;
        draw->AddRectFilled(ImVec2(x, y), ImVec2(x + w, y + unit * .35f), IM_COL32(70, 76, 78, alpha));
        const ImU32 healthColor = healthPercent >= 65 ? IM_COL32(123, 211, 123, alpha)
            : healthPercent >= 30 ? IM_COL32(245, 178, 79, alpha) : IM_COL32(226, 104, 88, alpha);
        if (healthPercent > 0)
            draw->AddRectFilled(ImVec2(x, y), ImVec2(x + w * healthPercent / 100.f, y + unit * .35f), healthColor);
        if (settings.enabled(drg::health[3]) && shieldPercent > 0)
            draw->AddRectFilled(ImVec2(x, y - unit * .32f), ImVec2(x + w * shieldPercent / 100.f, y - unit * .12f), IM_COL32(92, 190, 211, alpha));
        if (settings.enabled(drg::health[1])) {
            const auto label = std::to_string(healthPercent) + "%";
            draw->AddText(ImVec2(x + w + unit * .5f, y - unit * .4f), IM_COL32(240, 238, 225, alpha), label.c_str());
        }
    }

    std::string readouts;
    if (settings.enabled(drg::visuals[1])) {
        char fps[40]{};
        std::snprintf(fps, sizeof fps, "Preview %.0f FPS", ImGui::GetIO().Framerate);
        readouts = fps;
    }
    if (settings.enabled(drg::visuals[2])) {
        const auto& game = gameWindow();
        if (game && !game->minimized) {
            if (!readouts.empty()) readouts += "  |  ";
            readouts += std::to_string(game->width) + " x " + std::to_string(game->height);
        }
    }
    if (settings.enabled(drg::visuals[3])) {
        SYSTEMTIME local{};
        GetLocalTime(&local);
        char clock[16]{};
        std::snprintf(clock, sizeof clock, "%02u:%02u:%02u", static_cast<unsigned>(local.wHour),
            static_cast<unsigned>(local.wMinute), static_cast<unsigned>(local.wSecond));
        if (!readouts.empty()) readouts += "  |  ";
        readouts += clock;
    }
    if (settings.enabled(drg::visuals[0]))
        draw->AddText(ImVec2(start.x + unit, start.y + unit * .5f), IM_COL32(255, 194, 100, 255), "Boneforge");
    if (!readouts.empty())
        draw->AddText(ImVec2(start.x + unit, start.y + unit * 1.7f), IM_COL32(240, 238, 225, 255), readouts.c_str());
    draw->PopClipRect();
    if (settings.enabled(drg::health[0])) {
        ImGui::SetNextItemWidth(unit * 8);
        ImGui::SliderInt("Sample health", &healthPercent, 0, 100, "%d%%", ImGuiSliderFlags_AlwaysClamp);
        if (settings.enabled(drg::health[3])) {
            ImGui::SetNextItemWidth(unit * 8);
            ImGui::SliderInt("Sample shield", &shieldPercent, 0, 100, "%d%%", ImGuiSliderFlags_AlwaysClamp);
        }
        if (!healthVisible) ImGui::TextDisabled("Health bar hidden at full health.");
    }
}

void drawHudControls() {
    ImGui::SeparatorText("Crosshair");
    checkbox(profile, drg::crosshairEnabled);
    if (profile.enabled(drg::crosshairEnabled)) {
        checkbox(profile, drg::crosshairDot);
        checkbox(profile, drg::crosshairOutline);
        slider(profile, drg::crosshairSize);
        slider(profile, drg::crosshairThickness);
        slider(profile, drg::crosshairGap);
        colorPicker(profile, drg::crosshairColor);
        if (profile.enabled(drg::crosshairOutline)) {
            slider(profile, drg::crosshairOutlineThickness);
            colorPicker(profile, drg::crosshairOutlineColor);
        }
    }
    ImGui::SeparatorText("Health and shield");
    checkbox(profile, drg::health[0]);
    if (profile.enabled(drg::health[0])) {
        for (std::size_t i = 1; i < std::size(drg::health); ++i) checkbox(profile, drg::health[i]);
        const float stored = profile.healthOpacity();
        float opacity = std::isfinite(stored) && stored >= 10 && stored <= 100 ? stored : 100.f;
        ImGui::SetNextItemWidth(ImGui::GetFontSize() * 6);
        if (ImGui::SliderFloat("Health bar opacity", &opacity, 10, 100, "%.0f%%", ImGuiSliderFlags_AlwaysClamp))
            profile.setHealthOpacity(opacity);
    }
    ImGui::SeparatorText("Overlay readouts");
    for (auto field : drg::visuals) checkbox(profile, field);
}

void drawHud() {
    if (ImGui::GetContentRegionAvail().x >= 39 * ImGui::GetFontSize()) {
        if (ImGui::BeginTable("HUD layout", 2, ImGuiTableFlags_SizingStretchSame)) {
            ImGui::TableNextColumn();
            drawHudControls();
            ImGui::TableNextColumn();
            sampleHud(profile);
            ImGui::EndTable();
        }
    } else {
        sampleHud(profile);
        drawHudControls();
    }
}

void drawFeatures() {
    ImGui::SeparatorText("In the profile editor");
    ImGui::BulletText("HUD"); ImGui::TextWrapped("Crosshair, health and shield bars, watermark, FPS, resolution and clock.");
    ImGui::BulletText("Controls"); ImGui::TextWrapped("Rebind the preview menu and close keys, or edit bindings in an imported DRG version 3 profile.");
    ImGui::BulletText("Game"); ImGui::TextWrapped("Live window status and client size from Windows.");
    ImGui::SeparatorText("Candidates for the in-game menu");
    ImGui::TextWrapped("Crew roster with class, health and shield. Mission HUD with objectives and resource counters.");
    ImGui::SeparatorText("Original DLL");
    ImGui::TextWrapped("These recovered tab names describe the Obsidian420 menu. Their gameplay controls still live in the original DLL.");
    if (ImGui::BeginTable("original tabs", 3)) {
        for (auto tab : drg::tabs) {
            ImGui::TableNextColumn();
            ImGui::TextUnformatted(tab.data(), tab.data() + tab.size());
        }
        ImGui::EndTable();
    }
}

void drawGame() {
    const auto& game = gameWindow();
    ImGui::SeparatorText("Deep Rock Galactic window");
    if (!game) {
        ImGui::TextWrapped("Waiting for Deep Rock Galactic to open.");
    } else if (game->minimized) {
        ImGui::TextUnformatted("Minimized");
    } else {
        ImGui::Text("Client area   %ld x %ld px", game->width, game->height);
    }
    ImGui::TextDisabled("Window size excludes render scaling.");
    ImGui::SeparatorText("Live HUD");
    if (ImGui::Checkbox("Show crosshair on the focused game", &overlayEnabled)) overlayFailed = false;
    if (ImGui::Checkbox("Show readouts on the focused game", &readoutsEnabled)) overlayFailed = false;
    if (!profile.isLegacy()) {
        int corner = static_cast<int>(profile.readoutCorner());
        ImGui::SetNextItemWidth(ImGui::GetFontSize() * 12);
        if (ImGui::Combo("Readout position", &corner, drg::readoutCorners, std::size(drg::readoutCorners)))
            profile.setReadoutCorner(static_cast<drg::ReadoutCorner>(corner));
    }
    ImGui::TextWrapped("Uses your HUD preset. Switch to DRG in windowed or borderless mode.");
    if (overlayEnabled && !profile.enabled(drg::crosshairEnabled))
        ImGui::TextDisabled("Enable Show crosshair on the HUD page.");
    if (readoutsEnabled && !profile.enabled(drg::visuals[0]) && !profile.enabled(drg::visuals[2]) &&
        !profile.enabled(drg::visuals[3]))
        ImGui::TextDisabled("Enable the watermark, resolution, or clock on the HUD page.");
    if (overlayFailed) ImGui::TextWrapped("Windows could not open the live HUD.");
    if (overlayEnabled || readoutsEnabled) {
        if (ImGui::Button(hudPaused ? "Resume live HUD" : "Pause live HUD")) hudPaused = !hudPaused;
        ImGui::SameLine();
        ImGui::TextDisabled("Ctrl+Alt+Insert in DRG");
        if (hotkeyConflict) ImGui::TextWrapped("Ctrl+Alt+Insert was unavailable. Use the button above.");
    }
}
}

bool openInitialProfile(const wchar_t* path) {
    if (path && *path) {
        try {
            openProfile(path);
            return true;
        } catch (const std::exception& error) {
            status = error.what();
            return false;
        }
    }
    try {
        const auto previous = lastPreset();
        if (!previous.empty()) openProfile(previous, true);
    } catch (const std::exception&) {
        status = "Could not reopen the last HUD preset. Using defaults.";
    }
    return true;
}

void updateHudOverlay(HWND window) {
    static ULONGLONG refreshAt = 0;
    const auto now = GetTickCount64();
    if (now < refreshAt) return;
    refreshAt = now + 50;
    const auto game = overlayEnabled || readoutsEnabled ? drg::focusedGameBounds() : std::nullopt;
    updateHudHotkey(window, game.has_value());
    if (!hudOverlay.update(profile, overlayEnabled && !hudPaused, readoutsEnabled && !hudPaused, game)) {
        hudOverlay.close();
        overlayEnabled = readoutsEnabled = false;
        updateHudHotkey(window, false);
        overlayFailed = true;
    }
}

bool handleHudHotkey(WPARAM id) {
    if (!hotkeyRegistered || id != hudHotkey || !drg::focusedGameBounds()) return false;
    hudPaused = !hudPaused;
    return true;
}

void closeHudOverlay(HWND window) {
    updateHudHotkey(window, false);
    if (hudHotkey) GlobalDeleteAtom(hudHotkey);
    hudHotkey = 0;
    hudOverlay.close();
}

void enableHudOverlay(bool readouts) {
    overlayEnabled = true;
    readoutsEnabled = readouts;
}

bool handlePreviewKey(HWND window, WPARAM rawKey, LPARAM state) {
    if (GetFocus() != window || (state & (1L << 30)) || !ImGui::GetCurrentContext() ||
        (GetKeyState(VK_CONTROL) & 0x8000) || (GetKeyState(VK_SHIFT) & 0x8000) ||
        (GetKeyState(VK_LWIN) & 0x8000) || (GetKeyState(VK_RWIN) & 0x8000))
        return false;
    const auto key = static_cast<std::uint32_t>(rawKey);
    if (captureKey) {
        if (key == VK_ESCAPE) {
            captureKey.reset();
            status.clear();
        } else if (!drg::isPreviewKey(key)) {
            status = "Use a letter, number, function key, or navigation key. Esc cancels.";
        } else {
            const auto other = *captureKey == drg::Binding::Menu ? drg::Binding::Unload : drg::Binding::Menu;
            if (key == previewKey(other)) {
                status = "Choose a different key for each action.";
            } else {
                profile.setKey(*captureKey, static_cast<std::uint8_t>(key));
                captureKey.reset();
                status.clear();
            }
        }
        return true;
    }
    if (ImGui::GetIO().WantTextInput) return false;
    if (key == previewKey(drg::Binding::Menu)) {
        menuVisible = !menuVisible;
        return true;
    }
    if (key == previewKey(drg::Binding::Unload)) {
        PostMessageW(window, WM_CLOSE, 0, 0);
        return true;
    }
    return false;
}

void drawProfileEditor(HWND window) {
    const auto* view = ImGui::GetMainViewport();
    ImGui::SetNextWindowPos(view->WorkPos);
    ImGui::SetNextWindowSize(view->WorkSize);
    ImGui::Begin("Boneforge DRG", nullptr, ImGuiWindowFlags_NoTitleBar | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoResize | ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_NoCollapse);
    ImGui::PushFont(nullptr, 28);
    ImGui::TextUnformatted("Boneforge");
    ImGui::PopFont();
    ImGui::TextColored(ImVec4(.98f, .73f, .31f, 1), "DEEP ROCK GALACTIC  /  PROFILE EDITOR");
    ImGui::Spacing();
    if (!menuVisible) {
        if (ImGui::Button("Show menu")) menuVisible = true;
        ImGui::SameLine();
        ImGui::TextDisabled("%s", drg::keyName(previewKey(drg::Binding::Menu)).c_str());
        ImGui::End();
        return;
    }
    try {
        if (ImGui::Button("Open file")) {
            auto path = chooseFile(window, false);
            if (!path.empty()) openProfile(path);
        }
        ImGui::SameLine();
        if (ImGui::Button("Save a copy")) {
            auto path = chooseFile(window, true, profile.isLegacy());
            if (!path.empty()) {
                profile.saveCopy(path);
                status = "Saved " + path.filename().u8string();
                if (!profile.isLegacy()) {
                    filename = path.filename().u8string();
                    status = rememberPreset(path) ? "Preset saved." :
                        "Preset saved. Windows could not remember it for next launch.";
                }
            }
        }
        if (profile.isLegacy()) {
            ImGui::SameLine();
            if (ImGui::Button("Export HUD preset")) {
                auto path = chooseFile(window, true);
                if (!path.empty()) {
                    profile.savePresetCopy(path);
                    status = "Exported " + path.filename().u8string();
                }
            }
        }
    } catch (const std::exception& error) { status = error.what(); }
    ImGui::TextWrapped("%s", filename.c_str());
    if (!status.empty()) ImGui::TextWrapped("%s", status.c_str());
    bool controlsVisible = false;
    if (ImGui::BeginTabBar("Workspace")) {
        if (ImGui::BeginTabItem("HUD")) {
            drawHud();
            ImGui::EndTabItem();
        }
        if (ImGui::BeginTabItem("Controls")) {
            controlsVisible = true;
            if (profile.isLegacy()) {
                keyPicker("Menu key", profile, drg::Binding::Menu);
                keyPicker("Unload key", profile, drg::Binding::Unload);
                checkbox(profile, drg::autoSave);
            } else {
                drawPreviewKey("Show or hide menu", drg::Binding::Menu);
                drawPreviewKey("Close preview", drg::Binding::Unload);
                ImGui::TextWrapped("Click a key to rebind it. Esc cancels. Keys work while this window has focus.");
            }
            ImGui::EndTabItem();
        }
        if (ImGui::BeginTabItem("Game")) {
            drawGame();
            ImGui::EndTabItem();
        }
        if (ImGui::BeginTabItem("Feature list")) {
            drawFeatures();
            ImGui::EndTabItem();
        }
        ImGui::EndTabBar();
    }
    if (!controlsVisible) captureKey.reset();
    ImGui::End();
}
