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
Write-Host "This script disables hibernation, which also disables Fast Startup."
Write-Host ""
Write-Host "Hibernation reserves a hidden file (C:\hiberfil.sys) that is often"
Write-Host "several GB in size. Fast Startup relies on it and makes 'Shut down'"
Write-Host "a partial hibernate, so the kernel, drivers, and uptime never fully"
Write-Host "reset unless you choose 'Restart'."
Write-Host ""
Write-Host "Disabling it can:"
Write-Host "  - Free several GB of disk space by deleting hiberfil.sys"
Write-Host "  - Make every shutdown a true cold boot (clean driver/kernel state)"
Write-Host "  - Make pending updates finish reliably after shutting down"
Write-Host ""
Write-Host "WARNING: Hibernate will no longer be available, and cold boots may" -ForegroundColor Yellow
Write-Host "take a few seconds longer. Sleep is NOT affected." -ForegroundColor Yellow
Write-Host ""
Write-Host "Action:"
Write-Host "1. powercfg /hibernate off"
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan

# Pause for user to read
Write-Host "Press any key to apply this tweak (or Ctrl+C to cancel)..." -ForegroundColor Yellow
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

# Logic
$hiberFile = "$env:SystemDrive\hiberfil.sys"
$hiberSizeGB = $null
$hiberItem = Get-Item -Path $hiberFile -Force -ErrorAction SilentlyContinue
if ($null -ne $hiberItem) {
    $hiberSizeGB = [math]::Round($hiberItem.Length / 1GB, 2)
    Write-Host "Current hiberfil.sys size: $hiberSizeGB GB" -ForegroundColor White
} else {
    Write-Host "hiberfil.sys not found (hibernation may already be off)." -ForegroundColor White
}

Write-Host "Disabling hibernation..." -ForegroundColor White
$output = cmd /c "powercfg /hibernate off 2>&1"
if ($LASTEXITCODE -eq 0) {
    Write-Host "Successfully disabled hibernation and Fast Startup." -ForegroundColor Green
    if ($null -ne $hiberSizeGB) {
        Write-Host "Freed approximately $hiberSizeGB GB of disk space." -ForegroundColor Green
    }
} else {
    Write-Warning "Failed to disable hibernation: $output"
}

Write-Host "Hibernation tweak complete." -ForegroundColor White -BackgroundColor DarkGreen
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
