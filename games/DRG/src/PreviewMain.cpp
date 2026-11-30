#include "BoneforgeDRG.h"
#include <cstdio>
#include <cwchar>

int wmain(int argc, wchar_t** argv) {
    const bool crosshair = argc > 1 && std::wcscmp(argv[1], L"--crosshair") == 0;
    const bool hud = argc > 1 && std::wcscmp(argv[1], L"--hud") == 0;
    const int fileIndex = crosshair || hud ? 2 : 1;
    if (argc > fileIndex + 1) {
        std::fputs("Usage: DRGProfileEditor.exe [--crosshair | --hud] [profile.bin | preset.bfh]\n", stderr);
        return 2;
    }
    const auto path = argc > fileIndex ? argv[fileIndex] : nullptr;
    if (hud) return BoneforgeDRG_RunHud(path);
    return crosshair ? BoneforgeDRG_RunCrosshair(path) : BoneforgeDRG_RunPreview(path);
}
