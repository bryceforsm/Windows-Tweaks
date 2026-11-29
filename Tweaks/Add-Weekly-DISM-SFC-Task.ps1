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

$taskName = "WeeklyDISMAndSFC"
$legacyTaskName = "MonthlyDISMAndSFC"
$runDayOfWeek = [System.DayOfWeek]::Wednesday
$runTime = "09:00"
$taskDescription = "Runs weekly DISM and SFC integrity/repair scans as SYSTEM."
$maintenanceCommand = "dism /online /cleanup-image /restorehealth; sfc /scannow"

# Explanation
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan
Write-Host "                       EXPLANATION                              " -ForegroundColor Cyan
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan
Write-Host "This script creates a Scheduled Task that runs DISM and SFC"
Write-Host "automatically once per week to repair Windows image/system files."
Write-Host ""
Write-Host "Task Name: $taskName"
Write-Host "Description: $taskDescription"
Write-Host "Trigger:   Weekly ($runDayOfWeek at $runTime)"
Write-Host "Account:   SYSTEM (highest privileges)"
Write-Host "Actions:"
Write-Host "  1. dism /online /cleanup-image /restorehealth"
Write-Host "  2. sfc /scannow"
Write-Host ""
Write-Host "NOTE: This can take a while and may use noticeable CPU/disk resources."
Write-Host "      If the PC is off at the scheduled time, it runs when next available."
Write-Host "----------------------------------------------------------------" -ForegroundColor Cyan

# Pause for user to read
Write-Host "Press any key to apply this tweak (or Ctrl+C to cancel)..." -ForegroundColor Yellow
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

# Logic
$taskArguments = "-NoProfile -ExecutionPolicy Bypass -Command `"$maintenanceCommand`""

try {
    foreach ($name in @($taskName, $legacyTaskName)) {
        $existingTask = Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
        if ($null -ne $existingTask) {
            Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction Stop
            Write-Host "Removed existing task: $name" -ForegroundColor Yellow
        }
    }

    $runTimeDate = [DateTime]::ParseExact($runTime, 'HH:mm', [System.Globalization.CultureInfo]::InvariantCulture)
    $now = Get-Date
    $startBoundaryDate = $now.Date.AddHours($runTimeDate.Hour).AddMinutes($runTimeDate.Minute)
    $daysUntilRun = ([int]$runDayOfWeek - [int]$now.DayOfWeek + 7) % 7
    $startBoundaryDate = $startBoundaryDate.AddDays($daysUntilRun)
    if ($startBoundaryDate -le $now) {
        $startBoundaryDate = $startBoundaryDate.AddDays(7)
    }
    $startBoundary = $startBoundaryDate.ToString('s')

    $scheduleService = New-Object -ComObject "Schedule.Service"
    $scheduleService.Connect()
    $rootFolder = $scheduleService.GetFolder("\")
    $taskDefinition = $scheduleService.NewTask(0)

    $taskDefinition.RegistrationInfo.Description = $taskDescription
    $taskDefinition.Settings.Enabled = $true
    $taskDefinition.Settings.StartWhenAvailable = $true
    $taskDefinition.Principal.UserId = "SYSTEM"
    $taskDefinition.Principal.LogonType = 5
    $taskDefinition.Principal.RunLevel = 1

    # Weekly trigger (3 = TASK_TRIGGER_WEEKLY): every week on the chosen day.
    # DaysOfWeek bitmask: Sunday=1, Monday=2, Tuesday=4, Wednesday=8, ...
    $weeklyTrigger = $taskDefinition.Triggers.Create(3)
    $weeklyTrigger.StartBoundary = $startBoundary
    $weeklyTrigger.DaysOfWeek = (1 -shl [int]$runDayOfWeek)
    $weeklyTrigger.WeeksInterval = 1
    $weeklyTrigger.Enabled = $true

    $taskAction = $taskDefinition.Actions.Create(0)
    $taskAction.Path = "powershell.exe"
    $taskAction.Arguments = $taskArguments

    # 6 = TASK_CREATE_OR_UPDATE, 5 = TASK_LOGON_SERVICE_ACCOUNT
    $null = $rootFolder.RegisterTaskDefinition($taskName, $taskDefinition, 6, "SYSTEM", $null, 5, $null)

    Write-Host "Successfully created Scheduled Task: $taskName" -ForegroundColor Green
    Write-Host "The task will run every $runDayOfWeek at $runTime and execute DISM then SFC." -ForegroundColor White -BackgroundColor DarkGreen
} catch {
    Write-Error "Failed to create Scheduled Task: $_"
    Write-Host "Ensure you have permissions to create Scheduled Tasks." -ForegroundColor Yellow
}

Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
