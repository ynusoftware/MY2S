[CmdletBinding()]
param(
    [string]$ToolchainRoot,

    # Optional compatibility input. This may point directly at LLVM-MinGW;
    # CMake and Ninja are discovered independently from PATH.
    [string]$NativeToolsRoot,

    [string]$TabbyRoot,
    [string]$BuildDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "build"),
    [string]$OutputDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "dist\MY2S"),
    [string]$IconPath
)

$ErrorActionPreference = "Stop"

function Test-LlvmMinGwRoot([string]$Path) {
    if (-not $Path) { return $false }
    $bin = Join-Path $Path "bin"
    $hasC = (Test-Path (Join-Path $bin "clang.exe")) -or
        (Test-Path (Join-Path $bin "x86_64-w64-mingw32-clang.exe"))
    $hasCxx = (Test-Path (Join-Path $bin "clang++.exe")) -or
        (Test-Path (Join-Path $bin "x86_64-w64-mingw32-clang++.exe"))
    return ($hasC -and $hasCxx)
}

# Older versions prompted for NativeToolsRoot and users supplied the LLVM-MinGW
# directory there. Continue accepting that input, but do not mistake it for
# a GCC/CMake/Make bundle.
if (-not $ToolchainRoot -and (Test-LlvmMinGwRoot $NativeToolsRoot)) {
    $ToolchainRoot = $NativeToolsRoot
    $NativeToolsRoot = $null
}
if (-not $ToolchainRoot) {
    $searchRoots = @(
        (Split-Path -Parent $PSScriptRoot),
        (Join-Path $env:SystemDrive "Tools"),
        (Join-Path $HOME "Tools"),
        $HOME,
        $env:TEMP
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Container) } |
        Select-Object -Unique

    $toolchainCandidate = $null
    foreach ($root in $searchRoots) {
        $toolchainCandidate = Get-ChildItem -LiteralPath $root -Directory -Recurse -Filter "*llvm-mingw*" -ErrorAction SilentlyContinue |
            Where-Object { Test-LlvmMinGwRoot $_.FullName } |
            Select-Object -First 1
        if ($toolchainCandidate) { break }
    }
    if (-not $toolchainCandidate) {
        throw "Could not find LLVM-MinGW. Pass -ToolchainRoot with the extracted LLVM-MinGW directory."
    }
    $ToolchainRoot = $toolchainCandidate.FullName
}
$ToolchainRoot = (Resolve-Path -LiteralPath $ToolchainRoot).Path
if (-not (Test-LlvmMinGwRoot $ToolchainRoot)) {
    throw "ToolchainRoot is not a recognized LLVM-MinGW directory: $ToolchainRoot"
}

$toolBin = Join-Path $ToolchainRoot "bin"
$clangExe = @("clang.exe", "x86_64-w64-mingw32-clang.exe") |
    ForEach-Object { Join-Path $toolBin $_ } |
    Where-Object { Test-Path -LiteralPath $_ } |
    Select-Object -First 1
$clangxxExe = @("clang++.exe", "x86_64-w64-mingw32-clang++.exe") |
    ForEach-Object { Join-Path $toolBin $_ } |
    Where-Object { Test-Path -LiteralPath $_ } |
    Select-Object -First 1
if (-not $clangExe -or -not $clangxxExe) {
    throw "LLVM-MinGW must provide both C and C++ Clang drivers in bin\."
}
foreach ($tool in @("ld.lld.exe", "llvm-ar.exe")) {
    if (-not (Test-Path -LiteralPath (Join-Path $toolBin $tool))) {
        throw "LLVM-MinGW is missing bin\$tool."
    }
}
$forbiddenToolchainRuntime = Get-ChildItem -LiteralPath $ToolchainRoot -Filter "msys-2.0.dll" -File -Recurse -ErrorAction SilentlyContinue
if ($forbiddenToolchainRuntime) {
    throw "Toolchain contains msys-2.0.dll. MY2S must not package an MSYS runtime."
}
Write-Host "LLVM-MinGW: $ToolchainRoot" -ForegroundColor Green

# MY2S is built with CMake + Ninja + Clang. LLVM-MinGW does not ship CMake,
# Ninja, GNU Make, or GCC; discover the actual native build tools separately.
$cmakeCommand = Get-Command cmake.exe -ErrorAction SilentlyContinue
$ninjaCommand = Get-Command ninja.exe -ErrorAction SilentlyContinue
if (-not $cmakeCommand) { throw "cmake.exe was not found on PATH. Install/use a native Windows CMake distribution." }
if (-not $ninjaCommand) { throw "ninja.exe was not found on PATH. Install/use a native Windows Ninja executable." }
$cmakeSource = (Resolve-Path -LiteralPath $cmakeCommand.Source).Path
$ninjaSource = (Resolve-Path -LiteralPath $ninjaCommand.Source).Path
$cmakeInstallRoot = Split-Path -Parent (Split-Path -Parent $cmakeSource)
$cmakeShare = Join-Path $cmakeInstallRoot "share"
$cmakeModules = @(Get-ChildItem -LiteralPath $cmakeShare -Directory -Filter "cmake*" -ErrorAction SilentlyContinue)
if (-not $cmakeModules) {
    throw "Could not locate CMake's share\cmake* modules beside $cmakeSource."
}
Write-Host "CMake: $cmakeSource" -ForegroundColor Green
Write-Host "Ninja: $ninjaSource" -ForegroundColor Green

