# SuperSyrum

SuperSyrum brings enemy overlays and Gambits combat assists into one Darktide Mod Framework entry. **Enable ESP** and **Enable Gambits** work independently.

| ESP style | Display |
| --- | --- |
| SuperSyrum Outlines | Built-in enemy silhouettes with per-category colors and filters, a maximum range, and optional through-cover visibility. |
| Basic Boxes | Enemy boxes, names, and health bars using the ESP display options. |
| Emperor Vision (local) | N17rix's renderer with per-enemy options. This choice appears when SuperSyrum finds the optional local files. |

## Installation

1. Close Darktide. Set up the [Darktide Mod Loader](https://github.com/Darktide-Mod-Framework/Darktide-Mod-Loader) and [Darktide Mod Framework](https://github.com/Darktide-Mod-Framework/Darktide-Mod-Framework).
2. Copy the `supersyrum` folder into the game's `mods` directory. Verify the manifest is at `mods/supersyrum/supersyrum.mod`. If you use Vortex, deploy SuperSyrum through Vortex.
3. In `mods/mod_load_order.txt`, replace any `darktide-lua-esp` and `darktide-lua-gambits` entries with a single `supersyrum` line. Keep your other mods' entries.
4. Launch the game and open **Mod Options → SuperSyrum**. The ZIP includes both **SuperSyrum Outlines** and **Basic Boxes**. On first load, the mod imports the original ESP and Gambits settings, keybinds, and enabled states from the same DMF profile when available.

### Optional Emperor Vision files

To keep the renderer inside SuperSyrum, copy these four files from Emperor Vision's `scripts/mods/emperor_vision/` folder to `mods/supersyrum/vendor/emperor_vision/`:

- `emperor_vision.lua`
- `emperor_vision_config.lua`
- `emperor_vision_data.lua`
- `emperor_vision_localization.lua`

Keep one `supersyrum` entry alongside DMF and your other mods. Remove the standalone `emperor_vision` entry. SuperSyrum checks its own folder first, then the original `mods/emperor_vision/scripts/mods/emperor_vision/` folder. It imports saved Emperor Vision settings when it first finds the renderer. If a saved profile selected Emperor Vision and its files are missing, it switches to SuperSyrum Outlines.

## Finding settings

- **ESP** has the overlay switch, style picker, and **Basic Boxes Display** settings.
- **Outlines** sets the range, colors, enemy groups, and visibility through cover for SuperSyrum Outlines. Choose **Color Preset → Emperor Vision** to use the original default colors by enemy type with the built-in renderer. The preset works without the optional files and honors the existing enemy filters, range, and cover settings. Select **Custom** to use the saved colors below. Regular enemies are off by default. Game pings and ability markers take priority.
- **Gambits** has the main switch, active profile, activation keys, aim settings, triggerbot, and auto guard. **Target Profiles** holds the custom and class-specific targeting rules.
- With the optional local renderer installed, **Emperor Vision** has its shared controls and toggle key. Use **Boss Outlines**, **Elite Outlines**, **Special Outlines**, and **Other Outlines** for individual enemies.

With Alf's DMF Extensions, use the arrows on the tab bar to see more pages. In standard DMF, the same pages appear as headings in Mod Options.

## Testing

Run `luajit check.lua` from `games/darktide` to check registration, settings migration, overlay switching, and independent feature toggles.

In the Psykhanium Meat Grinder, keep ESP enabled and switch **SuperSyrum Outlines → Basic Boxes → SuperSyrum Outlines** while looking at the same living elite or specialist. Its outline should return without a respawn. Turn ESP off with Gambits enabled and try a configured Gambits activation input on a supported enemy. Then re-enable ESP and turn Gambits off to verify the overlay on its own.

## Sources and credits

| Original mod | Credit and source |
| --- | --- |
| Lua ESP | gir489. [Preserved Lua ESP source and license](../darktide-lua-esp/), archive revision `db417906d5add0a295bc16fd91caa147d6f7656a`. |
| Gambits / Priority Target Auto-Aim | gir489. [Preserved Gambits source and license](../darktide-lua-gambits/), archive revision `05e62fcc997b981ccf3318c1c718e107a579c4cc`. |
| Emperor Vision 1.3 | N17rix. Inspired the outline option. The optional adapter supports the original renderer from a local installation. SuperSyrum Outlines uses its own code and Darktide's outline system. |

The ESP and Gambits source folders preserve the original standalone mods for reference. SuperSyrum's adaptations are distributed under the included [Apache License 2.0](LICENSE).
