# Valheaven | Boneforge Edition

A Windows client mod for Valheim with building, crafting, and world tools. Install it beside `valheim.exe` on the PC you play on. It works with a vanilla dedicated server and runs without BepInEx.

- **Current release** 4.2.0
- **Verified on** Valheim 1.0.32 for Windows (Steam build 27032906, network version 42). The most recent vanilla dedicated-server test used 1.0.30 (Steam build 26870846).
- **Open menu** Press **F8** by default. Change the key in Settings.

## License

Boneforge Edition is available under the [GNU General Public License v3.0](../../LICENSE).

This is an unofficial Valheim mod. Iron Gate Studio and Coffee Stain Publishing are unaffiliated with the project. The mod is available free of charge and comes without warranty.

## Changelog

- **4.2.0 (December 3, 2026)** Choose one or two stars for creatures placed directly with the hammer. The Items editor now lists all 96 foods that Valheim also treats as decorations. Checkbox borders stay visible at 1280×720.

- **4.1.0 (December 3, 2026)** Integrates [Loathe’s Valheaven 3.1.0 update](https://github.com/Sinnisterly/valheaven-mod-menu/commit/cf2603650bf84244307e07cf621d718cec1c235c). The ESP page adds a movable map radar with adjustable range and size, optional unexplored map detail, and toggle and zoom hotkeys. Hammer All Prefabs and Plant Everything use Valheim’s Categories list. The menu’s input blocker also stops controller sticks from moving the free camera.

- **4.0.4 (November 30, 2026)** World Edit adds eased pan and zoom, a camera flight when entering and leaving, sustained terrain brushes with one undo per stroke, heading matching with **Shift+R**, and selection behind overlapping objects with **Alt-click**.

- **4.0.3 (November 30, 2026)** The menu initializes through Unity's main-thread queue after Valheim's item database is ready. This addresses an intermittent DirectX 11 startup crash.

- **November 30, 2026 hotfix retest.** Valheaven 4.0.2 passed 404 offline checks on Valheim 1.0.32. The released DLL loaded 168 Harmony patches on both renderers in disposable local worlds. Vulkan passed 46 World Edit checks covering the parts picker, snapping, blueprints and area paste. DirectX 11 passed 15 regression checks, including terrain undo and redo after a tile reload and undoing an interrupted brush stroke. [Valheim 1.0.32 hotfix notes](https://steamcommunity.com/games/892970/announcements/detail/694278903563291154)

- **November 30, 2026 compatibility check.** On 1.0.31, Valheaven 4.0.2 passed 404 offline checks against the installed game assemblies. The released DLL reached the DX11 title screen and patched 168 game methods. A November 28 gameplay log on the same build recorded the menu opening and the nearby taming action succeeding. [Valheim hotfix notes](https://store.steampowered.com/news/app/892970/view/694278903563289240)

- **November 30, 2026 World Edit retest.** In a disposable local world on 1.0.31 using Vulkan and the released 4.0.2 DLL, 46 editor checks and 15 regression checks passed. Coverage included the parts picker, snapping, blueprint placement, area paste, ward checks, and terrain undo/redo after a tile reloaded. Undo preserved an independent terrain edit, and placement redo restored only the piece removed by undo.

- **4.0.2 (November 25, 2026)** World Edit now preserves independent terrain changes between brush stamps, replays terrain history after a tile reloads, and restores only the pieces removed by placement undo. Menu startup waits for the game’s item database before installing feature hooks.

- **November 25, 2026 compatibility check.** The released 4.0.1 DLL passed 400 offline checks and 85 in-game assertions on Valheim 1.0.30. All 168 Harmony hooks loaded. Tests covered World Edit, dedicated-server placement and reconnect, and both Forge of Potential options.
- **4.0.1 (November 24, 2026)** Added the top-down World Edit workspace on **F6**, with a searchable parts picker, snapping and grid controls, terrain brushes, area copy, saved blueprints, group transforms, and shared undo/redo.
- **4.0.0 (November 24, 2026)** Boneforge Edition version update.
- **Boneforge Edition (November 24, 2026)** Updated the menu branding, credits, and documentation.
- **3.0.6:** Hammer all prefabs can now place dungeons and world locations. Dungeons (crypts, caves, infested mines, Hildir's dungeons) build a new random layout with loot and enemies up in the sky, with a named entrance portal where you place it and an exit inside; camps and villages build in place. Locations (troll caves, burial chambers, frost caves, altars, ...) place whole, with their interiors and doors. Removing either with the hammer also removes what it spawned. Fixed: drag building, free rotation, snap, placement HUD, paste and bag/stack settings resetting on restart; placed spawners vanishing; Logging: Valheaven.log now records a session header, menu actions, toggles and hotkeys, and errors that used to be silent; Settings -> Diagnostics adds a Debug logging toggle, Write to log and Open log folder.
- **3.0.5:** Fixed the real cause of the "falling/sliding mode" and "can't place anything (hammer/hoe/cultivator)" bugs. DX11: extra bootstrap path when the menu never started, menu-visibility details in Valheaven.log, and a hint when Exclusive Fullscreen is active.
- **3.0.4:** God mode / flight keep working when other mods overwrite vanilla debug flags (re-assert + local fly fallback only if needed). Settings → Interface → Section layout: Dropdowns (default) or Full list.
- **3.0.3:** Craft-from-chests no longer hitch when opening the crafting menu (cache nearby chest stacks; stop ClaimOwnership spam on every recipe check).
- **3.0.2:** Hardened related 3.0 features - free-rotation / universal snap / drag only on build hammer (not hoe/cultivator); paste/drag/freecam-build/mount float state clears on portal/death; mount AI gravity restored on detach.
- **3.0.1:** Drag-build no longer blocks hammer/hoe/cultivator placement (off by default; click places, hold to drag walls/floors/beams/roofs). Freecam-build / portal leftover no-gravity “falling slide” cleared.
- **DX11 menu not showing (Vulkan OK):** stop auto-closing on focus loss (Exclusive Fullscreen blips when unlocking the cursor). Bootstrap failures now log + retry; menu canvas/show path is more resilient. Ready line logs GFX + fullscreen mode.

---

## What you get

A full overlay menu: character cheats and QoL, building / crafting helpers, item spawner + editor, farming, world tools (weather, terrain, structure copy/paste + blueprints), teleport bookmarks, camera stuff, ESP, events, and hotkey binds.

In a loaded world, open **F8 → World Edit** to shape or paint terrain, copy and preview structures, manage saved blueprints, or enable freecam building. Multiplayer terrain editing requires ownership of the loaded terrain tiles.

### Hammer-placed creatures

Open **Build → Tools → Hammer** and enable **Hammer all prefabs**. Choose **Default**, **1 star**, or **2 stars** under **Creature stars**, then place an animal from the hammer catalog. The choice applies to new direct placements.

### Map radar

Open **F8 → ESP → Radar** to enable it. The map shows nearby players and creatures, plus categories enabled in ESP. With the menu open, drag the panel to move it. Bind the radar toggle and zoom under **Hotkeys**. **Show unexplored areas** affects the radar panel only.

### Top-down World Edit

Press **F6** to fly between the Viking view and the editor. Rebind it under **Hotkeys → Toggle top-down World Edit**. Keyboard panning eases to a stop, and wheel zoom settles gradually at the new height.

| Control | Action |
| --- | --- |
| WASD or middle-drag | Pan the camera |
| Wheel · Q / E | Zoom · turn the camera |
| H · F1 | Hide the interface · show controls |
| Panel arrow · inner edge | Collapse the panel · drag to resize |
| Ctrl+Z / Ctrl+Y | Undo or redo one stroke or batch |
| History | Click a row to return to that state within the last 24 edits. Esc closes the panel. |

**Building.** Open **Build pieces** or press **P** for the parts panel. Pick a category or press **/** to search by name or prefab ID. **Enter** selects a single match. Hover over a tile to see its name and ID. Click the world repeatedly to build with the selected piece.

- Choose **Free**, **0.5**, **1**, or **2 m** grid spacing. Enable **Snap to pieces** to use nearby native anchors. **Snapped** confirms alignment.
- **R** rotates 15°. While previewing a piece, aim at an existing piece and press **Shift+R** to match its horizontal heading. **PgUp/PgDn** adjust height by 1 m. Hold **Shift** for 0.1 m steps. **Pipette** samples a built piece and its rotation.
- **Blueprints** previews a saved build. **B** previews the structure clipboard. Left-click places the preview. Right-click or **Esc** cancels it.

**Selection and layers.** Click, Shift-click to add, or drag a box. **Alt-click** selects the next visible, unlocked object behind the front one. If there is only one eligible object, it selects that one. **M** moves, **R** rotates, **PgUp/PgDn** change height, and **Ctrl+D** duplicates. Confirm with a world click or the inspector button. **Esc** cancels. **Ctrl+G** groups the selection for the session and **Ctrl+Shift+G** ungroups it. Moves preserve object identity and stored state. Duplicate and Delete support plain floors, walls, beams, roofs, and poles. Group edits check wards, ownership, loaded destinations, and current positions. **Layers** hides or locks build pieces, trees, and mineable rocks locally. Exiting restores visibility.

**Terrain brushes.** Hold the brush in place to keep sculpting. One undo reverts the entire press or drag. Use **1–7** for Raise, Lower, Smooth, Flatten, Paint, Terrace, and Peak, respectively. **Ctrl+wheel** changes radius and **Shift+wheel** changes strength where available. Start a stroke with **Ctrl** to invert Raise/Lower or **Shift** to smooth. **Alt-click** samples a Flatten height. Terrace rounds heights toward the chosen step. Peak raises the center most. Paint has separate material and strength controls.

**Area copy.** Choose **Area copy**, drag a rectangle, then use **Ctrl+C** to copy and **Ctrl+V** to preview. Left-click stamps the terrain, ground paint, and supported loaded objects. The preview stays armed for repeated placements. The structure clipboard stays available on **B**. **G** switches from a terrain brush to area selection.

**Hills.** Press **L** from a terrain brush and drag outward to create a hill. Click a hill, then use **PgUp/PgDn** to change its height or **Delete** to remove it. Tall hills render in local worlds with Valheaven loaded. Hill handles and history last for the loaded world session. The terrain itself is saved. Press **T** to test the ground under your pointer in the Viking view, then use the editor hotkey to return.

Settings, bookmarks, saved blueprints, and the menu log live beside `valheim.exe`. If that directory is read-only, the managed menu uses `%AppData%\Valheaven\`.

---

## Install

1. Download the [Windows ZIP](https://github.com/InfusedChooch/boneforge-menu-hub/releases/download/v4.2.0/boneforge-valheaven-v4.2.0-win-x64.zip) or build `version.dll` using the [build steps](#build).
2. Close Valheim. In Steam, select **Manage → Browse local files**. Back up any existing `version.dll`, then extract the ZIP's `version.dll` beside `valheim.exe`. For a source build, run the following command from `games/valheim`. The installer backs up the previous DLL and legacy Valheaven plug-ins under `backups/` before replacing them.

```powershell
.\Install-Valheaven.ps1 -GamePath "D:\SteamLibrary\steamapps\common\Valheim"
```

3. Launch Valheim and press **F8**, or your saved menu key. **F6** opens top-down World Edit after you enter a world. The startup line in `Valheaven.log` records the game version, menu version, and configured menu key.

Don't touch `winhttp.dll` / Doorstop for this mod.

To uninstall, close Valheim, remove the Valheaven `version.dll`, and restore the previous DLL if you backed one up. Keep `Valheaven.settings.json`, `Valheaven.bookmarks.json`, `Valheaven.blueprints.json`, and `blueprints\` to preserve settings and builds.

---

## Localization

Strings are JSON packs in `ValheimAdminMenu/Locales/`. **`en.json` is the source of truth.**

Shipped: English, Russian, German, French, Spanish, Portuguese (Brazil), Chinese Simplified/Traditional, Japanese.

See [`ValheimAdminMenu/Locales/README.md`](ValheimAdminMenu/Locales/README.md) for the short how-to.

Quick rules:

- Change values, not keys
- Keep `{0}` / `{1}` in the same order as English
- Keys starting with `_` are metadata

**Try a translation without rebuilding:** Settings > Locales > Export, edit the files under `locales/` beside the game (or `%AppData%\Valheaven\locales\`), then Reload locales.

**New language:** copy `en.json` to `xx.json`, fill it in, add it to the `EmbeddedResource` list in the `.csproj`, and register the code in `LocaleCodes.cs`. Translation-only PRs are great; keep them small (one language is ideal).

---

## Build

You'll need Windows x64, a .NET SDK (net472 build + net8 for validation), a Valheim install for references, and CMake + Visual Studio 2022 or newer with C++ (MSVC x64) for the native DLL.

Run the build commands from `games/valheim`. The default game directory is:

`D:\SteamLibrary\steamapps\common\Valheim`

Pass `-p:GamePath="..."` / `-GamePath` if yours is elsewhere.

**1. Managed menu**

```powershell
dotnet build ValheimAdminMenu/ValheimAdminMenu.csproj -c Release -p:GamePath="D:\SteamLibrary\steamapps\common\Valheim"
```

That drops `ValheavenModMenu.dll` + `0Harmony.dll` under `ValheimAdminMenu/bin/Release/net472/payload/`. Those get baked into `version.dll` next (ILRepack can't merge this Unity assembly cleanly).

**2. Native host**

```powershell
.\Native\VersionProxy\Build-VersionDll.ps1 -RepoRoot .
```

Produces `games/valheim/version.dll` in the hub. The shipped DLL embeds the menu and Harmony. [Native host details](Native/VersionProxy/README.md)

**3. Optional checks**

```powershell
.\Build-And-Validate.ps1 -GamePath "D:\SteamLibrary\steamapps\common\Valheim"
```

**4. Install**

```powershell
.\Install-Valheaven.ps1 -GamePath "D:\SteamLibrary\steamapps\common\Valheim"
```

---

## Contributing

Branch from `main` and keep pull requests focused. Keep build outputs (`bin/`, `obj/`, DLLs, PDBs, and archives) out of commits.

Before you open a PR:

- Release build works against your Valheim path
- `Build-And-Validate.ps1` is nice to have green
- UI copy: update `en.json` first; say what's still English elsewhere
- Mention what you actually clicked in-game (Valheim version + tabs)

```
ValheimAdminMenu/     C# menu + patches
  Locales/            JSON string packs
Native/VersionProxy/  version.dll host
Validation/           offline checks
```

---

## Credits and maintenance

Sinnisterly developed the [original Valheaven mod menu](https://github.com/Sinnisterly/valheaven-mod-menu).
[InfusedChooch](https://github.com/InfusedChooch) leads development and maintains Boneforge Edition.
World Edit by RustyProductions inspired the heading-match and pick-behind shortcuts. [World Edit on Nexus Mods](https://www.nexusmods.com/valheim/mods/4859?tab=description)

Valheim is © Iron Gate AB / Coffee Stain.