if (-not $TabbyRoot) {
    $tabbyVersion = "1.0.238"
    $tabbyArchive = Join-Path $env:TEMP "tabby-$tabbyVersion-portable-x64.zip"
    $tabbyUrl = "https://github.com/Eugeny/tabby/releases/download/v$tabbyVersion/tabby-$tabbyVersion-portable-x64.zip"
    $tabbySha256 = "56de045fbb5a74d586903367d3f7227276d538281b0068d8132de3318cdd5019"
    if (-not (Test-Path -LiteralPath $tabbyArchive -PathType Leaf)) {
        Write-Host "Downloading Tabby portable x64 v$tabbyVersion..."
        Invoke-WebRequest -Uri $tabbyUrl -OutFile $tabbyArchive
    } else {
        Write-Host "Reusing cached Tabby archive: $tabbyArchive" -ForegroundColor Green
    }
    $actualTabbyHash = (Get-FileHash -LiteralPath $tabbyArchive -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualTabbyHash -ne $tabbySha256) {
        throw "Tabby portable archive SHA-256 mismatch. Delete the cached ZIP and rerun to download a clean copy."
    }
    $tabbyExtract = Join-Path $env:TEMP "MY2S-Tabby-$tabbyVersion"
    $cachedTabbyExe = Get-ChildItem -LiteralPath $tabbyExtract -Filter "Tabby.exe" -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cachedTabbyExe) {
        Write-Host "Reusing extracted Tabby: $($cachedTabbyExe.Directory.FullName)" -ForegroundColor Green
        $tabbyExecutable = $cachedTabbyExe
    } else {
        New-Item -ItemType Directory -Force -Path $tabbyExtract | Out-Null
        Expand-Archive -LiteralPath $tabbyArchive -DestinationPath $tabbyExtract -Force
        $tabbyExecutable = Get-ChildItem -LiteralPath $tabbyExtract -Filter "Tabby.exe" -File -Recurse | Select-Object -First 1
    }
    if (-not $tabbyExecutable) { throw "Tabby.exe was not found in the verified portable archive." }
    $TabbyRoot = $tabbyExecutable.Directory.FullName
} else {
    $TabbyRoot = (Resolve-Path -LiteralPath $TabbyRoot).Path
}

$BuildDir = [IO.Path]::GetFullPath($BuildDir)
$OutputDir = [IO.Path]::GetFullPath($OutputDir)
$tabbyExe = Join-Path $TabbyRoot "Tabby.exe"
if (-not (Test-Path -LiteralPath $tabbyExe)) {
    throw "TabbyRoot must be the extracted Tabby portable-x64 folder containing Tabby.exe."
}
if (-not $IconPath) {
    $IconPath = Read-Host "Enter the full path to the MY2S .ico file to apply to the Tabby launcher"
}
if ([IO.Path]::GetExtension($IconPath) -ine ".ico" -or -not (Test-Path -LiteralPath $IconPath -PathType Leaf)) {
    throw "A valid .ico file is required. Supply -IconPath or enter an existing .ico file when prompted."
}
$IconPath = (Resolve-Path -LiteralPath $IconPath).Path

$cache = Join-Path $BuildDir "CMakeCache.txt"
if (-not (Test-Path -LiteralPath $cache)) { throw "No CMake build found at $BuildDir. Build MY2S first." }
$cacheText = Get-Content -LiteralPath $cache -Raw
if ($cacheText -notmatch "MY2S_STATIC_WINDOWS_RUNTIME:BOOL=ON") {
    throw "Reconfigure MY2S with -DMY2S_STATIC_WINDOWS_RUNTIME=ON and rebuild before packaging."
}
if ($cacheText -notmatch "CMAKE_GENERATOR:INTERNAL=Ninja") {
    throw "This portable build script expects the MY2S build directory to use the Ninja generator."
}

