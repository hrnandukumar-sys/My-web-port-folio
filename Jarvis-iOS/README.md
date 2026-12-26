# JARVIS for iPhone 16 Pro

A native SwiftUI starter for a personal, voice-first AI assistant.

## Current starter scope
- Native iPhone interface designed for modern iPhone displays.
- Speech-to-text using Apple's Speech framework (permission required).
- Spoken responses using AVSpeechSynthesizer.
- Text chat interface and quick prompt chips.
- Pluggable assistant API client. The default endpoint is intentionally unconfigured.
- Local conversation persistence on-device.

## Requirements
- iOS 18+ deployment target
- For local iOS builds: macOS with Xcode 16 or later and XcodeGen (`brew install xcodegen`)
- Windows is supported for editing source, Git operations, backend development, and triggering GitHub Actions. It cannot run Apple's Xcode build tools locally.

## Windows development workflow
1. Install Git for Windows and Visual Studio Code.
2. Clone the repository and switch to the `jarvis-ios` branch:
   `git clone https://github.com/hrnandukumar-sys/My-web-port-folio.git`
   `cd My-web-port-folio`
   `git switch jarvis-ios`
3. Open `Jarvis-iOS` in VS Code and edit the Swift files. Swift syntax highlighting is available, but a Windows editor cannot compile the iOS app.
4. Push changes to `jarvis-ios`. The GitHub Actions workflow at `.github/workflows/jarvis-ios.yml` uses a hosted macOS runner to generate the Xcode project and build for the iPhone 16 Pro simulator.
5. Check the repository Actions tab for the build result. A successful simulator build is not the same as a signed installable IPA.

## Generate and run
From this directory:

```bash
xcodegen generate
open Jarvis.xcodeproj
```

Select an iPhone 16 Pro simulator or a connected device, set your signing team, then Build & Run.

## Connect your AI engine
Set `JARVIS_API_BASE_URL` in the Xcode scheme's Run > Arguments > Environment Variables. The starter expects an OpenAI-compatible chat-completions endpoint at `/v1/chat/completions`.

For local Qwen/Ollama:
1. Run Ollama on a computer reachable from the iPhone on the same trusted network.
2. Configure a secure HTTPS reverse proxy or trusted development tunnel. Do not expose Ollama directly to the public internet.
3. Set the base URL to that HTTPS origin and configure the model name in `AssistantService.swift`.
4. Add authentication on the server. Never embed a long-lived API key in the iOS app.

The app currently uses a placeholder model name and will respond locally with a setup message until an endpoint is configured.

## iOS capability boundaries
- iOS does not allow an ordinary app to continuously listen for a custom wake word in the background. Use the in-app microphone button, Shortcuts, widgets, or supported system entry points.
- Calls, messages, settings, and other sensitive actions must use approved APIs, user consent, and system permission prompts.
- Speech recognition and microphone access require explicit permission.
- Background execution is limited by iOS. This app does not claim always-on operation.

## Security
- No credentials are committed.
- Do not store provider secrets in source code or UserDefaults.
- Use HTTPS and server-side secret storage for production.
- Review privacy disclosures before App Store distribution.

## Project structure
- `JarvisApp.swift` — app entry
- `ContentView.swift` — assistant interface
- `VoiceService.swift` — speech recognition and text-to-speech
- `AssistantService.swift` — backend integration point
- `Info.plist` — required privacy usage descriptions
- `project.yml` — XcodeGen project definition

This is the initial implementation scaffold; build and device testing in Xcode are still required.
