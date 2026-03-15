$ErrorActionPreference = "Stop"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$port = 8000

$logsDir = Join-Path $here ".share-logs"
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$serverOut = Join-Path $logsDir "server.out.log"
$serverErr = Join-Path $logsDir "server.err.log"
$tunnelOut = Join-Path $logsDir "tunnel.out.log"
$tunnelErr = Join-Path $logsDir "tunnel.err.log"

Write-Host ("Working dir: {0}" -f $here)

if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
  throw "python not found. Install Python or run a different local server."
}

# 1) Local static server
$serverProc = Start-Process `
  -FilePath "python" `
  -ArgumentList @("-m", "http.server", "$port") `
  -WorkingDirectory $here `
  -RedirectStandardOutput $serverOut `
  -RedirectStandardError $serverErr `
  -WindowStyle Hidden `
  -PassThru

Write-Host ("Local server PID: {0} (http://localhost:{1})" -f $serverProc.Id, $port)

# 2) Cloudflare Quick Tunnel (no account)
$cloudflared = Join-Path $here "cloudflared.exe"
if (-not (Test-Path $cloudflared)) {
  $url = "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe"
  Write-Host ("Downloading cloudflared from {0}" -f $url)
  Invoke-WebRequest -Uri $url -OutFile $cloudflared
}

$tunnelProc = Start-Process `
  -FilePath $cloudflared `
  -ArgumentList @("tunnel", "--url", "http://localhost:$port", "--no-autoupdate") `
  -WorkingDirectory $here `
  -RedirectStandardOutput $tunnelOut `
  -RedirectStandardError $tunnelErr `
  -WindowStyle Hidden `
  -PassThru

Write-Host ("Tunnel PID: {0}" -f $tunnelProc.Id)

Start-Sleep -Seconds 2

# 3) Wait until URL appears in logs
$publicUrl = $null
for ($i = 0; $i -lt 40; $i += 1) {
  $text = ""
  if (Test-Path $tunnelOut) { $text += (Get-Content -Raw -ErrorAction SilentlyContinue $tunnelOut) }
  if (Test-Path $tunnelErr) { $text += "`n" + (Get-Content -Raw -ErrorAction SilentlyContinue $tunnelErr) }

  $m = [regex]::Match($text, "https://[a-zA-Z0-9-]+\\.trycloudflare\\.com")
  if ($m.Success) {
    $publicUrl = $m.Value
    break
  }
  Start-Sleep -Seconds 1
}

if (-not $publicUrl) {
  Write-Host "Failed to detect public URL in time. Check logs:"
  Write-Host ("  {0}" -f $tunnelOut)
  Write-Host ("  {0}" -f $tunnelErr)
  throw "No public URL found."
}

$pidsFile = Join-Path $logsDir "pids.txt"
"server_pid=$($serverProc.Id)" | Set-Content -Encoding ASCII $pidsFile
"tunnel_pid=$($tunnelProc.Id)" | Add-Content -Encoding ASCII $pidsFile

Write-Host ""
Write-Host ("PUBLIC URL: {0}" -f $publicUrl)
Write-Host ("PIDs saved to: {0}" -f $pidsFile)
Write-Host "Keep this terminal/session open or leave the processes running to keep the link alive."

