$ErrorActionPreference = "Stop"
$packageRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$installRoot = Join-Path $env:LOCALAPPDATA "Programs\\MY2S"
$bin = Join-Path $installRoot "bin"

New-Item -ItemType Directory -Force -Path $installRoot | Out-Null
Get-ChildItem -LiteralPath $packageRoot -Force | Where-Object { $_.Name -notin @("install.ps1", "uninstall.ps1") } | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $installRoot -Recurse -Force
}

$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
$entries = @()
if ($userPath) { $entries = $userPath -split ";" | Where-Object { $_ } }
if (-not ($entries | Where-Object { $_.TrimEnd("\\") -ieq $bin.TrimEnd("\\") })) {
    [Environment]::SetEnvironmentVariable("Path", (($entries + $bin) -join ";"), "User")
    # Notify running Windows applications that the user environment changed.
    Add-Type -Namespace MY2S -Name NativeMethods -MemberDefinition '[System.Runtime.InteropServices.DllImport("user32.dll", SetLastError=true, CharSet=System.Runtime.InteropServices.CharSet.Auto)] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);'
    $result = [UIntPtr]::Zero
    [MY2S.NativeMethods]::SendMessageTimeout([IntPtr]0xffff, 0x001A, [UIntPtr]::Zero, "Environment", 0x0002, 5000, [ref]$result) | Out-Null
}
Write-Host "MY2S installed to $installRoot"
Write-Host "The MY2S bin directory is now on your user PATH."
Write-Host "Open a new terminal, then run tools directly: ysedit, ycomp, gy++, gyy, shlang, or ishai."
Write-Host "Run my2s to open the integrated MYSH shell."
