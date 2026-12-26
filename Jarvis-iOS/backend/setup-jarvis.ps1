$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
if (-not (Get-Command py -ErrorAction SilentlyContinue)) {
  throw "Python 3.11+ is required. Install it from https://www.python.org/downloads/windows/"
}
py -3 -m venv .venv
& .\.venv\Scripts\python.exe -m pip install --upgrade pip
& .\.venv\Scripts\python.exe -m pip install -r requirements.txt
if (-not (Test-Path .env)) {
  # Compatible with Windows PowerShell 5.1 and PowerShell 7.
  $bytes = New-Object byte[] 32
  $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
  $rng.GetBytes($bytes)
  $token = [BitConverter]::ToString($bytes).Replace("-", "").ToLowerInvariant()
  $rng.Dispose()
  @"
OLLAMA_URL=http://127.0.0.1:11434
OLLAMA_MODEL=qwen3.5:4b
JARVIS_API_TOKEN=$token
"@ | Set-Content -Encoding ascii .env
  Write-Host "Created .env with a random API token. Keep it private."
}
Write-Host "Gateway setup complete. Next run .\start-jarvis.ps1"
