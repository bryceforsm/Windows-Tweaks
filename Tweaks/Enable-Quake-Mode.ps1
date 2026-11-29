# Run this script in PowerShell as the user you want Quake Mode for.
# No elevation needed: everything here is per-user (HKCU + per-user winget installs).
# Do NOT run elevated under a different admin account, or the startup entry
# will be written to that account's profile instead of yours.

$registryPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$name = "WindowsTerminalQuake"
# '-windowstyle hidden' is intentional: newer Windows Terminal builds forward the
# console's hide request to the WT window, so the Quake window starts hidden at
# login and only appears when you press Win+`. This is undocumented behavior.
$value = "wt.exe -w _quake pwsh -nologo -windowstyle hidden"

function Install-WingetPackage {
    param([string]$Id, [string]$DisplayName)
    Write-Host "$DisplayName not found. Installing via Winget..." -ForegroundColor Yellow
    try {
        $process = Start-Process -FilePath "winget" -ArgumentList "install --id $Id --source winget --accept-package-agreements --accept-source-agreements" -Wait -PassThru -NoNewWindow
        if ($process.ExitCode -eq 0) {
            Write-Host "Successfully installed $DisplayName." -ForegroundColor Green
        } else {
            Write-Error "Winget installation of $DisplayName failed with exit code: $($process.ExitCode)"
        }
    } catch {
        Write-Error "Failed to execute Winget: $_"
    }
}

# Explanation
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan
Write-Host "                       EXPLANATION                              " -ForegroundColor Cyan
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan
Write-Host "This script performs the following:"
Write-Host "1. Checks if PowerShell 7 is installed. If not, installs it via Winget."
Write-Host "2. Checks if Windows Terminal is installed. If not, installs it"
Write-Host "   (it ships with Windows 11, so this is usually skipped)."
Write-Host "3. Configures Windows Terminal to start in 'Quake Mode' (hidden)"
Write-Host "   automatically at user login."
Write-Host ""
Write-Host "NOTE: This setting is applied ONLY to the current user profile."
Write-Host ""
Write-Host "Quake Mode allows you to toggle a terminal window from the top of"
Write-Host "the screen using a global hotkey (default: Win + ``)."
Write-Host ""
Write-Host "Registry Key: $registryPath"
Write-Host "Value:        $name = $value"
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan

# Pause for user to read
Write-Host "Press any key to apply this tweak (or Ctrl+C to cancel)..." -ForegroundColor Yellow
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

# Logic

# 1. Install PowerShell 7
Write-Host "Checking for PowerShell 7..." -ForegroundColor White
if (Get-Command "pwsh" -ErrorAction SilentlyContinue) {
    Write-Host "PowerShell 7 is already installed." -ForegroundColor Green
} else {
    Install-WingetPackage -Id "Microsoft.PowerShell" -DisplayName "PowerShell 7"
}

# 2. Install Windows Terminal (Required for Quake Mode; inbox on Windows 11)
Write-Host "Checking for Windows Terminal..." -ForegroundColor White
if (Get-Command "wt" -ErrorAction SilentlyContinue) {
    Write-Host "Windows Terminal is already installed." -ForegroundColor Green
} else {
    Install-WingetPackage -Id "Microsoft.WindowsTerminal" -DisplayName "Windows Terminal"
}

# 3. Configure Startup (the Run key always exists for a user profile)
try {
    Set-ItemProperty -Path $registryPath -Name $name -Value $value -Type String -ErrorAction Stop
    Write-Host "Successfully added startup entry for Windows Terminal Quake Mode." -ForegroundColor Green
    Write-Host "The terminal will start hidden in Quake Mode next time you log in." -ForegroundColor White -BackgroundColor DarkGreen
    Write-Host "Note: Press Win+`` to toggle the window at the top of the screen." -ForegroundColor Gray
} catch {
    Write-Error "Failed to set registry value: $_"
}

Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
