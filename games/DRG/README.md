# Boneforge for Deep Rock Galactic

The Boneforge menu has **HUD**, **Controls**, **Game**, and **Feature list** pages. The HUD sample previews the crosshair and health and shield bars. It also shows the local clock, Boneforge's own frame rate, watermark, and the running game's client area when enabled. Open **Game** to see the live window size. Internal render scaling can differ. [Full feature list](FEATURES.md)

The Windows build produces `BoneforgeDRG.dll` from source. It contains the menu, profile codec, and Windows overlay. Run it with `DRGProfileEditor.exe` from the same folder. The build and overlay work independently of Cheat Engine, the original DLL, and game mod packages.

**Project status.** The standalone Windows HUD is usable today. The longer-term goal is a source-owned in-game DLL with feature parity or a working conversion of the CE table into a DLL. Live crew and mission data and gameplay controls are still open. [Feature inventory](FEATURES.md)

## Build and use the profile editor

Use Windows x64, CMake 3.24+, and Visual Studio 2022 with Desktop development with C++. From the hub root:

```powershell
git submodule update --init -- games/no-mans-sky/external/imgui
Set-Location games/DRG
cmake -S . -B build -G "Visual Studio 17 2022" -A x64
cmake --build build --config Release
ctest --test-dir build -C Release --output-on-failure
.\build\Release\DRGProfileEditor.exe
```

The editor starts with default HUD settings on first launch. Change them and choose **Save a copy** to create a `.bfh` file. Boneforge reopens the most recently opened or saved native preset on the next launch. **Open file** or a command-line path selects a different preset. A missing or invalid remembered file falls back to defaults.

The last preset path is stored per Windows user under `HKCU\Software\Boneforge\DRG` as `LastHudPreset`. The app opens that file for reading. Use **Save a copy** to persist further changes to a new file.

While the preview has focus, **Insert** toggles its menu and **End** closes the window. On **Controls**, click the shortcut you want to rebind, then press a key. Press **Esc** to cancel. Save a copy to keep these bindings in your `.bfh`. Version 1 presets load with Insert and End.

### Live game HUD

With Steam DRG running in windowed or borderless mode, open Boneforge's **Game** page. Enable **Show crosshair on the focused game**, **Show readouts on the focused game**, or both. The readouts use the watermark, window size, and clock preferences from **HUD**. The crosshair stays centered. Set **Readout position** to choose any corner of the game window, then save the preset to keep it. Version 1 and 2 presets open with the original upper-left position. Both overlays pass mouse input through and hide when DRG is minimized or another window has focus. Keep Boneforge open while playing.

Press **Ctrl+Alt+Insert** while DRG has focus to pause or resume both overlays without switching windows. The **Game** tab also has a pause and resume button. Boneforge releases the system shortcut when DRG loses focus.

Pass `--hud` to enable both overlays at launch, or `--crosshair` for the crosshair alone. You can also pass your preset path.

```powershell
.\build\Release\DRGProfileEditor.exe --hud "C:\path\to\your-preset.bfh"
```

**Open file** also accepts version 3 `.bin` profiles. The original menu looks under `%USERPROFILE%\Documents` for `DeepRockGalactic_Internal_Settings.bin` or `DeepRockGalactic_Internal_Settings_<name>.bin`. For those profiles, **Save a copy** preserves unmapped bytes and the **Controls** page edits their hotkeys and auto-save preference. **Export HUD preset** copies the mapped display settings into a Boneforge-owned file. The old profile remains on disk.

The standalone editor uses the hub's pinned Dear ImGui checkout. Its Win32/DX12 host is adapted from the Dear ImGui example. [License](src/LICENSE.imgui.txt)

The preview host calls `BoneforgeDRG_RunPreview` once on its main thread. The function owns the preview window and message loop and accepts an optional UTF-16 profile path. [DLL declaration](src/BoneforgeDRG.h)

## Legacy references

The local `Readme.txt` holds the original feature reference and is excluded from version control along with the original DLL and generated builds. The checked-in feature inventory summarizes that reference.

This project documents and partially reconstructs the native Windows menu credited in the supplied DLL to **Obsidian420**. The original renders with Dear ImGui 1.91.9 WIP (19186) on Win32 and DirectX 12. The reference fingerprint is SHA-256 `19e979974ab9a753ba6f04008e5d8de729dc740f8f477f9913573b37d7e26dc7`.

| What you want to change | Where to work | What you can verify |
| --- | --- | --- |
| Wording in an existing copy of the in-game menu | [Caption map](src/build_menu.py) and [overrides](src/captions.json) | Produces a copy of the supplied DLL. Empty overrides reproduce it byte for byte. |
| Display settings and hotkeys in an original profile | [Profile codec](src/Profile.cpp), [key names](src/KeyName.cpp), and [editor](src/ProfileEditor.cpp) | A standalone DX12 editor reads version 3 profiles and saves edits to a new file. |
| Original menu and settings control flow | [Ghidra export script](src/analysis/ExportMenu.java) | Regenerates seven annotated-function exports in `src/reference/` from the matching binary. |

### Change a caption in the original DLL

From `games/DRG`, put your original `Deep Rock Galactic_Internal.dll` beside this README. The binary is local to your checkout. With Python 3, list the supported captions and their maximum lengths:

```powershell
python src/build_menu.py --list
```

