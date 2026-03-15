$ErrorActionPreference = "SilentlyContinue"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$pidsFile = Join-Path $here ".share-logs\\lh_pids.txt"

if (-not (Test-Path $pidsFile)) {
  Write-Host "No pids file found. Nothing to stop."
  exit 0
}

$lines = Get-Content $pidsFile
foreach ($line in $lines) {
  if ($line -match "^server_pid=(\\d+)$") {
    Stop-Process -Id ([int]$Matches[1]) -Force
    Write-Host ("Stopped server PID {0}" -f $Matches[1])
  }
  if ($line -match "^ssh_pid=(\\d+)$") {
    Stop-Process -Id ([int]$Matches[1]) -Force
    Write-Host ("Stopped SSH PID {0}" -f $Matches[1])
  }
}

