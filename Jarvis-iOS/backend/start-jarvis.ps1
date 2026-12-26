$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
if (-not (Test-Path .env)) { throw "Missing .env. Run .\setup-jarvis.ps1 first." }
if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) { throw "Ollama is not installed or not on PATH." }
$models = ollama list
if ($LASTEXITCODE -ne 0) { throw "Ollama is not responding." }
if (-not ($models | Select-String -SimpleMatch "qwen3.5:4b")) {
  Write-Host "Downloading qwen3.5:4b (first run only)..."
  ollama pull qwen3.5:4b
}
if (-not (Test-Path .venv\Scripts\python.exe)) { throw "Run .\setup-jarvis.ps1 first." }
Write-Host "Starting private JARVIS gateway on loopback only: http://127.0.0.1:8000"
& .\.venv\Scripts\python.exe -m uvicorn app:app --host 127.0.0.1 --port 8000
