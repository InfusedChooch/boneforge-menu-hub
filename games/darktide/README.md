# Warhammer 40,000: Darktide

This folder contains two Darktide Mod Framework (DMF) mods, SuperSyrum and Boneforge Observer.

### SuperSyrum

SuperSyrum combines ESP, Gambits, and optional Emperor Vision outlines under one Mod Options entry. See the [SuperSyrum README](supersyrum/README.md) for installation, upgrading, and testing.

The original [Lua ESP](darktide-lua-esp/) and [Gambits](darktide-lua-gambits/) folders preserve the imported source, manifests, and licenses for reference. Their authors and source revisions are listed in the [SuperSyrum credits](supersyrum/README.md#sources-and-credits).

### Boneforge Observer

Install [boneforge-observer](boneforge-observer/) in the game's `mods` folder and enable `boneforge-observer` in the load order. In DMF, enable Info logging and choose the values to record under **Boneforge Observer**. Open a menu that shows a wallet or your operative's talent tree. Open the newest log under `%APPDATA%\Fatshark\Darktide\console_logs` and search for `display baseline` or `display change`.

Observer compares wallet readings across the shared wallet widget, inventory and crafting menus. A new session or operative starts a fresh baseline. A change line gives the currency, new value, previous value, signed difference and source screen. Talent points are tracked separately for each view and layout.

For a one-item check, open your inventory and record the credits baseline and the quoted item value. After selling once, look for `currency notice` and the next credits reading. A notice reports what the UI announced. Only a wallet reading establishes the new displayed balance. If the selling screen does not refresh its wallet, reopen inventory. For errors, search the same log for `UI alert` and DMF's `[ERROR]` entries.

With wallet logging enabled, successful purchases at Requisition and Brunt's Armoury produce numbered `armoury purchase` entries. Match the item, quoted credit price and last displayed balance to the wallet refresh with the same number. Rapid purchases can share a final balance. If the shop closes before the refresh, the receipt marks the reading unavailable.

With talent logging enabled, `talent allocated` and `talent refunded` entries record node names, old and new ranks and the signed change in points spent. These describe edits visible in your own talent tree. Opening the tree or changing presets establishes a baseline.

### Game source reference

The [Darktide source fork](https://github.com/InfusedChooch/Darktide-Source-Code) is pinned as a Git submodule at `external/Darktide-Source-Code/`. The initial pin is the [1.13.4 script snapshot](https://github.com/InfusedChooch/Darktide-Source-Code/commit/e46b8926cfa3fa35503e4b80b15aab7a804314e4). This reference is used to compare script paths and signatures when diagnosing compatibility after a game update.

From the hub root, fetch the pinned checkout with:

```powershell
git submodule update --init -- games/darktide/external/Darktide-Source-Code
```

When updating the pin, record the Darktide patch that the new commit represents and rerun the checks below.

### Installation

Close Darktide and make sure the Darktide Mod Loader and Darktide Mod Framework are active. Follow the [SuperSyrum install instructions](supersyrum/README.md#installation) above. To install Observer, copy `boneforge-observer` into the game's `mods` directory and add `boneforge-observer` to `mods/mod_load_order.txt`. If you use Vortex, deploy the mod there so it persists across deployments.

### After a game update

Run `luajit check.lua` from this directory. It checks the original mod sources, SuperSyrum's registration, settings import and overlay switching, and Observer's diagnostic hooks.

Follow the [SuperSyrum in-game check](supersyrum/README.md#testing) in the Psykhanium and check the Darktide console log for new Lua errors.
