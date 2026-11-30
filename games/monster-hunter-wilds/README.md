# Boneforge Wilds for Monster Hunter Wilds

This source snapshot comes from GHL QOL 0.0.23. The C++ menu and host adapters are in `native/src/`. The Lua menu pages and gameplay integrations are in `source/reframework/autorun/`.

## Install the public menu

With REFramework installed, extract the `reframework` folder from the [public menu ZIP](https://github.com/InfusedChooch/boneforge-menu-hub/releases/download/wilds-public-v0.1.0/boneforge-wilds-public-v0.1.0.zip) beside `MonsterHunterWilds.exe`. Open **Script Generated UI** in REFramework and choose Meals, Buffs, Extras, Positions, or Map. The archive includes the Lua entry point, its modules, and a `README.txt` with installation and removal instructions.

The current source also includes Inventory and Hunter Journal, region favorites on Map, and buff timers. To package these pages, run the command below from `games/monster-hunter-wilds` and follow the [source build install guide](public/INSTALL.txt).

```powershell
python tools/package_public.py build/boneforge-wilds-public.zip
```

To reproduce the published five-page ZIP byte for byte, run the same packager from commit `13869bb`. It contains the revised install guide included in the download. [Release packaging source](https://github.com/InfusedChooch/boneforge-menu-hub/tree/13869bbcd44b92a8ec9309f4fb0a5642cab4e25f/games/monster-hunter-wilds)

## Install the native plug-in

Download the [Windows plug-in preview](https://github.com/InfusedChooch/boneforge-menu-hub/releases/tag/wilds-native-v0.0.23) and follow its [setup guide](INSTALL.txt). It adds the native UI to an existing compatible GHL QOL Lua setup.

## Build the native menu plug-in

Local builds include region favorites on Map, live item timers on Buffs, a searchable Inventory with separate pouch and box counts, and a read-only Hunter Journal. In Map, name your current location or select a session pin to save a favorite. Inventory and Hunter Journal have a Refresh button for the loaded hunter.

Use Windows x64, Visual Studio 2022 C++ tools, CMake 3.24 or newer, and Python. Run these commands from this directory.

```powershell
python tools/prepare_native_deps.py
cmake -S native -B build -G "Visual Studio 17 2022" -A x64 -DBUILD_TESTING=OFF
cmake --build build --config Release --target GHLQOL
```

The `GHLQOL` target produces the native REFramework menu plug-in at `build/Release/GHLQOL.dll`. The complete in-game package also uses the separately sourced RefShell bundle and Buffer modules, layered-gear and Gogma preset data, and the original WpSeries Great Sword and GenSeries Parry Window engines. This hub provides the menu source and the native plug-in build.

## Build the external-host package locally

The build uses the Lua from this checkout first. Set `GHLQOL_CONTENT_ROOT` to your ignored `local-content/` folder or an existing local GHL QOL project. It provides the additional RefShell and Buffer Lua, the layered-gear and Gogma preset files, and the two weapon engines. Use the existing `source/` and `native/payloads/` layout. The build verifies the engine files against the local provenance manifest.

```powershell
$contentRoot = (Resolve-Path 'local-content').Path
cmake -S native -B build-external -G "Visual Studio 17 2022" -A x64 -DBUILD_TESTING=OFF "-DGHLQOL_CONTENT_ROOT=$contentRoot"
cmake --build build-external --config Release --target GHLQOLRoot
```

The full local package appears at `build-external/Release/version.dll` and requires an existing compatible host. Its separately supplied content stays in your local project directory.

## License

See [LICENSE](LICENSE) and the license headers in the source. AutoGuardGS includes its [own GPLv3 license copy](source/reframework/autorun/ParryMeister/AutoGuardGS/LICENSE.txt).
