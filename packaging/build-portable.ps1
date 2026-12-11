[CmdletBinding()]
param(
    [string]$ToolchainRoot,

    [Parameter(Mandatory = $true)]
    [string]$NativeToolsRoot,

    [string]$TabbyRoot,

    [string]$BuildDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "build"),
    [string]$OutputDir = (Join-Path (Split-Path -Parent $PSScriptRoot) "dist\MY2S"),
    [string]$IconPath
)

$ErrorActionPreference = "Stop"

# Locate a standalone LLVM-MinGW installation automatically when no path is supplied.
if (-not $ToolchainRoot) {
    $searchRoots = @(
        (Split-Path -Parent $PSScriptRoot),
        $HOME,
        (Join-Path $env:SystemDrive "\Tools"),
        (Join-Path $env:SystemDrive "\"),
        $env:TEMP
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Container) } |
        Select-Object -Unique
    $toolchainCandidates = foreach ($root in $searchRoots) {
        Get-ChildItem -LiteralPath $root -Directory -Recurse -Filter "*llvm-mingw*" -ErrorAction SilentlyContinue |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "bin\clang.exe") }
    }
    $toolchainCandidate = $toolchainCandidates | Select-Object -First 1
    if (-not $toolchainCandidate) {
        throw "Could not find an LLVM-MinGW folder. Place it in C:\Tools or under your user/repository folder, or pass -ToolchainRoot."
    }
    $ToolchainRoot = $toolchainCandidate.FullName
    Write-Host "Found LLVM-MinGW: $ToolchainRoot" -ForegroundColor Green
}
$ToolchainRoot = (Resolve-Path -LiteralPath $ToolchainRoot).Path
$NativeToolsRoot = (Resolve-Path -LiteralPath $NativeToolsRoot).Path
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
    if ($actualTabbyHash -ne $tabbySha256) { throw "Tabby portable archive SHA-256 mismatch. Delete the cached ZIP and rerun to download a clean copy." }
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
$toolBin = Join-Path $ToolchainRoot "bin"

# The portable environment must not contain an MSYS/Cygwin runtime.
foreach ($tool in @("clang.exe", "clang++.exe", "ld.lld.exe", "llvm-ar.exe")) {
    if (-not (Test-Path -LiteralPath (Join-Path $toolBin $tool))) {
        throw ("Standalone LLVM-MinGW is missing bin\{0}: {1}" -f $tool, $ToolchainRoot)
    }
}
$forbidden = Get-ChildItem -LiteralPath $ToolchainRoot -Filter "msys-2.0.dll" -File -Recurse -ErrorAction SilentlyContinue
if ($forbidden) { throw "Toolchain contains msys-2.0.dll. MY2S must not package an MSYS runtime." }

$nativeLayout = @{
    CMake = Join-Path $NativeToolsRoot "cmake"
    Make  = Join-Path $NativeToolsRoot "make"
    GCC   = Join-Path $NativeToolsRoot "gcc"
}
$cmakeExe = Join-Path $nativeLayout.CMake "bin\cmake.exe"
$makeExe = Join-Path $nativeLayout.Make "bin\make.exe"
$gccExe = Join-Path $nativeLayout.GCC "bin\gcc.exe"
$gxxExe = Join-Path $nativeLayout.GCC "bin\g++.exe"
foreach ($required in @($cmakeExe, $makeExe, $gccExe, $gxxExe)) {
    if (-not (Test-Path -LiteralPath $required)) {
        throw "Native tools bundle is incomplete. Expected cmake\bin\cmake.exe, make\bin\make.exe, gcc\bin\gcc.exe and gcc\bin\g++.exe under $NativeToolsRoot. Git is optional and is not bundled."
    }
}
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

if (Test-Path -LiteralPath $OutputDir) { Remove-Item -LiteralPath $OutputDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

& $cmakeExe --install $BuildDir --prefix $OutputDir
if ($LASTEXITCODE -ne 0) { throw "CMake install failed with exit code $LASTEXITCODE." }

Copy-Item -LiteralPath $ToolchainRoot -Destination (Join-Path $OutputDir "toolchain") -Recurse -Force
$runtimeTools = Join-Path $OutputDir "runtime\tools"
New-Item -ItemType Directory -Force -Path $runtimeTools | Out-Null
foreach ($name in @("cmake", "make", "gcc")) {
    Copy-Item -LiteralPath $nativeLayout[$name.Substring(0,1).ToUpper()+$name.Substring(1)] -Destination (Join-Path $runtimeTools $name) -Recurse -Force
}

# Reject MSYS/Cygwin runtime payloads rather than quietly shipping another MSYS-based shell.
$runtimeDlls = Get-ChildItem -LiteralPath $runtimeTools -Filter "msys-2.0.dll" -File -Recurse -ErrorAction SilentlyContinue
if ($runtimeDlls) { throw "NativeToolsRoot contains msys-2.0.dll ($($runtimeDlls[0].FullName)). Supply a genuinely native Windows tools bundle." }
$bashFiles = Get-ChildItem -LiteralPath $runtimeTools -Filter "bash.exe" -File -Recurse -ErrorAction SilentlyContinue
if ($bashFiles) { throw "NativeToolsRoot contains bash.exe. MY2S does not bundle Bash." }

$tabbyDestination = Join-Path $OutputDir "terminal"
New-Item -ItemType Directory -Force -Path $tabbyDestination | Out-Null
Get-ChildItem -LiteralPath $TabbyRoot -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $tabbyDestination -Recurse -Force
}
$tabbyExe = Join-Path $tabbyDestination "Tabby.exe"
$dataDir = Join-Path $tabbyDestination "data"
New-Item -ItemType Directory -Force -Path $dataDir | Out-Null
Copy-Item -LiteralPath $IconPath -Destination (Join-Path $tabbyDestination "MY2S.ico") -Force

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
$rootLauncher = Join-Path $OutputDir "my2s.exe"
Copy-Item -LiteralPath (Join-Path $bin "my2s.exe") -Destination $rootLauncher -Force

# Final package audit: no MSYS2/Cygwin runtime or Bash/Mintty executable may ship.
$forbiddenNames = @("msys-2.0.dll", "cygwin1.dll", "bash.exe", "mintty.exe")
foreach ($name in $forbiddenNames) {
    $found = Get-ChildItem -LiteralPath $OutputDir -Filter $name -File -Recurse -ErrorAction SilentlyContinue
    if ($found) { throw "Forbidden compatibility runtime file found in package: $($found[0].FullName)" }
}
if (-not (Test-Path -LiteralPath $tabbyExe)) { throw "Tabby was not staged correctly." }

Write-Host ""
Write-Host "Portable MY2S package staged at: $OutputDir" -ForegroundColor Green
Write-Host "Terminal: bundled portable Tabby; MYSH is its configured default shell." -ForegroundColor Green
Write-Host "Native tools: CMake, GNU Make, GCC/G++, and LLVM-MinGW Clang/Clang++. Git is not bundled." -ForegroundColor Green
Write-Host "MSYS2, Cygwin, Bash, and Mintty runtime files: none." -ForegroundColor Green
Write-Host "Custom Tabby icon: $IconPath" -ForegroundColor Green
Write-Host "Test the package on a clean Windows x64 machine before creating MY2S-Setup.exe."
