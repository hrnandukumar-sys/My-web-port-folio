# JARVIS for iPhone 16 Pro — fully on-device

Native SwiftUI assistant designed to run its AI model directly on the iPhone 16 Pro using Apple's Foundation Models framework. No Windows Ollama service, external AI API, hosted backend, API key, subscription, or laptop connection is used by the app.

## Architecture

iPhone 16 Pro → Apple Foundation Models (SystemLanguageModel) → local conversation history (UserDefaults) → Apple speech synthesis.

Speech input uses Apple's Speech framework with requiresOnDeviceRecognition = true. The app refuses network speech recognition rather than silently sending audio to a server.

## Requirements

- iPhone 16 Pro running iOS 26 or later.
- Apple Intelligence enabled and its on-device model downloaded and ready.
- Sufficient free storage and battery for Apple Intelligence.
- Microphone and Speech Recognition permissions for voice input.
- Xcode 26 or later to build the app.

The app checks model availability at runtime. If the Apple model is unavailable or still downloading, it displays that state and does not fall back to a cloud service.

## Zero recurring cost design

- No paid AI API or token billing.
- No backend or cloud hosting.
- No subscription or analytics SDK.
- AI inference runs on-device.
- Conversation history is stored locally in the app container.

The app itself can be used without an internet connection after Apple Intelligence has been enabled and its model is ready. Initial iOS/Apple Intelligence setup and model downloads may require Wi-Fi and consume data. Normal carrier data, electricity, and device costs are not included.

## Current capabilities

- Text chat using the on-device Apple Foundation Model.
- Bounded recent conversation context, reconstructed from local chat history.
- Local conversation persistence and clear-history control.
- Voice input with on-device speech recognition only (availability depends on language/device configuration).
- Spoken responses using iOS text-to-speech.
- Futuristic SwiftUI interface and quick prompts.

## Important limitations

- This is not a replacement for a large cloud assistant. The on-device model has a smaller context window and may be less capable at complex reasoning, coding, live research, and current information.
- No live web search, remote data, or cloud fallback is included.
- The model is supplied and managed by iOS; JARVIS does not download its own Qwen model.
- Speech recognition is explicitly constrained to on-device mode. If the selected language recognizer does not support on-device recognition, use text input or change to a supported on-device language.
- iOS does not allow an ordinary third-party app to continuously listen for a custom wake word in the background. Voice interaction starts when the user opens JARVIS and taps the microphone.
- Local chat history is app-private, but this initial implementation does not yet encrypt the conversation database separately.

## Build and install

This repository includes an XcodeGen project definition and GitHub Actions simulator-build workflow. GitHub Actions can compile an unsigned simulator build on a hosted macOS runner. Installing a native app on a physical iPhone still requires a signed build and a supported Apple development signing workflow. A free Apple developer account can be used for personal testing, but free provisioning has time limits and requires periodic reinstallation/re-signing. Paid Apple Developer Program membership is not required for the source code or on-device AI runtime.

## Source

- Sources/AssistantService.swift — Apple Foundation Models integration; no network client.
- Sources/AssistantViewModel.swift — chat state and local persistence.
- Sources/VoiceService.swift — on-device speech recognition and local text-to-speech.
- Sources/ContentView.swift — native SwiftUI interface.

This is an implementation update, not a claim of a successful build or physical-device test. The GitHub Actions build and on-device runtime still need verification.
