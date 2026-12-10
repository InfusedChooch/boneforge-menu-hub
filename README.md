# Boneforge Menu Hub

Boneforge's workspace for PC game mods and modding tools. Game projects live under `games/` and shared tools under `tools/`. InfusedChooch maintains the hub.

| Game | Project | Download or install |
| --- | --- | --- |
| Valheim | [Valheaven Boneforge Edition](games/valheim/) | [Valheaven 4.2.0 for Valheim 1.0.32](https://github.com/InfusedChooch/boneforge-menu-hub/releases/tag/v4.2.0) |
| Monster Hunter Wilds | [Boneforge Wilds](games/monster-hunter-wilds/) | [Public Lua menu 0.1.0](https://github.com/InfusedChooch/boneforge-menu-hub/releases/tag/wilds-public-v0.1.0) · [Native plug-in preview 0.0.23](https://github.com/InfusedChooch/boneforge-menu-hub/releases/tag/wilds-native-v0.0.23) |
| No Man's Sky | [Open Skies](games/no-mans-sky/) | [Open Skies 1.0.6 for NMS 7.15.1](https://github.com/InfusedChooch/boneforge-menu-hub/releases/tag/open-skies-v1.0.6) |
| Deep Rock Galactic | [Boneforge DRG](games/DRG/) and [feature list](games/DRG/FEATURES.md) | [Build the standalone Windows HUD](games/DRG/#build-and-use-the-profile-editor) |
| Warhammer 40,000: Darktide | [SuperSyrum and Boneforge Observer](games/darktide/) | [SuperSyrum 1.1.0 ZIP](https://github.com/InfusedChooch/boneforge-menu-hub/releases/tag/supersyrum-v1.1.0) |
| Warhammer: Vermintide 2 | [Game script reference](games/vermintide-2/) | [Initialize the submodule](games/vermintide-2/#get-the-reference) |

## Menu starters

Copy one starter folder into a new project and follow its README to name, build, and test your menu.

| Starter | Use it for |
| --- | --- |
| [Unity Mono](templates/unity-mono/) | A keyboard-operated Unity Canvas in a managed DLL, based on Valheaven's persistent menu host. |
| [Native ImGui](templates/native-imgui/) | An Open Skies-style C++ menu with a standalone Windows/DX11 preview. |
| [REFramework](templates/reframework/) | A native RE Engine plug-in feeding a Lua page under Script Generated UI, based on the Wilds menu. |

## Tools

The top-level `tables/` folder holds the shared `.CT` collection for Cheat Engine, GHL CE/DMA, and Manifold Engine. Gitea tracks the tables in the hub. On GitHub, the collection has its own private repository, which can be cloned into `tables/`. The public hub ignores that folder.

- [Manifold Engine](tools/manifold-engine/) includes a portable Windows x64 build for opening and testing Cheat Engine tables.
- [GHL CE/DMA](tools/ghl-ce-dma/) contains the pinned source package for the GHL edition of Cheat Engine and its DMA plugin. Make tool changes in this checkout and push them to the tool's own repository.

## Get the source

```powershell
git clone --recurse-submodules https://github.com/InfusedChooch/boneforge-menu-hub.git
```

For an existing checkout, initialize the pinned tools, libraries, and game script references with `git submodule update --init --recursive`. Each project folder has its own setup instructions.
