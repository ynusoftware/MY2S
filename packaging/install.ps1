$ErrorActionPreference = "Stop"
$packageRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$installRoot = Join-Path $env:LOCALAPPDATA "Programs\MY2S"
$bin = Join-Path $installRoot "bin"\n$toolchainBin = Join-Path $installRoot "toolchain\\bin"

New-Item -ItemType Directory -Force -Path $installRoot | Out-Null
Get-ChildItem -LiteralPath $packageRoot -Force | Where-Object { $_.Name -notin @("install.ps1", "uninstall.ps1") } | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $installRoot -Recurse -Force
}

# Register the installed tools for direct use from PowerShell, CMD, MSYS2, etc.
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
$entries = @()
if ($userPath) { $entries = $userPath -split ";" | Where-Object { $_ } }
if (-not ($entries | Where-Object { $_.TrimEnd("\") -ieq $bin.TrimEnd("\") })) {
    $entries += $bin
    [Environment]::SetEnvironmentVariable("Path", ($entries -join ";"), "User")
}

# Runtime locations normally supplied by the my2s launcher must also be
# available when a user invokes the compiler binaries directly.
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

# Notify running Windows applications that the user environment changed.
if (-not ("MY2S.NativeMethods" -as [type])) {
    Add-Type -Namespace MY2S -Name NativeMethods -MemberDefinition '[System.Runtime.InteropServices.DllImport("user32.dll", SetLastError=true, CharSet=System.Runtime.InteropServices.CharSet.Auto)] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);'
}
$result = [UIntPtr]::Zero
[MY2S.NativeMethods]::SendMessageTimeout([IntPtr]0xffff, 0x001A, [UIntPtr]::Zero, "Environment", 0x0002, 5000, [ref]$result) | Out-Null

Write-Host "MY2S installed to $installRoot"
Write-Host "The MY2S tools are on your user PATH."
Write-Host "Open a new terminal, then run tools directly: ysedit, ycomp, gy++, gyy, shlang, or ishai."
Write-Host "Run my2s to open the integrated MYSH shell."
