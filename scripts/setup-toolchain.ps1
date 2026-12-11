$ErrorActionPreference = "Stop"

$version = "20261202"
$url = "https://github.com/mstorsjo/llvm-mingw/releases/download/$version/llvm-mingw-$version-ucrt-x86_64.zip"
$expectedSha256 = "89853ceeae5863c9e69b13576d0da910b586aff5b250a3a4c2951cd71b497158"
$root = Join-Path $PSScriptRoot "..\.tools\llvm-mingw"
$archive = Join-Path $env:TEMP "llvm-mingw-$version-ucrt-x86_64.zip"

Write-Host "Downloading standalone LLVM-MinGW (Clang/LLD, UCRT, x86_64)..."
Invoke-WebRequest -Uri $url -OutFile $archive
$actualSha256 = (Get-FileHash -Path $archive -Algorithm SHA256).Hash.ToLowerInvariant()
if ($actualSha256 -ne $expectedSha256) {
    throw "LLVM-MinGW archive hash mismatch. Expected $expectedSha256, got $actualSha256"
}

if (Test-Path -LiteralPath $root) {
    Remove-Item -LiteralPath $root -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $root | Out-Null
Expand-Archive -Path $archive -DestinationPath $root

$compiler = Get-ChildItem -Path $root -Filter "x86_64-w64-mingw32-clang++.exe" -File -Recurse | Select-Object -First 1
if (-not $compiler) {
    throw "Could not find x86_64-w64-mingw32-clang++.exe in the extracted toolchain."
}
$bin = $compiler.Directory.FullName
$env:Path = "$bin;$env:Path"

Write-Host ""
Write-Host "LLVM-MinGW is ready for this PowerShell session."
Write-Host "Compiler directory: $bin"
Write-Host "Make sure Ninja and CMake 3.24+ are installed."
Write-Host ""
Write-Host "Configure MY2S with:"
Write-Host 'cmake -S . -B build -G Ninja -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ -DCMAKE_C_COMPILER_TARGET=x86_64-w64-windows-gnu -DCMAKE_CXX_COMPILER_TARGET=x86_64-w64-windows-gnu'