if (Test-Path -LiteralPath $OutputDir) { Remove-Item -LiteralPath $OutputDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

& $cmakeSource --install $BuildDir --prefix $OutputDir
if ($LASTEXITCODE -ne 0) { throw "CMake install failed with exit code $LASTEXITCODE." }

# Bundle only the native build tools actually used by this project.
$runtimeTools = Join-Path $OutputDir "runtime\tools"
$cmakeBin = Join-Path $runtimeTools "cmake\bin"
$cmakeShareDestination = Join-Path $runtimeTools "cmake\share"
$ninjaBin = Join-Path $runtimeTools "ninja\bin"
$toolchainDestination = Join-Path $OutputDir "toolchain"
New-Item -ItemType Directory -Force -Path $cmakeBin, $cmakeShareDestination, $ninjaBin | Out-Null
Copy-Item -LiteralPath $cmakeSource -Destination (Join-Path $cmakeBin "cmake.exe") -Force
foreach ($moduleDirectory in $cmakeModules) {
    Copy-Item -LiteralPath $moduleDirectory.FullName -Destination $cmakeShareDestination -Recurse -Force
}
Copy-Item -LiteralPath $ninjaSource -Destination (Join-Path $ninjaBin "ninja.exe") -Force
Copy-Item -LiteralPath $ToolchainRoot -Destination $toolchainDestination -Recurse -Force

# Reject MSYS2/Cygwin runtime DLLs immediately. Bash is handled after all
# package sources have been staged so an incidental copy can be removed and
# its exact origin in the staged tree is reported instead of aborting packaging.
$runtimeDlls = Get-ChildItem -LiteralPath $OutputDir -Filter "msys-2.0.dll" -File -Recurse -ErrorAction SilentlyContinue
if ($runtimeDlls) { throw "Package contains msys-2.0.dll: $($runtimeDlls[0].FullName)" }
$cygwinDlls = Get-ChildItem -LiteralPath $OutputDir -Filter "cygwin1.dll" -File -Recurse -ErrorAction SilentlyContinue
if ($cygwinDlls) { throw "Package contains cygwin1.dll: $($cygwinDlls[0].FullName)" }

$tabbyDestination = Join-Path $OutputDir "terminal"
New-Item -ItemType Directory -Force -Path $tabbyDestination | Out-Null
Get-ChildItem -LiteralPath $TabbyRoot -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $tabbyDestination -Recurse -Force
}
$tabbyExe = Join-Path $tabbyDestination "Tabby.exe"
$dataDir = Join-Path $tabbyDestination "data"
New-Item -ItemType Directory -Force -Path $dataDir | Out-Null
Copy-Item -LiteralPath $IconPath -Destination (Join-Path $tabbyDestination "MY2S.ico") -Force

# MY2S does not ship Bash or BusyBox. Strip incidental copies from upstream
# tool distributions and report each path; the final audit below verifies none
# remain in the staged package.
$forbiddenShellFiles = @(
    Get-ChildItem -LiteralPath $OutputDir -Filter "bash.exe" -File -Recurse -ErrorAction SilentlyContinue
    Get-ChildItem -LiteralPath $OutputDir -Filter "busybox*.exe" -File -Recurse -ErrorAction SilentlyContinue
)
foreach ($shellFile in $forbiddenShellFiles) {
    Write-Warning "Excluding forbidden shell utility from package: $($shellFile.FullName)"
    Remove-Item -LiteralPath $shellFile.FullName -Force
}

# A portable Tabby data directory keeps configuration inside the MY2S package.
# The MYSH profile itself is written by my2s.exe at launch so it survives relocation.
$shortcutPath = Join-Path $OutputDir "MY2S Terminal.lnk"
$wsh = New-Object -ComObject WScript.Shell
$shortcut = $wsh.CreateShortcut($shortcutPath)
$shortcut.TargetPath = Join-Path $OutputDir "my2s.exe"
$shortcut.WorkingDirectory = $OutputDir
$shortcut.IconLocation = (Join-Path $tabbyDestination "MY2S.ico") + ",0"
$shortcut.Description = "MY2S Terminal (Tabby)"
$shortcut.Save()

$requiredApps = @("my2s.exe", "mysh.exe", "ysedit.exe", "ycomp.exe", "gy++.exe", "gyy.exe", "shlang.exe", "ishai.exe")
$bin = Join-Path $OutputDir "bin"
foreach ($app in $requiredApps) {
    if (-not (Test-Path -LiteralPath (Join-Path $bin $app))) {
        throw "Expected application executable was not installed: bin\$app"
    }
}
Copy-Item -LiteralPath (Join-Path $bin "my2s.exe") -Destination (Join-Path $OutputDir "my2s.exe") -Force

# Final package audit: no MSYS2/Cygwin runtime or shell compatibility executables.
$forbiddenNames = @("msys-2.0.dll", "cygwin1.dll", "bash.exe", "busybox.exe", "busybox64.exe", "mintty.exe")
foreach ($name in $forbiddenNames) {
    $found = Get-ChildItem -LiteralPath $OutputDir -Filter $name -File -Recurse -ErrorAction SilentlyContinue
    if ($found) { throw "Forbidden compatibility runtime file found in package: $($found[0].FullName)" }
}
if (-not (Test-Path -LiteralPath $tabbyExe)) { throw "Tabby was not staged correctly." }

Write-Host ""
Write-Host "Portable MY2S package staged at: $OutputDir" -ForegroundColor Green
Write-Host "Terminal: bundled portable Tabby; MYSH is its configured default shell." -ForegroundColor Green
Write-Host "Native tools: CMake, Ninja, and LLVM-MinGW Clang/Clang++." -ForegroundColor Green
Write-Host "MSYS2, Cygwin, Bash, BusyBox, and Mintty runtime files: none." -ForegroundColor Green
Write-Host "Custom Tabby icon: $IconPath" -ForegroundColor Green
Write-Host "Test the package on a clean Windows x64 machine before creating MY2S-Setup.exe."
