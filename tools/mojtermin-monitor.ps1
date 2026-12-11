param(
  [switch]$Once
)

$ErrorActionPreference = "Stop"
$resourceId = 891281259
$taskName = "MojTerminJanuary2027MariaDimzovaMonitor"
$endpoint = "https://mojtermin.mk/api/pp/resources/$resourceId/slots_availability"
$logDirectory = Join-Path $env:LOCALAPPDATA "MojTerminJanuary2027MariaDimzovaMonitor"
$logPath = Join-Path $logDirectory "monitor.log"

New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null

function Write-MonitorLog {
  param([string]$Message)

  $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
  Add-Content -LiteralPath $logPath -Value "$timestamp $Message" -Encoding UTF8
}

Write-MonitorLog "Checking January 2027 availability for resource $resourceId."

try {
  $availability = Invoke-RestMethod `
    -Uri $endpoint `
    -Headers @{
      Accept = "application/json"
      "User-Agent" = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)"
    } `
    -TimeoutSec 30

  if ($availability.id -ne $resourceId -or -not $availability.timeslots) {
    throw "The availability response did not contain the expected resource data."
  }

  $januaryData = @(
    $availability.timeslots.PSObject.Properties |
      Where-Object { $_.Name -like "2027-01-*" }
  )

  if ($januaryData.Count -eq 0) {
    Write-MonitorLog "January 2027 availability is not present in the response yet."
  } else {
    $openSlots = @(
      $januaryData |
        ForEach-Object { $_.Value } |
        Where-Object {
          $_.isAvailable -eq $true -and $_.term -like "2027-01-*"
        }
    )

    if ($openSlots.Count -gt 0) {
      $slotList = $openSlots |
        Select-Object -First 10 |
        ForEach-Object { $_.term -replace "T", " " }
      $message = "January 2027 appointments are available for $($availability.name).`n`n"
      $message += $slotList -join "`n"
      if ($openSlots.Count -gt 10) {
        $message += "`n...and $($openSlots.Count - 10) more."
      }

      Write-MonitorLog "Availability found: $($openSlots.Count) January slot(s)."
      if (-not $Once) {
        try {
          Disable-ScheduledTask -TaskName $taskName | Out-Null
          Write-MonitorLog "Scheduled monitor disabled after finding availability."
        } catch {
          Write-MonitorLog "ERROR disabling scheduled monitor: $($_.Exception.Message)"
        }
      }

      $shell = New-Object -ComObject WScript.Shell
      try {
        [void]$shell.Popup(
          $message,
          0,
          "Moj Termin - appointments available",
          64
        )
      } finally {
        [void][Runtime.InteropServices.Marshal]::FinalReleaseComObject($shell)
      }
    } else {
      Write-MonitorLog "No January 2027 appointments are available."
    }
  }
} catch {
  Write-MonitorLog "ERROR checking availability: $($_.Exception.Message)"
}
