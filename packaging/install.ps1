$ErrorActionPreference = "Stop"
$packageRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$installRoot = Join-Path $env:LOCALAPPDATA "Programs\MY2S"
$bin = Join-Path $installRoot "bin"
$toolchainBin = Join-Path $installRoot "toolchain\bin"

New-Item -ItemType Directory -Force -Path $installRoot | Out-Null

# Recreate the branded terminal shortcut with paths rooted at the installed location.
$tabbyIcon = Join-Path $installRoot "terminal\MY2S.ico"
if (Test-Path -LiteralPath $tabbyIcon) {
    $shortcutPath = Join-Path $installRoot "MY2S Terminal.lnk"
    $wsh = New-Object -ComObject WScript.Shell
    $shortcut = $wsh.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = Join-Path $installRoot "my2s.exe"
    $shortcut.WorkingDirectory = $installRoot
    $shortcut.IconLocation = "$tabbyIcon,0"
    $shortcut.Description = "MY2S Terminal (Tabby)"
    $shortcut.Save()
}
Get-ChildItem -LiteralPath $packageRoot -Force | Where-Object { $_.Name -notin @("install.ps1", "uninstall.ps1") } | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $installRoot -Recurse -Force
}

# Make both MY2S applications and the bundled native compiler available.
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
$entries = @()
if ($userPath) { $entries = $userPath -split ";" | Where-Object { $_ } }
foreach ($pathEntry in @($bin, $toolchainBin)) {
    if ((Test-Path -LiteralPath $pathEntry) -and -not ($entries | Where-Object { $_.TrimEnd("\") -ieq $pathEntry.TrimEnd("\") })) {
        $entries += $pathEntry
    }
}
[Environment]::SetEnvironmentVariable("Path", ($entries -join ";"), "User")

$runtimeSettings = @{
    SHAY_STDLIB = (Join-Path $installRoot "share\shay\siil")
    Y_RUNTIME_ARCHIVE = (Join-Path $installRoot "ylib\runtime\libyruntime.a")
    Y_RUNTIME_INCLUDE_DIR = (Join-Path $installRoot "include\y_")
    GYPP_RUNTIME_LIBRARY = (Join-Path $installRoot "ylib\runtime\libypp_runtime.a")
}
foreach ($name in $runtimeSettings.Keys) {
    $value = $runtimeSettings[$name]
    if (Test-Path -LiteralPath $value) {
        [Environment]::SetEnvironmentVariable($name, $value, "User")
    }
}

if (-not ("MY2S.NativeMethods" -as [type])) {
    Add-Type -Namespace MY2S -Name NativeMethods -MemberDefinition '[System.Runtime.InteropServices.DllImport("user32.dll", SetLastError=true, CharSet=System.Runtime.InteropServices.CharSet.Auto)] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);'
}
$result = [UIntPtr]::Zero
[MY2S.NativeMethods]::SendMessageTimeout([IntPtr]0xffff, 0x001A, [UIntPtr]::Zero, "Environment", 0x0002, 5000, [ref]$result) | Out-Null

Write-Host "MY2S installed to $installRoot"
Write-Host "The MY2S applications and bundled compiler are on your user PATH."
Write-Host "Run my2s to open MYSH, or invoke ysedit, ycomp, gy++, gyy, shlang, and ishai directly."
