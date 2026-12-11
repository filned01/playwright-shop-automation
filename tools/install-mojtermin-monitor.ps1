$ErrorActionPreference = "Stop"
$taskName = "MojTerminJanuary2027MariaDimzovaMonitor"
$sourceScript = Join-Path $PSScriptRoot "mojtermin-monitor.ps1"
$installDirectory = Join-Path $env:LOCALAPPDATA "MojTerminJanuary2027MariaDimzovaMonitor"
$installedScript = Join-Path $installDirectory "mojtermin-monitor.ps1"
$powerShell = Join-Path $env:WINDIR "System32\WindowsPowerShell\v1.0\powershell.exe"

if (-not (Test-Path $sourceScript)) {
  throw "The monitor script was not found at '$sourceScript'."
}
if (-not (Test-Path $powerShell)) {
  throw "Windows PowerShell was not found at '$powerShell'."
}

$existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if ($existingTask -and $existingTask.State -eq "Running") {
  Stop-ScheduledTask -TaskName $taskName
}

New-Item -ItemType Directory -Path $installDirectory -Force | Out-Null
Copy-Item -LiteralPath $sourceScript -Destination $installedScript -Force

$user = (whoami).Trim()
$arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$installedScript`""
$action = New-ScheduledTaskAction `
  -Execute $powerShell `
  -Argument $arguments `
  -WorkingDirectory $installDirectory
$monitorStart = [datetime]::new(2026, 12, 14)
$trigger = New-ScheduledTaskTrigger `
  -Once `
  -At $monitorStart `
  -RepetitionInterval (New-TimeSpan -Minutes 2)
$principal = New-ScheduledTaskPrincipal `
  -UserId $user `
  -LogonType Interactive `
  -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet `
  -StartWhenAvailable `
  -ExecutionTimeLimit ([TimeSpan]::Zero) `
  -RestartCount 999 `
  -RestartInterval (New-TimeSpan -Minutes 2) `
  -MultipleInstances IgnoreNew
$settings.DisallowStartIfOnBatteries = $false
$settings.StopIfGoingOnBatteries = $false

Register-ScheduledTask `
  -TaskName $taskName `
  -Action $action `
  -Trigger $trigger `
  -Principal $principal `
  -Settings $settings `
  -Description "Check Moj Termin January 2027 availability for resource 891281259 from December 14, 2026, and show a Windows alert when slots open." `
  -Force | Out-Null

Start-ScheduledTask -TaskName $taskName
Write-Output "Installed and started '$taskName' for $user."
Write-Output "It checks now, then repeats every 2 minutes from December 14, 2026."
Write-Output "Log: $(Join-Path $installDirectory 'monitor.log')"
