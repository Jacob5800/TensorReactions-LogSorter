# Installs the auto-updating log sorter and registers a scheduled task that runs it at sign-in.
param(
    [string]$LogsRoot = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Bots\FFXIVMinion64\LuaMods\TensorReactions\Logs'),
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'TensorCore\ReplayOrganizer'),
    [string]$TaskName = 'TensorReactions Debug Log Organizer'
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $LogsRoot -PathType Container)) {
    throw "Logs folder not found: $LogsRoot. Run again with -LogsRoot pointing at your TensorReactions\Logs folder."
}

New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
foreach ($name in 'Sort-TensorReactionLogs.ps1', 'map-names.tsv', 'Update-And-Run.ps1') {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $InstallDir -Force
}

$runner = Join-Path $InstallDir 'Update-And-Run.ps1'
$action = New-ScheduledTaskAction -Execute 'powershell.exe' -WorkingDirectory $InstallDir `
    -Argument ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "{0}" -LogsRoot "{1}"' -f $runner, $LogsRoot)
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$trigger.Delay = 'PT1M'
$settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Hours 1) -MultipleInstances IgnoreNew -StartWhenAvailable
Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null

Write-Host "Installed to $InstallDir. '$TaskName' runs one minute after you sign in."
Write-Host "Run it now with: Start-ScheduledTask -TaskName '$TaskName'"
