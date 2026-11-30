#include "Profile.h"
#include <windows.h>
#include <algorithm>
#include <fstream>
#include <iostream>
#include <iterator>
#include <stdexcept>
#include <string>
#include <vector>

namespace fs = std::filesystem;
using Bytes = std::vector<std::uint8_t>;

void require(bool passed, const char* message) {
    if (!passed) throw std::runtime_error(message);
}
template<class Action> void mustReject(Action action) {
    try { action(); } catch (const std::exception&) { return; }
    throw std::runtime_error("Invalid input was accepted");
}
void writeBytes(const fs::path& p, const Bytes& data) {
    std::ofstream file(p, std::ios::binary);
    file.exceptions(std::ios::badbit | std::ios::failbit);
    file.write(reinterpret_cast<const char*>(data.data()), data.size());
}
Bytes readBytes(const fs::path& p) {
    std::ifstream file(p, std::ios::binary);
    return {std::istreambuf_iterator<char>(file), std::istreambuf_iterator<char>()};
}
int main() {
    auto dir = fs::temp_directory_path() / ("DRG-profile-check-" + std::to_string(GetCurrentProcessId())
                                           + "-" + std::to_string(GetTickCount64()));
    if (!fs::create_directory(dir)) return 1;
    try {
        const auto input = dir / "original.bin", copy = dir / "changed.bin";
        Bytes original = {'D','R','G','1',3,0,0,0,0x52,0x1b,0,0};
        while (original.size() < 7006) original.push_back(static_cast<std::uint8_t>(original.size() * 29));
        writeBytes(input, original);
        auto p = drg::Profile::read(input);
        require(p.isLegacy(), "Original profile misidentified");
        p.saveCopy(dir / "roundtrip.bin");
        require(readBytes(dir / "roundtrip.bin") == original, "Untouched bytes changed");
        p.set(drg::visuals[0], false);
        p.set(drg::health[0], true);
        p.setHealthOpacity(50);
        p.set(drg::crosshairEnabled, true);
        p.set(drg::crosshairDot, false);
        p.set(drg::crosshairOutline, true);
        p.set(drg::crosshairSize, 16.f);
        p.set(drg::crosshairThickness, 2.f);
        p.set(drg::crosshairGap, 4.f);
        p.set(drg::crosshairOutlineThickness, 1.f);
        p.set(drg::crosshairColor, {1.f, .5f, 0.f, 1.f});
        p.setKey(drg::Binding::Menu, 0x78);
        p.setKey(drg::Binding::Unload, 0x23);
        p.saveCopy(copy);
        Bytes expected = original;
        expected[12 + 3] = 0;
        expected[12 + 0x05] = 1;
        expected[12 + 0x1a] = 0;
        expected[12 + 0x1b] = 1;
        const std::uint8_t reticle[] = {
            0, 0, 0x80, 0x41, 0, 0, 0, 0x40, 0, 0, 0x80, 0x40, 0, 0, 0x80, 0x3f
        };
        std::copy(std::begin(reticle), std::end(reticle), expected.begin() + 12 + 0x0a);
        const std::uint8_t rgba[] = {
            0, 0, 0x80, 0x3f, 0, 0, 0, 0x3f, 0, 0, 0, 0, 0, 0, 0x80, 0x3f
        };
        std::copy(std::begin(rgba), std::end(rgba), expected.begin() + 12 + 0x1c);
        expected[12 + 0x3c] = 1;
        const std::uint8_t half[] = {0, 0, 0x48, 0x42};
        std::copy(std::begin(half), std::end(half), expected.begin() + 12 + 0x40);
        const std::uint8_t keys[] = {0x23, 0, 0, 0, 0x78, 0, 0, 0};
        std::copy(std::begin(keys), std::end(keys), expected.begin() + 12 + 0x1950);
        require(readBytes(copy) == expected, "An edit changed the wrong bytes");
        require(drg::Profile::read(copy).healthOpacity() == 50, "Opacity did not round trip");
        require(drg::Profile::read(copy).get(drg::crosshairSize) == 16, "Crosshair size did not round trip");
        require(drg::Profile::read(copy).get(drg::crosshairColor)[1] == .5f, "Crosshair color did not round trip");
        mustReject([&] { p.set(drg::crosshairSize, 21.f); });
        require(drg::keyName(drg::Profile::read(copy).key(drg::Binding::Menu)) == "F9", "Menu key mismatch");
        require(drg::keyName(0x23) == "End" && drg::keyName(0x2d) == "Insert" &&
                drg::keyName(0x60) == "Num 0" && drg::keyName(0x5a) == "Z", "Key labels differ");
        mustReject([&] { p.saveCopy(input); });
        require(readBytes(input) == original, "Source overwritten");
        const auto nativePath = dir / "preset.bfh", exportPath = dir / "export.bfh";
        const auto previousPath = dir / "v1.bfh";
        auto native = drg::Profile::newPreset();
        require(!native.isLegacy() && native.enabled(drg::crosshairEnabled), "Preset defaults missing");
        native.set(drg::crosshairGap, 7.25f);
        native.set(drg::crosshairColor, {1.f, 0.5f, 0.25f, 1.f});
        native.setKey(drg::Binding::Menu, VK_F9);
        native.setKey(drg::Binding::Unload, VK_F10);
        native.setReadoutCorner(drg::ReadoutCorner::BottomRight);
        native.saveCopy(nativePath);
        const auto restored = drg::Profile::read(nativePath);
        require(!restored.isLegacy() && restored.get(drg::crosshairGap) == 7.25f &&
                restored.get(drg::crosshairColor) == native.get(drg::crosshairColor),
                "Preset settings did not round trip");
        require(restored.key(drg::Binding::Menu) == VK_F9 && restored.key(drg::Binding::Unload) == VK_F10,
                "Preset hotkeys did not round trip");
        require(restored.readoutCorner() == drg::ReadoutCorner::BottomRight, "Readout corner did not round trip");
        const char previous[] = "BoneforgeDRG-HUD 1\n1 1 1 1 1 0 1 0 0 1 0\n5 1.5 3 1\n1 .77 .38 1\n0 0 0 1\n100\n";
        writeBytes(previousPath, Bytes(previous, previous + sizeof previous - 1));
        const auto migrated = drg::Profile::read(previousPath);
        require(!migrated.isLegacy() && migrated.key(drg::Binding::Menu) == VK_INSERT &&
                migrated.key(drg::Binding::Unload) == VK_END &&
                migrated.readoutCorner() == drg::ReadoutCorner::TopLeft, "Version 1 preset defaults did not migrate");
        const char versionTwo[] = "BoneforgeDRG-HUD 2\n1 1 1 1 1 0 1 0 0 1 0\n5 1.5 3 1\n1 .77 .38 1\n0 0 0 1\n100\n120 121\n";
        writeBytes(previousPath, Bytes(versionTwo, versionTwo + sizeof versionTwo - 1));
        const auto migratedTwo = drg::Profile::read(previousPath);
        require(migratedTwo.key(drg::Binding::Menu) == VK_F9 && migratedTwo.key(drg::Binding::Unload) == VK_F10 &&
                migratedTwo.readoutCorner() == drg::ReadoutCorner::TopLeft, "Version 2 preset defaults did not migrate");
        mustReject([&] { native.saveCopy(nativePath); });
        p.savePresetCopy(exportPath);
        auto exported = drg::Profile::read(exportPath);
        require(!exported.isLegacy() && exported.get(drg::crosshairSize) == 16 &&
                exported.enabled(drg::health[0]) && exported.healthOpacity() == 50, "Legacy HUD export mismatch");
        auto malformed = readBytes(nativePath);
        malformed.push_back('?');
        writeBytes(nativePath, malformed);
        mustReject([&] { drg::Profile::read(nativePath); });
        const char duplicate[] = "BoneforgeDRG-HUD 2\n1 1 1 1 1 0 1 0 0 1 0\n5 1.5 3 1\n1 .77 .38 1\n0 0 0 1\n100\n120 120\n";
        writeBytes(nativePath, Bytes(duplicate, duplicate + sizeof duplicate - 1));
        mustReject([&] { drg::Profile::read(nativePath); });
        const char invalidCorner[] = "BoneforgeDRG-HUD 3\n1 1 1 1 1 0 1 0 0 1 0\n5 1.5 3 1\n1 .77 .38 1\n0 0 0 1\n100\n120 121\n4\n";
        writeBytes(nativePath, Bytes(invalidCorner, invalidCorner + sizeof invalidCorner - 1));
        mustReject([&] { drg::Profile::read(nativePath); });
        mustReject([&] { p.setHealthOpacity(9); });
        auto bad = original;
        bad[4] = 4;
        writeBytes(input, bad);
        mustReject([&] { drg::Profile::read(input); });
        original.pop_back();
        writeBytes(input, original);
        mustReject([&] { drg::Profile::read(input); });
        for (auto name : {"original.bin", "roundtrip.bin", "changed.bin", "preset.bfh", "export.bfh", "v1.bfh"}) fs::remove(dir / name);
        fs::remove(dir);
        std::cout << "Profile checks passed\n";
    } catch (const std::exception& e) {
        std::cerr << e.what() << " (" << dir << ")\n";
        return 1;
    }
}
