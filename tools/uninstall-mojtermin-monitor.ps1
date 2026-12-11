$ErrorActionPreference = "Stop"
$taskName = "MojTerminJanuary2027MariaDimzovaMonitor"
$installDirectory = Join-Path $env:LOCALAPPDATA "MojTerminJanuary2027MariaDimzovaMonitor"
$installedScript = Join-Path $installDirectory "mojtermin-monitor.ps1"

$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if ($task) {
  if ($task.State -eq "Running") {
    Stop-ScheduledTask -TaskName $taskName
  }
  Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
  Write-Output "Removed scheduled task '$taskName'."
} else {
  Write-Output "Scheduled task '$taskName' was not registered."
}

if (Test-Path -LiteralPath $installedScript) {
  Remove-Item -LiteralPath $installedScript -Force
  Write-Output "Removed installed monitor script. The log was kept at $(Join-Path $installDirectory 'monitor.log')."
}
