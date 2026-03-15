$ErrorActionPreference = "Stop"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$port = 8000

$logsDir = Join-Path $here ".share-logs"
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$serverOut = Join-Path $logsDir "lh_server.out.log"
$serverErr = Join-Path $logsDir "lh_server.err.log"
$sshOut = Join-Path $logsDir "lh_ssh.out.log"
$sshErr = Join-Path $logsDir "lh_ssh.err.log"
$pidsFile = Join-Path $logsDir "lh_pids.txt"

Write-Host ("Working dir: {0}" -f $here)

if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
  throw "python not found."
}
if (-not (Get-Command ssh -ErrorAction SilentlyContinue)) {
  throw "ssh not found."
}

# Local server (bound to localhost only)
$serverProc = Start-Process `
  -FilePath "python" `
  -ArgumentList @("-m", "http.server", "$port", "--bind", "127.0.0.1") `
  -WorkingDirectory $here `
  -RedirectStandardOutput $serverOut `
  -RedirectStandardError $serverErr `
  -WindowStyle Hidden `
  -PassThru

Write-Host ("Local server PID: {0} (http://127.0.0.1:{1})" -f $serverProc.Id, $port)

# Reverse tunnel via localhost.run (no account, ugly but works)
$sshArgs = @(
  "-o", "StrictHostKeyChecking=no",
  "-o", "UserKnownHostsFile=NUL",
  "-o", "ExitOnForwardFailure=yes",
  "-R", "80:127.0.0.1:$port",
  "nokey@localhost.run"
)

$sshProc = Start-Process `
  -FilePath "ssh" `
  -ArgumentList $sshArgs `
  -WorkingDirectory $here `
  -RedirectStandardOutput $sshOut `
  -RedirectStandardError $sshErr `
  -WindowStyle Hidden `
  -PassThru

Write-Host ("SSH tunnel PID: {0}" -f $sshProc.Id)

"server_pid=$($serverProc.Id)" | Set-Content -Encoding ASCII $pidsFile
"ssh_pid=$($sshProc.Id)" | Add-Content -Encoding ASCII $pidsFile

# Wait for URL in SSH output
$publicUrl = $null
for ($i = 0; $i -lt 40; $i += 1) {
  $text = ""
  if (Test-Path $sshOut) { $text += (Get-Content -Raw -ErrorAction SilentlyContinue $sshOut) }
  if (Test-Path $sshErr) { $text += "`n" + (Get-Content -Raw -ErrorAction SilentlyContinue $sshErr) }

  $m = [regex]::Match($text, "https?://[^\\s]+")
  if ($m.Success) {
    $publicUrl = $m.Value.TrimEnd(")".ToCharArray())
    break
  }
  Start-Sleep -Seconds 1
}

if (-not $publicUrl) {
  Write-Host "Failed to detect public URL. Check logs:"
  Write-Host ("  {0}" -f $sshOut)
  Write-Host ("  {0}" -f $sshErr)
  throw "No public URL found."
}

Write-Host ""
Write-Host ("PUBLIC URL: {0}" -f $publicUrl)
Write-Host ("PIDs saved to: {0}" -f $pidsFile)
Write-Host "Keep the processes running to keep the link alive."

