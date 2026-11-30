# Open Skies

Drop-in No Man's Sky mod menu. You put one file (`version.dll`) next to `NMS.exe` and you're done. No loader needed. Offline singleplayer only.

- **Version:** 1.0.6
- **Verified on:** No Man's Sky 7.15.1 for Windows (Steam build 26924890, NMS.exe version 186923), using Vulkan.
- **Open menu:** F8 (rebindable in Settings). Q / E switch tabs.

## Unofficial Disclaimer
This is an unofficial modification for No Man's Sky. It is not approved, authorized,
supported, or affiliated with Hello Games in any way.

Use it at your own risk. The authors cannot guarantee it keeps working after game updates.
Hook targets are found by pattern at startup, so a feature whose target moved shows as
Unavailable instead of breaking the rest.

This mod is and will always remain free to use and download.

## What you get

A full overlay menu: survival and movement cheats, an item spawner, unlocks, expeditions, a Garage for ships, Multi-Tools and characters (parts, paint, seeds, Add to Garage), storage transfers from any distance, a system scout, teleport and warp to any galaxy, building tools, base blueprints (copy, preview and paste), a Corvettes tab (copy any corvette, put it in a new slot or on one of yours), in-world HUD markers, a Bases tab (featured, seen and your bases, Portal Repository search, warp to any of them), effects and custom weather, a tuner, and hotkey binds.

Settings, teleport spots, placed effects, blueprints, seen bases, saved corvettes and a log land next to the game: `OpenSkies.settings.json`, `OpenSkies.bookmarks.json`, `OpenSkies.effects.json`, `OpenSkies.blueprints\`, `OpenSkies.bases\`, `OpenSkies.corvettes\`, `OpenSkies.log`. If that folder isn't writable, they go under `%AppData%\OpenSkies\` instead. A save backup is made in `OpenSkies.backups\` before the first save change of each session.

See [CHANGELOG.md](CHANGELOG.md) for every version.

---

## Install

1. Download the [Open Skies 1.0.6 Windows ZIP](https://github.com/InfusedChooch/boneforge-menu-hub/releases/download/open-skies-v1.0.6/boneforge-open-skies-v1.0.6-win-x64.zip) for NMS 7.15.1, or [build the DLL from source](#build).
2. Close the game and back up any existing `Binaries/version.dll`. Extract the ZIP's `version.dll` beside `NMS.exe`. If you built from source, run this command from `games/no-mans-sky`:

```powershell
.\Install-OpenSkies.ps1 -Game "D:\SteamLibrary\steamapps\common\No Man's Sky"
```

3. Launch No Man's Sky and hit **F8**.

To uninstall, delete `version.dll` or run `Uninstall-OpenSkies.ps1 -Game "..."`. Optional leftovers: the `OpenSkies.*` files and folders.

---

## Build

Use Windows x64, Visual Studio 2022 with the C++ desktop workload, and CMake 3.24+. For a fresh checkout of the tested version, run the first two commands below. If you already have the hub checked out at that version, start at its root with the submodule command.

```powershell
git clone --branch open-skies-v1.0.6 https://github.com/InfusedChooch/boneforge-menu-hub.git
Set-Location boneforge-menu-hub
git submodule update --init --recursive -- games/no-mans-sky/external
Set-Location games/no-mans-sky
cmake -S . -B build -G "Visual Studio 17 2022" -A x64
cmake --build build --config Release
```

Outputs `build\Release\version.dll` and `version.pdb`. The first configure downloads Zydis for SafetyHook.

The hub pins Dear ImGui, SafetyHook, nlohmann/json, Vulkan-Headers, stb, and zstd under `external/`.

```
src/core/      settings, hotkeys, locale, feature catalog
src/assets/    game pak reader and font loading
src/ui/        theme, widgets, menu
src/render/    Vulkan hooks, overlay, textures, model preview
src/input/     window subclass and input blocking
src/hooks/     image scanner and target locator
src/game/      game thread, item tables, prices, save backup
src/features/  every tab and feature
src/mod/       startup
proxy/         version.dll exports forwarded to System32
game/          hook targets, built into the DLL
locales/       English strings, built into the DLL
```

---

## Expedition data

The Expeditions tab reads local season JSON files in `OpenSkies.expeditions`. To embed a season pack you already have, pass its path with `-DOPEN_SKIES_EXPEDITIONS_PACK=<path>` when configuring CMake. The public build loads local season files when present.

## Localization

Strings live in `locales/en.json`, which is built into the DLL. To add a language, copy it to `Locales\xx.json` beside the game (or under `%AppData%\OpenSkies\`), translate the values, and pick it in Settings. Missing keys fall back to English.

- Change values, not keys
- Keep `{0}` / `{1}` in the same order as English

---

## Credits

Sinnisterly developed the [original Open Skies mod menu](https://github.com/Sinnisterly/open-skies).
[InfusedChooch](https://github.com/InfusedChooch) maintains the Boneforge version.

Feature research builds on the No Man's Sky Cheat Engine table by BD, with scripts by BigJit901, gir489 and lucar. Expedition season data comes from the cwmonkey/nms-expeditions archive (original files by BorisDeLeodium). Expedition exclusives list from Nexus mod 2589.

## License

GPL-3.0. See [LICENSE](LICENSE).
