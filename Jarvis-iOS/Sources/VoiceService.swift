import AVFoundation
import Combine
import Speech

@MainActor
final class VoiceService: NSObject, ObservableObject {
    @Published private(set) var isRecording = false
    @Published var authorizationMessage: String?

    private let synthesizer = AVSpeechSynthesizer()
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))

    func requestPermissions() async -> Bool {
        let speech = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        let microphone = await AVAudioApplication.requestRecordPermission()
        let allowed = speech == .authorized && microphone
        if !allowed {
            authorizationMessage = "Enable Microphone and Speech Recognition access in Settings to use voice input."
        }
        return allowed
    }

    func startRecording(onText: @escaping (String) -> Void) async {
        guard await requestPermissions() else { return }
        guard let recognizer, recognizer.isAvailable, recognizer.supportsOnDeviceRecognition else {
            authorizationMessage = "On-device speech recognition is not available for this language on your current iOS setup. You can still type to JARVIS."
            return
        }

        stopRecording()
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetooth])
            try audioSession.setActive(true)

            let recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
            recognitionRequest.shouldReportPartialResults = true
            recognitionRequest.requiresOnDeviceRecognition = true
            request = recognitionRequest

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                recognitionRequest.append(buffer)
            }
            engine.prepare()
            try engine.start()
            isRecording = true

            task = recognizer.recognitionTask(with: recognitionRequest) { result, error in
                if let result {
                    let transcript = result.bestTranscription.formattedString
                    Task { @MainActor in onText(transcript) }
                    if result.isFinal { Task { @MainActor in self.stopRecording() } }
                }
                if error != nil {
                    Task { @MainActor in self.stopRecording() }
                }
            }
        } catch {
            authorizationMessage = "Couldn't start voice input: \(error.localizedDescription)"
            stopRecording()
        }
    }

    func stopRecording() {
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func speak(_ text: String) {
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        synthesizer.speak(utterance)
    }
}
