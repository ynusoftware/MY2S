[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ToolchainRoot,

    [string]$BuildDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "build"),
    [string]$OutputDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "dist\\MY2S")
)

$ErrorActionPreference = "Stop"
$ToolchainRoot = (Resolve-Path -LiteralPath $ToolchainRoot).Path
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

$requiredApps = @("my2s.exe", "mysh.exe", "ysedit.exe", "ycomp.exe", "gy++.exe", "gyy.exe", "shlang.exe", "ishai.exe")
$bin = Join-Path $OutputDir "bin"
foreach ($app in $requiredApps) {
    if (-not (Test-Path -LiteralPath (Join-Path $bin $app))) {
        throw "Expected application executable was not installed: bin\\$app"
    }
}

Write-Host ""
Write-Host "Portable MY2S package staged at: $OutputDir" -ForegroundColor Green
Write-Host "Bundled compiler toolchain: $destinationToolchain"
Write-Host "No MSYS2 runtime is included. Test this folder on a clean Windows x64 machine before creating MY2S-Setup.exe."
