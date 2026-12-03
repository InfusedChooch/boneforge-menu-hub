# Scaffold build for Valheaven version.dll (x64). Requires CMake + MSVC.
param(
    [string]$Config = 'RelWithDebInfo',
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Resolve-CMake {
    $cmd = Get-Command cmake -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (Test-Path -LiteralPath $vswhere) {
        $vs = & $vswhere -latest -products * -property installationPath
        if ($vs) {
            $candidate = Join-Path $vs 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
            if (Test-Path -LiteralPath $candidate) { return $candidate }
        }
    }
    foreach ($p in @(
        'C:\Program Files\CMake\bin\cmake.exe',
        'C:\Program Files (x86)\CMake\bin\cmake.exe'
    )) {
        if (Test-Path -LiteralPath $p) { return $p }
    }
    throw 'cmake.exe not found. Install Visual Studio CMake tools or add cmake to PATH.'
}

$cmake = Resolve-CMake
& (Join-Path $PSScriptRoot 'Embed-Payload.ps1') -RepoRoot $RepoRoot

# Keep Windows profile paths out of the native DLL and debug symbols.
$buildRoot = (Resolve-Path -LiteralPath $env:ProgramData).ProviderPath
$work = Join-Path $buildRoot ('Valheaven-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$temp, $tmp = $env:TEMP, $env:TMP
try {
    New-Item -ItemType Directory -Path "$work\src", "$work\temp" | Out-Null
    Copy-Item -Path "$PSScriptRoot\*" -Include '*.c', '*.h', '*.rc', '*.def', '*.bin', 'CMakeLists.txt' -Destination "$work\src"
    $env:TEMP = $env:TMP = "$work\temp"

    # No -G: CMake picks the installed Visual Studio.
    & $cmake -S "$work\src" -B "$work\build" -A x64
    if ($LASTEXITCODE -ne 0) { throw "cmake configure failed: $LASTEXITCODE" }
    & $cmake --build "$work\build" --config $Config
    if ($LASTEXITCODE -ne 0) { throw "cmake build failed: $LASTEXITCODE" }

    $output = Join-Path $work "build\$Config"
    $dll = Join-Path $output 'version.dll'
    $pdb = Join-Path $output 'version.pdb'
    Copy-Item -LiteralPath $dll -Destination $RepoRoot -Force
    Write-Host "Ship artifact: $(Join-Path $RepoRoot 'version.dll')"
    if (Test-Path -LiteralPath $pdb) {
        Copy-Item -LiteralPath $pdb -Destination $RepoRoot -Force
        Write-Host "Ship artifact: $(Join-Path $RepoRoot 'version.pdb')"
    }
}
finally {
    $env:TEMP, $env:TMP = $temp, $tmp
    if (Test-Path -LiteralPath $work) {
        $created = Get-Item -LiteralPath $work
        if ($created.FullName -ne $work -or $created.Parent.FullName -ne $buildRoot -or ($created.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Unexpected native build directory: $work"
        }
        Remove-Item -LiteralPath $created.FullName -Recurse -Force -ErrorAction Continue
    }
}