For example, put `{"Draw Health Bar Percentage": "Show health percent"}` in `src/captions.json`. Build to a new filename:

```powershell
python src/build_menu.py --output "build/DRG-custom.dll"
```

To apply the Boneforge wording for health, profile actions and the crew panel, run this command.

```powershell
python src/build_menu.py --captions src/boneforge-captions.json --output build/DRG-Boneforge.dll
```

The builder checks the input hash and the original bytes at each mapped caption. It accepts printable ASCII within the existing storage and reserves `#` and `%` for ImGui IDs and format strings. It refuses to overwrite an existing output. The comparison build uses `{}` as its caption file.

## Recovery evidence

The PE contains native AMD64 machine code, no CLR header, and no exported API. Its CodeView record identifies `Deep Rock Galactic.pdb`, GUID `A4389D8D-91F1-427F-9787-5334BDAB3D6B`, age 1. The supplied folder contains no matching PDB. Function names in the recovery script are descriptive names assigned during analysis.

- **Navigation.** The routine at image-relative address `0xBE2C0` builds 15 records of 80 bytes. Their order is ESP, World, Aimbot, Weapons, Radar, Player, Classes, Mission, Fun, Progression, Teleport, Camera, Filters, Warning, and Misc.
- **Profile format.** The writer at `0x71A80` emits the four bytes `DRG1`, little-endian version `3`, and little-endian payload length `0x1B52`, followed by 6,994 bytes. The editor accepts that complete 7,006-byte format. The original loader at `0x74340` also contains compatibility paths for earlier profiles.
- **Settings.** The Misc routine at `0xB5FC0` supplies the label and storage address for each visual control. Matching those addresses to the writer's field order locates the profile bytes. The stored menu and unload keys are 32-bit Windows virtual keys at payload offsets `0x1954` and `0x1950`. The binary initializes them to **Insert** and **End**. The key-name routine at `0xBA9A0` handles 81 explicit labels, letter and number ranges, function keys, and a Windows keyboard-layout fallback.

To regenerate the local pseudocode with Ghidra 12.2, run the following from `games/DRG` with a new or empty project directory. Set `$ghidra` to the unpacked Ghidra directory. The generated C-like files retain unresolved types and helper calls and serve as reading references.

```powershell
$projects = New-Item -ItemType Directory (Join-Path $env:TEMP ("drg-analysis-" + [guid]::NewGuid()))
& "$ghidra/support/analyzeHeadless.bat" $projects.FullName DRG -import ".\Deep Rock Galactic_Internal.dll" -scriptPath ".\src\analysis" -postScript ExportMenu.java "$PWD\src\reference"
```

## Verification

The current source built in a fresh path containing spaces using the pinned Dear ImGui checkout via `IMGUI_DIR`. The Release profile test passed and the new launcher opened the HUD. The copy contained neither the original DLL nor the CE table.

The Boneforge DLL and preview executable ran together from a clean folder containing no original DLL. The HUD, Controls, and Feature list pages opened. In the Windows UI test with a synthetic profile, resizing the crosshair updated its preview, full-health mode hid the health bar when configured, and disabling the crosshair removed it. Saving changed only the crosshair visibility and size fields. The profile round-trip test also verified the float and color offsets.

The Game page was tested alongside Steam build `26107973`. It displayed the running game's 2560 × 1440 client area, then detected a minimized window and normal game exit without restarting the Boneforge host. The HUD sample showed the same resolution with **Show Resolution** enabled and hid it when the game was minimized.

A clean-folder smoke test started without any legacy file, changed the native HUD, saved a new `.bfh` through the Windows dialog, and reopened it in a fresh process with the edit applied. The profile test also exercised export from a legacy profile and rejected malformed native files.

The Windows HUD test displayed the watermark, preview frame rate, and local clock. Moving the sample health slider through green, amber, and red changed the bar color, and reaching full health hid the bar with **Hide at Full Health** enabled.

A preview smoke test verified Insert hide and reopen, rebinding to F9, and closing with End. The profile test checks key round-tripping, version 1 compatibility and validation of duplicate shortcuts.

The live crosshair test started Steam DRG in borderless mode. A desktop capture confirmed the actual crosshair color at the game window's center. The Windows hit test still returned the DRG window at that pixel, and minimizing DRG hid the overlay. Closing Boneforge cleaned up the overlay window.

The live HUD test confirmed the watermark, 2560 × 1440 client size, and a ticking local clock on the borderless Steam game. Both overlay windows passed hit testing through to DRG and disappeared when it was minimized.

The focused-game shortcut paused and resumed both overlays on Steam DRG without changing the foreground window. A second process could register the chord after DRG was minimized, confirming Boneforge released it.

An isolated Windows profile test verified that the last preset reopens across fresh processes, an explicit path overrides it, a missing preset falls back to defaults, and a malformed explicit file leaves the previously remembered path intact.

The placement test opened a version 3 preset on borderless Steam DRG and confirmed that the readout window was 12 pixels from the game's right and bottom edges. The crosshair remained centered and both windows still passed input through.

The default caption build reproduced the original SHA-256. Each of the 12 mapped captions was changed independently and checked for byte changes outside its assigned string. The Release build and profile tests passed on Windows x64. The DX12 editor opened a synthetic version 3 profile derived from the original writer and displayed Insert and End for its two bindings. Loading the output DLL in DRG and reading a profile saved by a running game remain unverified.
