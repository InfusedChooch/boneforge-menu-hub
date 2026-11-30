#pragma once
#include <array>
#include <cstddef>
#include <cstdint>
#include <filesystem>
#include <string>
#include <string_view>

namespace drg {
struct Flag { const char* label; std::size_t offset; };
struct Slider { const char* label; std::size_t offset; float min, max, fallback; };
using Rgba = std::array<float, 4>;
struct Color { const char* label; std::size_t offset; Rgba fallback; };
inline constexpr Flag visuals[] = {
    {"Show Watermark", 3}, {"Show FPS", 0}, {"Show Resolution", 1}, {"Show Time", 2}
};
inline constexpr Flag health[] = {
    {"Draw Health Bar", 0x3c}, {"Draw Health Bar Percentage", 0x3d},
    {"Hide at Full Health", 0x3e}, {"Shield Bar", 0x3f}
};
inline constexpr Flag autoSave{"Auto-save", 0x50};
inline constexpr Flag crosshairEnabled{"Show crosshair", 0x05};
inline constexpr Flag crosshairDot{"Center dot", 0x1a};
inline constexpr Flag crosshairOutline{"Outline", 0x1b};
inline constexpr Slider crosshairSize{"Size", 0x0a, 1.f, 20.f, 5.f};
inline constexpr Slider crosshairThickness{"Thickness", 0x0e, .5f, 5.f, 1.5f};
inline constexpr Slider crosshairGap{"Gap", 0x12, 0.f, 10.f, 3.f};
inline constexpr Slider crosshairOutlineThickness{"Outline thickness", 0x16, .5f, 3.f, 1.f};
inline constexpr Color crosshairColor{"Crosshair color", 0x1c, {0.f, 1.f, 0.f, 1.f}};
inline constexpr Color crosshairOutlineColor{"Outline color", 0x2c, {0.f, 0.f, 0.f, 1.f}};
enum class Binding : std::size_t { Unload = 0x1950, Menu = 0x1954 };
enum class ReadoutCorner { TopLeft, TopRight, BottomLeft, BottomRight };
inline constexpr const char* readoutCorners[] = {"Top left", "Top right", "Bottom left", "Bottom right"};
inline constexpr std::uint8_t defaultMenuKey = 0x2d, defaultCloseKey = 0x23;
std::string keyName(std::uint32_t key);
bool isPreviewKey(std::uint32_t key);
inline constexpr std::array<std::string_view, 15> tabs{
    "ESP", "World", "Aimbot", "Weapons", "Radar", "Player", "Classes", "Mission",
    "Fun", "Progression", "Teleport", "Camera", "Filters", "Warning", "Misc"
};

class Profile {
public:
    static Profile newPreset();
    static Profile read(const std::filesystem::path& path);
    bool isLegacy() const { return legacy; }
    void saveCopy(const std::filesystem::path& path) const;
    void savePresetCopy(const std::filesystem::path& path) const;
    bool enabled(Flag flag) const;
    void set(Flag flag, bool value);
    float get(Slider field) const;
    void set(Slider field, float value);
    Rgba get(Color field) const;
    void set(Color field, Rgba value);
    float healthOpacity() const;
    void setHealthOpacity(float value);
    std::uint32_t key(Binding binding) const;
    void setKey(Binding binding, std::uint8_t key);
    ReadoutCorner readoutCorner() const { return corner; }
    void setReadoutCorner(ReadoutCorner value) { corner = value; }
private:
    Profile() = default;
    static Profile readPreset(std::istream& file);
    bool legacy = false;
    ReadoutCorner corner = ReadoutCorner::TopLeft;
    static constexpr std::size_t header = 12, payload = 0x1b52;
    std::array<std::uint8_t, header + payload> bytes{};
};
}
