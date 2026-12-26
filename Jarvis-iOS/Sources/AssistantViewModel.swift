import Foundation
import SwiftUI

@MainActor
final class AssistantViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var input = ""
    @Published var isThinking = false
    @Published var status = "SYSTEM ONLINE"

    let voice = VoiceService()
    private let service = AssistantService()
    private let storageKey = "jarvis.conversation.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode([ChatMessage].self, from: data) {
            messages = saved
        } else {
            messages = [ChatMessage(role: .assistant, text: "Good evening. JARVIS is online. How can I help you?")]
        }
    }

    func send(_ text: String? = nil) async {
        let prompt = (text ?? input).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isThinking else { return }
        input = ""
        messages.append(ChatMessage(role: .user, text: prompt))
        isThinking = true
        status = "PROCESSING REQUEST"
        defer { isThinking = false; status = "SYSTEM ONLINE"; persist() }

        do {
            let response = try await service.reply(to: messages)
            messages.append(ChatMessage(role: .assistant, text: response))
            voice.speak(response)
        } catch {
            let detail = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            messages.append(ChatMessage(role: .assistant, text: "JARVIS connection issue: \\(detail)"))
        }
    }

    func persist() {
        if let data = try? JSONEncoder().encode(messages) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    func clearConversation() {
        messages.removeAll()
        persist()
    }
}
