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
Write-Host "This script disables NTFS 'Last Access' timestamp updates."
Write-Host ""
Write-Host "By default, NTFS can record the time a file or folder was last"
Write-Host "read. That turns every read into an extra metadata write, which"
Write-Host "adds disk I/O when you browse folders or read many files."
Write-Host ""
Write-Host "Disabling it can:"
Write-Host "  - Reduce disk writes and metadata I/O"
Write-Host "  - Speed up directory browsing on folders with many files"
Write-Host ""
Write-Host "NOTE: 'Last Modified' (last write) timestamps are NOT affected." -ForegroundColor Yellow
Write-Host "WARNING: Tools that rely on last-access times (some backup, archival," -ForegroundColor Yellow
Write-Host "or Storage Sense cleanup rules) will see stale values." -ForegroundColor Yellow
Write-Host ""
Write-Host "Action:"
Write-Host "1. fsutil behavior set disablelastaccess 1"
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan

# Pause for user to read
Write-Host "Press any key to apply this tweak (or Ctrl+C to cancel)..." -ForegroundColor Yellow
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

# Logic
$current = cmd /c "fsutil behavior query disablelastaccess 2>&1"
Write-Host "Current setting: $current" -ForegroundColor White

Write-Host "Disabling last access timestamp updates..." -ForegroundColor White
$output = cmd /c "fsutil behavior set disablelastaccess 1 2>&1"
if ($LASTEXITCODE -eq 0) {
    Write-Host "Successfully disabled last access timestamp updates." -ForegroundColor Green
} else {
    Write-Warning "Failed to disable last access timestamps: $output"
}

Write-Host "You may need to restart your computer for changes to take effect." -ForegroundColor White -BackgroundColor DarkGreen
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
