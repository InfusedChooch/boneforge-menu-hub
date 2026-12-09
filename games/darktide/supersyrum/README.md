# SuperSyrum

SuperSyrum brings enemy overlays and Gambits combat assists into one Darktide Mod Framework entry. **Enable ESP** and **Enable Gambits** work independently.

| ESP style | Display |
| --- | --- |
| Basic Boxes | Enemy boxes, names, and health bars using the ESP display options. |
| Emperor Vision | Enemy outlines with configurable colors, range, and filters under **Emperor Vision** in Mod Options. Requires a local copy of Emperor Vision. |

## Installation

1. Close Darktide. Set up the [Darktide Mod Loader](https://github.com/Darktide-Mod-Framework/Darktide-Mod-Loader) and [Darktide Mod Framework](https://github.com/Darktide-Mod-Framework/Darktide-Mod-Framework).
2. Copy the `supersyrum` folder into the game's `mods` directory. Verify the manifest is at `mods/supersyrum/supersyrum.mod`. If you use Vortex, deploy SuperSyrum through Vortex.
3. In `mods/mod_load_order.txt`, replace any `darktide-lua-esp` and `darktide-lua-gambits` entries with a single `supersyrum` line. Keep your other mods' entries.
4. For outlines, extract N17rix's Emperor Vision 1.3 to `mods/emperor_vision`. Remove the standalone `emperor_vision` entry from the load order and keep its folder on disk. SuperSyrum reads the renderer from there. With the outline files absent, ESP uses Basic Boxes.
5. Launch the game and open **Mod Options → SuperSyrum**. On first load, SuperSyrum imports available settings, keybinds, and enabled states for the original ESP and Gambits from the same DMF profile. It also imports saved Emperor Vision settings when it first finds the renderer.

## Finding settings

- **ESP** has the overlay switch, style picker, and **Basic Boxes Display** settings.
- **Gambits** has the main switch, active profile, activation keys, aim settings, triggerbot, and auto guard. **Target Profiles** holds the custom and class-specific targeting rules.
- **Emperor Vision** has the shared outline controls and toggle key. Use **Boss Outlines**, **Elite Outlines**, **Special Outlines**, and **Other Outlines** for individual enemies.

With Alf's DMF Extensions, use the arrows on the tab bar to see more pages. In standard DMF, the same pages appear as headings in Mod Options.

## Testing

Run `luajit check.lua` from `games/darktide` to check registration, settings migration, overlay switching, and independent feature toggles.

In the Psykhanium Meat Grinder, keep ESP enabled and switch **Emperor Vision → Basic Boxes → Emperor Vision** while looking at the same living enemy. Its outline should return without a respawn. Turn ESP off with Gambits enabled and try a configured Gambits activation input on a supported enemy. Then re-enable ESP and turn Gambits off to verify the overlay on its own.

## Sources and credits

| Original mod | Credit and source |
| --- | --- |
| Lua ESP | gir489. [Preserved Lua ESP source and license](../darktide-lua-esp/), archive revision `db417906d5add0a295bc16fd91caa147d6f7656a`. |
| Gambits / Priority Target Auto-Aim | gir489. [Preserved Gambits source and license](../darktide-lua-gambits/), archive revision `05e62fcc997b981ccf3318c1c718e107a579c4cc`. |
| Emperor Vision 1.3 | N17rix. SuperSyrum integrates the renderer through its adapter and uses the original files from your local installation. |

The ESP and Gambits source folders preserve the original standalone mods for reference. SuperSyrum's adaptations are distributed under the included [Apache License 2.0](LICENSE).
