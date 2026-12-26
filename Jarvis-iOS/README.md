# JARVIS for iPhone 16 Pro — local AI + private remote access

Native SwiftUI voice assistant with a Windows-hosted Ollama/Qwen engine. The iPhone connects from anywhere through a private Tailscale tailnet; no paid AI API or public cloud hosting is required.

## Architecture

iPhone JARVIS → HTTPS over private Tailscale network → Tailscale Serve → loopback-only FastAPI gateway → local Ollama → Qwen 3.5 4B.

Tailscale Personal currently costs $0 for personal, non-commercial use, supports up to six users and unlimited user devices. Tailscale Serve shares a local service only with tailnet devices and can provision HTTPS. See [Personal pricing](https://tailscale.com/pricing?plan=personal) and [Serve documentation](https://tailscale.com/docs/features/tailscale-serve).

## Windows setup

1. Install [Ollama for Windows](https://ollama.com/download/windows), [Tailscale for Windows](https://tailscale.com/download/windows), and Python 3.11+.
2. Install Tailscale on your iPhone from the App Store. Sign in to the same Tailscale account on both devices and connect the VPN on each.
3. In PowerShell, run `ollama pull qwen3.5:4b` (one-time model download).
4. Open PowerShell in `Jarvis-iOS\backend`:
   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   .\setup-jarvis.ps1
   ```
   This creates a Python virtual environment, installs the gateway and generates a private random API token in the local `.env` file.
5. Start the gateway:
   ```powershell
   .\start-jarvis.ps1
   ```
   Keep this terminal open. The gateway listens only on `127.0.0.1:8000`.
6. In a second PowerShell window, run:
   ```powershell
   tailscale serve 8000
   ```
   Complete any first-time HTTPS enablement prompt. Copy the private HTTPS URL printed by Tailscale (for example, `https://your-pc.your-tailnet.ts.net`). Do not enable Funnel or router port forwarding.
7. In JARVIS on iPhone, open Connection Settings and enter the exact HTTPS URL and the value of `JARVIS_API_TOKEN` from `backend\.env`. The app stores the token in iOS Keychain.

## Security

- Ollama remains on loopback; it is never directly internet-accessible.
- FastAPI gateway also binds only to loopback.
- Tailscale Serve makes the gateway reachable only to authenticated members/devices in your private tailnet.
- Every chat request requires a random bearer token; the app stores it in Keychain, not UserDefaults.
- Never commit `.env`, share the token, expose ports 8000/11434 on your router, or enable Tailscale Funnel.
- Remove unknown devices from your tailnet and keep software updated.

## Costs and limitations

- Software can be ₹0 for personal/non-commercial use, assuming existing PC, iPhone and internet. Electricity and data usage are still yours.
- Your PC must remain powered on, awake, online, and running Ollama, the gateway and Tailscale.
- Performance depends on PC RAM/CPU/GPU. Qwen is downloaded once and uses local storage and memory.
- Remote access requires Tailscale connected on the iPhone. It is private, not a public URL.
- Free Tailscale Personal is for personal, non-commercial use; check its current terms before business use.
- Windows can edit/build the backend but cannot run Xcode. A Mac/Xcode environment is still required to compile and install the native iOS app. GitHub Actions currently builds an unsigned simulator target, not a signed device IPA.

## Backend files

- `backend/app.py` — authenticated OpenAI-compatible gateway to local Ollama.
- `backend/setup-jarvis.ps1` — installs Python dependencies and generates a token.
- `backend/start-jarvis.ps1` — checks/downloads Qwen and starts the local gateway.
- `backend/.env.example` — safe template; do not place real secrets in Git.

## App files

- `Sources/AssistantService.swift` — authenticated API client.
- `Sources/KeychainStore.swift` — secure token storage.
- `Sources/ConnectionSettingsView.swift` — endpoint configuration UI.
- `Sources/VoiceService.swift` — Apple speech recognition and text-to-speech.

This is still an implementation in progress. Build, network, permission and physical-device testing are required before relying on it.
