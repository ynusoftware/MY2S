[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ToolchainRoot,

    [Parameter(Mandatory = $true)]
    [string]$Msys2Root,

    [Parameter(Mandatory = $true)]
    [string]$AlacrittyExe,

    [string]$BuildDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "build"),
    [string]$OutputDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "dist\\MY2S")
)

$ErrorActionPreference = "Stop"
$ToolchainRoot = (Resolve-Path -LiteralPath $ToolchainRoot).Path
$Msys2Root = (Resolve-Path -LiteralPath $Msys2Root).Path
$AlacrittyExe = (Resolve-Path -LiteralPath $AlacrittyExe).Path
$BuildDir = [IO.Path]::GetFullPath($BuildDir)
$OutputDir = [IO.Path]::GetFullPath($OutputDir)
$toolBin = Join-Path $ToolchainRoot "bin"

# Require a redistributable LLVM-MinGW-style toolchain, not an MSYS2 prefix.
foreach ($tool in @("clang.exe", "clang++.exe", "ld.lld.exe", "llvm-ar.exe")) {
    if (-not (Test-Path -LiteralPath (Join-Path $toolBin $tool))) {
        throw ("Portable toolchain is missing bin\\{0}: {1}" -f $tool, $ToolchainRoot)
    }
}
$msysRuntime = Get-ChildItem -LiteralPath $ToolchainRoot -Filter "msys-2.0.dll" -File -Recurse -ErrorAction SilentlyContinue
if ($msysRuntime) {
    throw "The selected toolchain contains msys-2.0.dll. Do not bundle an MSYS2 installation; provide a standalone LLVM-MinGW toolchain."
}
$cache = Join-Path $BuildDir "CMakeCache.txt"
if (-not (Test-Path -LiteralPath $cache)) {
    throw "No CMake build found at $BuildDir. Build MY2S first."
}
$cacheText = Get-Content -LiteralPath $cache -Raw
if ($cacheText -notmatch "MY2S_STATIC_WINDOWS_RUNTIME:BOOL=ON") {
    throw "Reconfigure MY2S with -DMY2S_STATIC_WINDOWS_RUNTIME=ON and rebuild before packaging."
}

if (Test-Path -LiteralPath $OutputDir) {
    Remove-Item -LiteralPath $OutputDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

$cmake = Get-Command cmake.exe -ErrorAction SilentlyContinue
if (-not $cmake) { throw "cmake.exe was not found on PATH." }
& $cmake.Source --install $BuildDir --prefix $OutputDir
if ($LASTEXITCODE -ne 0) { throw "CMake install failed with exit code $LASTEXITCODE." }

$destinationToolchain = Join-Path $OutputDir "toolchain"
Copy-Item -LiteralPath $ToolchainRoot -Destination $destinationToolchain -Recurse -Force

# Bundle the MSYS2 runtime/userland needed by Bash. End users do not need an
# independently installed MSYS2 environment.
$msysBin = Join-Path $Msys2Root "usr\\bin"
foreach ($required in @("bash.exe", "msys-2.0.dll")) {
    if (-not (Test-Path -LiteralPath (Join-Path $msysBin $required))) {
        throw "Bundled Bash runtime is missing usr\\bin\\$required"
    }
}
$destinationMsys = Join-Path $OutputDir "runtime\\msys2"
New-Item -ItemType Directory -Force -Path $destinationMsys | Out-Null
# Bundle MSYS2 userland utilities (Git, GNU Make, CMake) and the native
# MinGW-w64 GCC toolchain. These are separate from the LLVM-MinGW Clang toolchain.
$mingwSource = Join-Path $Msys2Root "mingw64"
foreach ($required in @("bin\\gcc.exe", "bin\\g++.exe")) {
    if (-not (Test-Path -LiteralPath (Join-Path $mingwSource $required))) {
        throw "MSYS2 MinGW-w64 GCC is missing: $required. Install mingw-w64-x86_64-gcc."
    }
}
$destinationMingw = Join-Path $OutputDir "runtime\\mingw64"
Copy-Item -LiteralPath $mingwSource -Destination $destinationMingw -Recurse -Force
$homeRoot = Join-Path $OutputDir "home"
New-Item -ItemType Directory -Force -Path (Join-Path $homeRoot "default") | Out-Null
foreach ($directory in @("usr\\bin", "usr\\lib", "usr\\share", "etc")) {
    $source = Join-Path $Msys2Root $directory
    if (Test-Path -LiteralPath $source) {
        $destination = Join-Path $destinationMsys $directory
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
        Copy-Item -LiteralPath $source -Destination $destination -Recurse -Force
    }
}

$terminalDir = Join-Path $OutputDir "runtime\\terminal"
New-Item -ItemType Directory -Force -Path $terminalDir | Out-Null
Copy-Item -LiteralPath $AlacrittyExe -Destination (Join-Path $terminalDir "alacritty.exe") -Force
$configDir = Join-Path $OutputDir "config"
New-Item -ItemType Directory -Force -Path $configDir | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot "alacritty.toml") -Destination (Join-Path $configDir "alacritty.toml") -Force

# Fail packaging early if any requested developer command is absent.
foreach ($tool in @("git.exe", "make.exe", "cmake.exe")) {
    if (-not (Test-Path -LiteralPath (Join-Path $Msys2Root "usr\\bin\\$tool"))) {
        throw "Bundled MSYS2 userland is missing usr\\bin\\$tool."
    }
}
foreach ($tool in @("gcc.exe", "g++.exe")) {
    if (-not (Test-Path -LiteralPath (Join-Path $destinationMingw "bin\\$tool"))) {
        throw "Bundled MinGW-w64 toolchain is missing bin\\$tool."
    }
}
foreach ($tool in @("clang.exe", "clang++.exe")) {
    if (-not (Test-Path -LiteralPath (Join-Path $destinationToolchain "bin\\$tool"))) {
        throw "Bundled LLVM-MinGW toolchain is missing bin\\$tool."
    }
}

$requiredApps = @("my2s.exe", "mysh.exe", "ysedit.exe", "ycomp.exe", "gy++.exe", "gyy.exe", "shlang.exe", "ishai.exe")
$bin = Join-Path $OutputDir "bin"
foreach ($app in $requiredApps) {
    if (-not (Test-Path -LiteralPath (Join-Path $bin $app))) {
        throw "Expected application executable was not installed: bin\\$app"
    }
}

Write-Host ""
Write-Host "Portable MY2S package staged at: $OutputDir" -ForegroundColor Green
Write-Host "Bundled compiler toolchains: LLVM-MinGW (Clang) and MSYS2 MinGW-w64 (GCC/G++)"
Write-Host "Bundled tools: Git, GNU Make, CMake, GCC, G++, and Clang." -ForegroundColor Green
Write-Host "Bundled terminal: Alacritty; bundled shell: Bash; no separate MSYS2 installation is required." -ForegroundColor Green
Write-Host "Test this folder on a clean Windows x64 machine before creating MY2S-Setup.exe."
