$ErrorActionPreference = "Stop"
$installRoot = Join-Path $env:LOCALAPPDATA "Programs\MY2S"
$bin = Join-Path $installRoot "bin"\n$toolchainBin = Join-Path $installRoot "toolchain\\bin"

$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($userPath) {
    $entries = $userPath -split ";" | Where-Object {
        $_ -and ($_.TrimEnd("\") -ine $bin.TrimEnd("\"))
    }
    [Environment]::SetEnvironmentVariable("Path", ($entries -join ";"), "User")
}

# Remove only MY2S runtime values that point into this installation.
foreach ($name in @("SHAY_STDLIB", "Y_RUNTIME_ARCHIVE", "Y_RUNTIME_INCLUDE_DIR", "GYPP_RUNTIME_LIBRARY")) {
    $value = [Environment]::GetEnvironmentVariable($name, "User")
    if ($value -and $value.StartsWith($installRoot, [StringComparison]::OrdinalIgnoreCase)) {
        [Environment]::SetEnvironmentVariable($name, $null, "User")
    }
}

if (Test-Path -LiteralPath $installRoot) {
    Remove-Item -LiteralPath $installRoot -Recurse -Force
}

if (-not ("MY2S.NativeMethods" -as [type])) {
    Add-Type -Namespace MY2S -Name NativeMethods -MemberDefinition '[System.Runtime.InteropServices.DllImport("user32.dll", SetLastError=true, CharSet=System.Runtime.InteropServices.CharSet.Auto)] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);'
}
$result = [UIntPtr]::Zero
[MY2S.NativeMethods]::SendMessageTimeout([IntPtr]0xffff, 0x001A, [UIntPtr]::Zero, "Environment", 0x0002, 5000, [ref]$result) | Out-Null

Write-Host "MY2S has been removed."
