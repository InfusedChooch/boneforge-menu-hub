# SuperSyrum

SuperSyrum brings enemy overlays and Gambits combat assists into one Darktide Mod Framework entry. **Enable ESP** and **Enable Gambits** work independently.

| ESP style | Display |
| --- | --- |
| SuperSyrum Outlines | Built-in enemy silhouettes with per-category colors and filters, a maximum range, and optional through-cover visibility. |
| Basic Boxes | Enemy boxes, names, and health bars using the ESP display options. |

## Installation

1. Close Darktide. Set up the [Darktide Mod Loader](https://github.com/Darktide-Mod-Framework/Darktide-Mod-Loader) and [Darktide Mod Framework](https://github.com/Darktide-Mod-Framework/Darktide-Mod-Framework).
2. Copy the `supersyrum` folder into the game's `mods` directory. Verify the manifest is at `mods/supersyrum/supersyrum.mod`. If you use Vortex, deploy SuperSyrum through Vortex.
3. In `mods/mod_load_order.txt`, replace any `darktide-lua-esp` and `darktide-lua-gambits` entries with a single `supersyrum` line. Keep your other mods' entries.
4. Launch the game and open **Mod Options → SuperSyrum**. The ZIP includes both **SuperSyrum Outlines** and **Basic Boxes**. On first load, the mod imports the original ESP and Gambits settings, keybinds, and enabled states from the same DMF profile when available.

### Upgrading from Emperor Vision (local)

A saved **Emperor Vision (local)** profile switches to **SuperSyrum Outlines** with the **Emperor Vision** preset. SuperSyrum imports saved per-enemy preferences and global range, visibility, and line-of-sight controls where available. Existing native settings take precedence. The standalone renderer keybind and tag-color controls stay in the old profile. The native preset and overrides are included with SuperSyrum.

## Finding settings

- **ESP** has the overlay switch, style picker, and **Basic Boxes Display** settings.
- **Outlines** sets the global range, colors, enemy groups, and visibility through cover. Choose **Color Preset → Emperor Vision** for the original default colors by enemy type, or **Custom** for your saved category colors. Regular enemies are off by default. Game pings and ability markers take priority.
- **Enemy Overrides** lets you show or hide an individual enemy type and set its range, visibility, line-of-sight check, and custom RGB. A range of 0 uses the global range. The line-of-sight option checks for obstructions between the player and enemy. **Use Global Range and Visibility** takes precedence over those two per-enemy values.
- **Gambits** has the main switch, active profile, activation keys, aim settings, triggerbot, and auto guard. **Target Profiles** holds the custom and class-specific targeting rules.

With Alf's DMF Extensions, use the arrows on the tab bar to see more pages. In standard DMF, the same pages appear as headings in Mod Options.

## Testing

Run `luajit tests/supersyrum.lua` from `games/darktide` to check registration, settings migration, overlay switching, and independent feature toggles.

In the Psykhanium Meat Grinder, keep ESP enabled and switch **SuperSyrum Outlines → Basic Boxes → SuperSyrum Outlines** while looking at the same living elite or specialist. Its outline should return without a respawn. Turn ESP off with Gambits enabled and try a configured Gambits activation input on a supported enemy. Then re-enable ESP and turn Gambits off to verify the overlay on its own.

## Sources and credits

| Original mod | Credit and source |
| --- | --- |
| Lua ESP | gir489. [Preserved Lua ESP source and license](https://github.com/InfusedChooch/boneforge-menu-hub/tree/supersyrum-v1.2.0/games/darktide/darktide-lua-esp/), archive revision `db417906d5add0a295bc16fd91caa147d6f7656a`. |
| Gambits / Priority Target Auto-Aim | gir489. [Preserved Gambits source and license](https://github.com/InfusedChooch/boneforge-menu-hub/tree/supersyrum-v1.2.0/games/darktide/darktide-lua-gambits/), archive revision `05e62fcc997b981ccf3318c1c718e107a579c4cc`. |
| Emperor Vision 1.3 | N17rix. Inspired the outline option and supplied the default colors for the Emperor Vision preset. SuperSyrum Outlines uses its own code and Darktide's outline system. |

The linked snapshots preserve the original standalone mods for reference. SuperSyrum's adaptations are distributed under the included [Apache License 2.0](LICENSE).
