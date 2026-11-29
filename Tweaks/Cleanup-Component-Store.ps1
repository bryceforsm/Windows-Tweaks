# Run this script in PowerShell
# Auto-elevates to Administrator if run as a standard user.

# --- AUTO-ELEVATION BLOCK ---
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Not running as Administrator. Elevating..." -ForegroundColor Yellow
    $processInfo = New-Object System.Diagnostics.ProcessStartInfo
    $processInfo.FileName = "powershell.exe"
    $processInfo.Arguments = "-File `"$($MyInvocation.MyCommand.Path)`""
    $processInfo.Verb = "RunAs"
    [void][System.Diagnostics.Process]::Start($processInfo)
    exit
}

# Explanation
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan
Write-Host "                       EXPLANATION                              " -ForegroundColor Cyan
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan
Write-Host "This script cleans up the Windows Component Store (C:\Windows\WinSxS)."
Write-Host ""
Write-Host "Every Windows Update keeps the older versions of the components it"
Write-Host "replaces. Windows removes them slowly on its own schedule, so the"
Write-Host "WinSxS folder can grow by several GB over time."
Write-Host ""
Write-Host "Cleaning it up now:"
Write-Host "  - Removes superseded component versions"
Write-Host "  - Frees disk space on the system drive"
Write-Host ""
Write-Host "NOTE: This can take 5-20 minutes and use noticeable CPU/disk." -ForegroundColor Yellow
Write-Host "      It does NOT use /ResetBase, so installed updates can still" -ForegroundColor Yellow
Write-Host "      be uninstalled afterward." -ForegroundColor Yellow
Write-Host ""
Write-Host "Action:"
Write-Host "1. dism /online /cleanup-image /startcomponentcleanup"
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan

# Pause for user to read
Write-Host "Press any key to apply this tweak (or Ctrl+C to cancel)..." -ForegroundColor Yellow
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

# Logic
$systemDrive = $env:SystemDrive.TrimEnd(':')
$freeBefore = (Get-PSDrive -Name $systemDrive).Free

Write-Host "Cleaning up the Component Store (this may take a while)..." -ForegroundColor White
& dism.exe /online /cleanup-image /startcomponentcleanup
$exitCode = $LASTEXITCODE

$freeAfter = (Get-PSDrive -Name $systemDrive).Free
$freedGB = [math]::Round(($freeAfter - $freeBefore) / 1GB, 2)

if ($exitCode -eq 0) {
    Write-Host "Successfully cleaned up the Component Store." -ForegroundColor Green
    if ($freedGB -gt 0) {
        Write-Host "Freed approximately $freedGB GB on $($env:SystemDrive)." -ForegroundColor Green
    }
} else {
    Write-Warning "DISM exited with code $exitCode. Try again after a restart, or run the DISM/SFC repair script."
}

Write-Host "Component Store cleanup complete." -ForegroundColor White -BackgroundColor DarkGreen
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
