# Boneforge for Deep Rock Galactic

## Available in the Windows editor

| Page | Feature | How to try it |
| --- | --- | --- |
| HUD | Crosshair visibility, center dot, size, gap, thickness, outline and colors | Enable the crosshair and adjust the sliders or colors while watching the sample. |
| HUD | Health bar, health percentage, shield bar, opacity and hide at full health | Use the sample health and shield sliders. The health bar changes from green to amber to red as health drops. |
| HUD | Watermark, FPS, resolution and clock | Change the checkboxes and watch the sample. FPS measures the Boneforge preview. Resolution comes from the running DRG window when available. |
| Controls | Rebind preview shortcuts and edit imported controls | Click a key to rebind the preview menu toggle or close action. Defaults are Insert and End. Imported version 3 profiles expose their original menu, unload, and auto-save settings. |
| Game | Live game window status and client size | Open DRG through Steam and select **Game**. Minimize or close the game to see the status update. |
| Game | Live crosshair | Enable the focused-game overlay, then switch to DRG in windowed or borderless mode. The crosshair uses the current HUD settings. |
| Game | Live watermark, game window size and clock | Enable the focused-game readouts, pick a corner under **Readout position**, and choose the readouts on **HUD**. |
| Game | Pause or resume the live HUD during play | Press Ctrl+Alt+Insert while DRG has focus. |
| All pages | Native HUD presets and legacy profile copies | Open or save a `.bfh` to use it as the starting preset next time. Import a version 3 `.bin` to export its HUD settings. Saving a `.bin` copy preserves its unknown fields. |
| Feature list | Inventory and proposed additions | Open this page with or without a profile. |

The HUD sample uses a fixed crosshair shape and simulated health and shield values. The optional Boneforge caption preset changes eight strings in a local copy of the original DLL. [Build instructions](README.md#change-a-caption-in-the-original-dll)

## Original menu inventory

Obsidian420's DLL supplies the reference for this list. All 15 tab names come from its navigation routine. A tab name confirms that the page exists. A label or tooltip confirms wording and intent. In-game behavior still needs testing.

| Original tabs | Evidence recovered | Boneforge coverage |
| --- | --- | --- |
| Misc | Settings controls for crosshair, overlay readouts, health, hotkeys and profile management | Selected preferences work in the editor, including crosshair sizing and colors. The style selector remains unmapped in its UI. |
| Warning | A crew-panel tooltip identifies health, shield and state. Another describes the crew's classes. | The caption preset renames the panel to **Crew list**. A live roster is proposed below. |
| ESP, Radar | Settings names identify radar and overlay toggles for players, creatures, NPCs, loot, resources and objectives. | Original DLL only. |
| Aimbot | A toggle appears in the recovered hotkey list. | Original DLL only. |
| World, Weapons, Player, Classes, Mission | Five entries in the navigation routine. | Original DLL only. Individual controls still need verification. |
| Fun, Progression, Teleport, Camera, Filters | Five entries in the navigation routine. Camera and filters also have recognizable control labels in the binary. | Original DLL only. Individual controls still need verification. |

Other visible strings in the DLL give us more specific features to investigate. The file contains **Free Camera**, **No Camera Shake**, **Filter Lists**, **Add Filter List**, **Show Mineral Veins**, **Flares Never Go Out**, **Long Reach Pickaxe** and **Grappling Hook Increased Distance**. These are inventory entries from the binary. We have yet to exercise them in a mission.

## Desired features

The original feature list is kept in the local reference `Readme.txt`. It describes targeting and distance filters, mission and crew readouts, camera options, and gameplay changes. The table below records how those requests map to the current Boneforge build.

| Feature family | Boneforge coverage |
| --- | --- |
| HUD, settings, key bindings | The standalone sample implements crosshair controls, health and shield bars, watermark, clock, preview FPS and live window size. Native presets save HUD settings and the rebindable Insert and End actions. Imported profiles still expose the two legacy key bindings. |
| Mission and crew panels | The desired list calls for objective progress, extraction time, mineral totals, and teammates' classes and status. These require a game-side data source. |
| Accessibility and camera | Camera shake, FOV, third-person camera, and HUD visibility are candidates for a supported game-side mod. |
| Navigation and filtering | Breadcrumbs, named positions, and filters require a position or entity data source. |
| Targeting, weapon and world changes, mission actions, progression | The references describe these features. The standalone build has no gameplay control interface. |

## Season 6 table comparison

The local `Deep Rock Galactic Steam And Windows Season 6.CT` reference contains 113 labeled entries, including group headings and nested settings. These labels expand the feature inventory. Several entries have separate Steam and Windows labels. The table's current compatibility with either build is unverified.

| Table group | What the labels add | Boneforge status |
| --- | --- | --- |
| Menu controls | Compact mode and a single control to disable all options | Preview pages already work in a resizable window. A global reset or disable control is not implemented. |
| Combat and Pickaxe | Health, shield, weapon handling, flares, and pickaxe controls | The HUD previews health and shield display preferences. Live values and gameplay controls are outside the current build. |
| Scout, Engineer, Gunner, Driller, Bosco | Grappling hook, sentry, zipline, drill fuel, Bosco revives and rockets | A proposed crew roster would display class and status. These equipment options currently exist only in the feature inventory. |
| Environment | Oxygen, temperature, movement, pipelines, mission events and the drop-pod extraction timer | A read-only extraction countdown is a candidate for the mission display. No live mission state is connected. |
| Waypoints and progression | Waypoint, teleport, resource, currency and leveling labels | Recorded for comparison. The current build has no equivalent controls. |

## Proposed in-game features

| Priority | Feature | First in-game acceptance check |
| --- | --- | --- |
| 1 | Boneforge HUD and visibility preference | Open the menu in the Space Rig, change one HUD preference, restart DRG and confirm it persists. |
| 2 | Crew roster with class, health and shield | Compare the roster with the crew in a private mission and observe a health or shield change. |
| 3 | Mission objectives and deposited resources | Compare the displayed objective and resource totals with the mission HUD before and after a deposit. |

The editor, HUD sample and feature list are Boneforge source. The original game menu remains credited to Obsidian420. [Recovery evidence](README.md#recovery-evidence)
