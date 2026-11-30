# Valheaven version.dll proxy

Native x64 shell:

1. Forwards Version APIs to `System32\version.dll`
2. Waits for `mono-2.0-bdwgc.dll`
3. Reuses a loaded Harmony assembly or loads RCDATA 102 (`0Harmony`), then loads resource 101 (`ValheavenModMenu`) via Mono.
4. Calls `Valheaven.Entrypoint.Start` to schedule startup on Unity's main thread. The menu waits for the item database before installing feature hooks.

Users only drop `version.dll`. ILRepack can't merge this Unity assembly (Cecil NRE), so both managed images stay as RCDATA in one PE.

## Build

From `games/valheim`, run the following commands, substituting your Steam game directory. The first command builds the managed payload and runs the offline checks. The second builds the x64 proxy with CMake and MSVC and writes `version.dll` to `games/valheim`.

```powershell
.\Build-And-Validate.ps1 -GamePath "D:\SteamLibrary\steamapps\common\Valheim"
.\Native\VersionProxy\Build-VersionDll.ps1
```

Doesn't touch `winhttp.dll` / Doorstop / BepInEx.

`Embed-Payload.ps1` stages `menu.bin` and `harmony.bin` from the managed Release payload before CMake compiles the resources.
