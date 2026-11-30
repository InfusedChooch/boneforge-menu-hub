#include "Profile.h"
#include <windows.h>
#include <cmath>
#include <cstring>
#include <fstream>
#include <iomanip>
#include <limits>
#include <locale>
#include <sstream>
#include <stdexcept>
#include <system_error>

namespace drg {
namespace {
constexpr char presetHeader[] = "BoneforgeDRG-HUD 3";
constexpr char shortcutsPresetHeader[] = "BoneforgeDRG-HUD 2";
constexpr char firstPresetHeader[] = "BoneforgeDRG-HUD 1";
constexpr Flag presetFlags[] = {
    crosshairEnabled, crosshairDot, crosshairOutline, health[0], health[1], health[2], health[3],
    visuals[0], visuals[1], visuals[2], visuals[3]
};
constexpr Slider presetSliders[] = {
    crosshairSize, crosshairThickness, crosshairGap, crosshairOutlineThickness
};
constexpr Color presetColors[] = {crosshairColor, crosshairOutlineColor};

void writeNewFile(const std::filesystem::path& path, const void* data, DWORD size) {
    HANDLE file = CreateFileW(path.c_str(), GENERIC_WRITE | DELETE, 0, nullptr, CREATE_NEW,
                              FILE_ATTRIBUTE_NORMAL, nullptr);
    if (file == INVALID_HANDLE_VALUE)
        throw std::system_error(GetLastError(), std::system_category(), "Choose a new filename");
    DWORD written = 0;
    bool ok = WriteFile(file, data, size, &written, nullptr) && written == size && FlushFileBuffers(file);
    if (!ok) {
        FILE_DISPOSITION_INFO discard{TRUE};
        SetFileInformationByHandle(file, FileDispositionInfo, &discard, sizeof discard);
    }
    CloseHandle(file);
    if (!ok) throw std::runtime_error("Could not finish writing the file.");
}
}

Profile Profile::newPreset() {
    Profile profile;
    profile.set(crosshairEnabled, true);
    profile.set(crosshairDot, true);
    profile.set(crosshairOutline, true);
    profile.set(health[0], true);
    profile.set(health[1], true);
    profile.set(health[3], true);
    profile.set(visuals[2], true);
    profile.setHealthOpacity(100.f);
    for (auto field : presetSliders) profile.set(field, field.fallback);
    profile.set(crosshairColor, {1.f, .77f, .38f, 1.f});
    profile.set(crosshairOutlineColor, crosshairOutlineColor.fallback);
    profile.setKey(Binding::Menu, defaultMenuKey);
    profile.setKey(Binding::Unload, defaultCloseKey);
    return profile;
}

Profile Profile::read(const std::filesystem::path& path) {
    Profile profile;
    std::ifstream file(path, std::ios::binary);
    char magic[4];
    if (!file.read(magic, sizeof magic))
        throw std::runtime_error("Could not open a Boneforge HUD preset or a DRG version 3 profile.");
    file.seekg(0);
    if (std::memcmp(magic, "DRG1", sizeof magic) != 0) return readPreset(file);
    if (!file.read(reinterpret_cast<char*>(profile.bytes.data()), profile.bytes.size()) ||
        file.peek() != std::char_traits<char>::eof() || file.bad())
        throw std::runtime_error("Expected a complete 7006-byte DRG profile.");
    const std::uint8_t expected[] = {'D','R','G','1',3,0,0,0,0x52,0x1b,0,0};
    if (std::memcmp(profile.bytes.data(), expected, sizeof expected) != 0)
        throw std::runtime_error("Unsupported profile header. This editor supports the recovered version 3 layout.");
    profile.legacy = true;
    return profile;
}

Profile Profile::readPreset(std::istream& file) {
    // Version 1 fits in a few short lines. Cap reads before parsing user files.
    char text[512];
    file.read(text, sizeof text);
    if (!file.eof() || file.bad())
        throw std::runtime_error("Invalid Boneforge HUD preset size.");
    std::istringstream input(std::string(text, static_cast<std::size_t>(file.gcount())));
    input.imbue(std::locale::classic());
    std::string version;
    std::getline(input, version);
    if (!version.empty() && version.back() == '\r') version.pop_back();
    if (version != presetHeader && version != shortcutsPresetHeader && version != firstPresetHeader)
        throw std::runtime_error("Unsupported Boneforge HUD preset version.");

    Profile profile = newPreset();
    for (auto field : presetFlags) {
        int value = -1;
        if (!(input >> value) || (value != 0 && value != 1))
            throw std::runtime_error("Invalid HUD preset toggle.");
        profile.set(field, value != 0);
    }
    for (auto field : presetSliders) {
        float value = 0.f;
        if (!(input >> value)) throw std::runtime_error("Invalid HUD preset slider.");
        profile.set(field, value);
    }
    for (auto field : presetColors) {
        Rgba value{};
        for (auto& channel : value) {
            if (!(input >> channel)) throw std::runtime_error("Invalid HUD preset color.");
        }
        profile.set(field, value);
    }
    float opacity = 0.f;
    if (!(input >> opacity)) throw std::runtime_error("Invalid HUD preset opacity.");
    profile.setHealthOpacity(opacity);
    if (version != firstPresetHeader) {
        unsigned menuKey = 0, closeKey = 0;
        if (!(input >> menuKey >> closeKey) || menuKey == closeKey ||
            !isPreviewKey(menuKey) || !isPreviewKey(closeKey))
            throw std::runtime_error("Invalid HUD preset key bindings.");
        profile.setKey(Binding::Menu, static_cast<std::uint8_t>(menuKey));
        profile.setKey(Binding::Unload, static_cast<std::uint8_t>(closeKey));
    }
    if (version == presetHeader) {
        unsigned corner = 0;
        if (!(input >> corner) || corner >= std::size(readoutCorners))
            throw std::runtime_error("Invalid HUD readout position.");
        profile.setReadoutCorner(static_cast<ReadoutCorner>(corner));
    }
    input >> std::ws;
    if (!input.eof()) throw std::runtime_error("Unexpected data after HUD preset.");
    return profile;
}

bool Profile::enabled(Flag flag) const { return bytes.at(header + flag.offset) != 0; }
void Profile::set(Flag flag, bool value) { bytes.at(header + flag.offset) = value; }

float Profile::get(Slider field) const {
    float value;
    std::memcpy(&value, &bytes.at(header + field.offset), sizeof value);
    return std::isfinite(value) && value >= field.min && value <= field.max ? value : field.fallback;
}

void Profile::set(Slider field, float value) {
    if (!std::isfinite(value) || value < field.min || value > field.max)
        throw std::invalid_argument("Value outside the supported settings range.");
    std::memcpy(&bytes.at(header + field.offset), &value, sizeof value);
}

Rgba Profile::get(Color field) const {
    Rgba value;
    std::memcpy(value.data(), &bytes.at(header + field.offset), value.size() * sizeof(float));
    for (auto channel : value) {
        if (!std::isfinite(channel) || channel < 0.f || channel > 1.f) return field.fallback;
    }
    return value;
}

void Profile::set(Color field, Rgba value) {
    for (auto channel : value) {
        if (!std::isfinite(channel) || channel < 0.f || channel > 1.f)
            throw std::invalid_argument("Color channels must be between 0 and 1.");
    }
    std::memcpy(&bytes.at(header + field.offset), value.data(), value.size() * sizeof(float));
}

float Profile::healthOpacity() const {
    float value;
    std::memcpy(&value, bytes.data() + header + 0x40, sizeof value);
    return value;
}

void Profile::setHealthOpacity(float value) {
    if (!std::isfinite(value) || value < 10 || value > 100)
        throw std::invalid_argument("Health bar opacity must be between 10 and 100 percent.");
    std::memcpy(bytes.data() + header + 0x40, &value, sizeof value);
}

std::uint32_t Profile::key(Binding binding) const {
    std::uint32_t value;
    std::memcpy(&value, bytes.data() + header + static_cast<std::size_t>(binding), sizeof value);
    return value;
}

void Profile::setKey(Binding binding, std::uint8_t key) {
    const std::uint32_t value = key;
    std::memcpy(bytes.data() + header + static_cast<std::size_t>(binding), &value, sizeof value);
}

void Profile::saveCopy(const std::filesystem::path& path) const {
    if (legacy) writeNewFile(path, bytes.data(), static_cast<DWORD>(bytes.size()));
    else savePresetCopy(path);
}

void Profile::savePresetCopy(const std::filesystem::path& path) const {
    std::ostringstream output;
    output.imbue(std::locale::classic());
    output << presetHeader << '\n' << std::setprecision(std::numeric_limits<float>::max_digits10);
    for (auto field : presetFlags) output << enabled(field) << ' ';
    output << '\n';
    for (auto field : presetSliders) output << get(field) << ' ';
    output << '\n';
    for (auto field : presetColors) {
        for (auto channel : get(field)) output << channel << ' ';
        output << '\n';
    }
    const float opacity = healthOpacity();
    output << (std::isfinite(opacity) && opacity >= 10.f && opacity <= 100.f ? opacity : 100.f) << '\n';
    output << (legacy ? defaultMenuKey : key(Binding::Menu)) << ' '
           << (legacy ? defaultCloseKey : key(Binding::Unload)) << '\n';
    output << static_cast<int>(readoutCorner()) << '\n';
    const auto text = output.str();
    writeNewFile(path, text.data(), static_cast<DWORD>(text.size()));
}
}
