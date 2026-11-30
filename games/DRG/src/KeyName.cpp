#include "Profile.h"
#include <windows.h>
#include <cstdio>

namespace drg {
bool isPreviewKey(std::uint32_t key) {
    return (key >= VK_F1 && key <= VK_F24) || (key >= 'A' && key <= 'Z') ||
        (key >= '0' && key <= '9') || (key >= VK_NUMPAD0 && key <= VK_NUMPAD9) ||
        key == VK_INSERT || key == VK_DELETE || key == VK_HOME || key == VK_END ||
        key == VK_PRIOR || key == VK_NEXT;
}

std::string keyName(std::uint32_t key) {
    switch (key) {
    case 0x00: return "Not Set";
    case 0x01: return "LMouse";
    case 0x02: return "RMouse";
    case 0x03: return "Break";
    case 0x04: return "MMouse";
    case 0x05: return "Mouse4";
    case 0x06: return "Mouse5";
    case 0x08: return "Backspace";
    case 0x09: return "Tab";
    case 0x0c: return "Clear";
    case 0x0d: return "Enter";
    case 0x10: return "Shift";
    case 0x11: return "Ctrl";
    case 0x12: return "Alt";
    case 0x13: return "Pause";
    case 0x14: return "CapsLock";
    case 0x1b: return "Esc";
    case 0x20: return "Space";
    case 0x21: return "PageUp";
    case 0x22: return "PageDown";
    case 0x23: return "End";
    case 0x24: return "Home";
    case 0x25: return "Left";
    case 0x26: return "Up";
    case 0x27: return "Right";
    case 0x28: return "Down";
    case 0x29: return "Select";
    case 0x2a: return "Print";
    case 0x2c: return "PrintScreen";
    case 0x2d: return "Insert";
    case 0x2e: return "Delete";
    case 0x2f: return "Help";
    case 0x5b: return "LWin";
    case 0x5c: return "RWin";
    case 0x5d: return "Menu Key";
    case 0x5f: return "Sleep";
    case 0x6a: return "Num *";
    case 0x6b: return "Num +";
    case 0x6c: return "Num Separator";
    case 0x6d: return "Num -";
    case 0x6e: return "Num .";
    case 0x6f: return "Num /";
    case 0x90: return "NumLock";
    case 0x91: return "ScrollLock";
    case 0xa0: return "LShift";
    case 0xa1: return "RShift";
    case 0xa2: return "LCtrl";
    case 0xa3: return "RCtrl";
    case 0xa4: return "LAlt";
    case 0xa5: return "RAlt";
    case 0xa6: return "Browser Back";
    case 0xa7: return "Browser Forward";
    case 0xa8: return "Browser Refresh";
    case 0xa9: return "Browser Stop";
    case 0xaa: return "Browser Search";
    case 0xab: return "Browser Favorites";
    case 0xac: return "Browser Home";
    case 0xad: return "Volume Mute";
    case 0xae: return "Volume Down";
    case 0xaf: return "Volume Up";
    case 0xb0: return "Next Track";
    case 0xb1: return "Previous Track";
    case 0xb2: return "Media Stop";
    case 0xb3: return "Play/Pause";
    case 0xb4: return "Mail";
    case 0xb5: return "Media Select";
    case 0xb6: return "App 1";
    case 0xb7: return "App 2";
    case 0xba: return ";";
    case 0xbb: return "=";
    case 0xbc: return ",";
    case 0xbd: return "-";
    case 0xbe: return ".";
    case 0xbf: return "/";
    case 0xc0: return "`";
    case 0xdb: return "[";
    case 0xdc: return "\\";
    case 0xdd: return "]";
    case 0xde: return "\'";
    case 0xdf: return "OEM 8";
    case 0xe2: return "< >";
    }
    if ((key >= 'A' && key <= 'Z') || (key >= '0' && key <= '9'))
        return std::string(1, static_cast<char>(key));
    if (key >= VK_NUMPAD0 && key <= VK_NUMPAD9) return "Num " + std::to_string(key - VK_NUMPAD0);
    if (key >= VK_F1 && key <= VK_F24) return "F" + std::to_string(key - VK_F1 + 1);

    const auto scan = MapVirtualKeyA(key, MAPVK_VK_TO_VSC);
    char name[64]{};
    if (scan && GetKeyNameTextA(static_cast<LONG>(scan << 16), name, sizeof name) > 0) return name;
    std::snprintf(name, sizeof name, "Key 0x%02X", key);
    return name;
}
}
