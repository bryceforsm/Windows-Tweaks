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
Write-Host "This script precompiles all queued .NET Framework assemblies into"
Write-Host "native images using the Native Image Generator (ngen.exe)."
Write-Host ""
Write-Host "After Windows Updates or .NET Framework updates, Windows queues"
Write-Host "assemblies for recompilation and processes them slowly in the"
Write-Host "background (the 'mscorsvw.exe' / '.NET Runtime Optimization Service'"
Write-Host "process). Running the queue now:"
Write-Host "  - Stops that background CPU/disk usage from happening later"
Write-Host "  - Makes .NET apps (PowerShell, MMC consoles, many tools) start faster"
Write-Host ""
Write-Host "NOTE: This can take several minutes and use high CPU while it runs." -ForegroundColor Yellow
Write-Host "      Re-run after major Windows or .NET Framework updates." -ForegroundColor Yellow
Write-Host ""
Write-Host "Action (for every installed 32-bit and 64-bit framework version):"
Write-Host "1. ngen.exe executeQueuedItems"
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan

# Pause for user to read
Write-Host "Press any key to apply this tweak (or Ctrl+C to cancel)..." -ForegroundColor Yellow
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

# Logic
$frameworkRoots = @(
    "$env:WINDIR\Microsoft.NET\Framework",
    "$env:WINDIR\Microsoft.NET\Framework64"
)

$ngenPaths = foreach ($root in $frameworkRoots) {
    if (Test-Path $root) {
        Get-ChildItem -Path $root -Directory -Filter "v*" -ErrorAction SilentlyContinue |
            ForEach-Object { Join-Path $_.FullName "ngen.exe" } |
            Where-Object { Test-Path $_ }
    }
}

if (-not $ngenPaths) {
    Write-Warning "No ngen.exe found. The .NET Framework does not appear to be installed."
    Write-Host "Press any key to exit..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit
}

$failures = 0
foreach ($ngen in $ngenPaths) {
    Write-Host ""
    Write-Host "Processing queued items with: $ngen" -ForegroundColor White
    & $ngen executeQueuedItems /nologo
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Successfully processed queue for: $ngen" -ForegroundColor Green
    } else {
        Write-Warning "ngen exited with code $LASTEXITCODE for: $ngen"
        $failures++
    }
}

Write-Host ""
if ($failures -eq 0) {
    Write-Host ".NET Framework optimization complete." -ForegroundColor White -BackgroundColor DarkGreen
} else {
    Write-Host ".NET Framework optimization finished with $failures warning(s)." -ForegroundColor Black -BackgroundColor Yellow
}
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
