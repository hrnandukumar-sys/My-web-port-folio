import Foundation

struct ChatMessage: Codable, Identifiable {
    enum Role: String, Codable { case user, assistant }
    let id: UUID
    let role: Role
    let text: String
    let createdAt: Date

    init(role: Role, text: String, createdAt: Date = .now) {
        self.id = UUID()
        self.role = role
        self.text = text
        self.createdAt = createdAt
    }
}

@MainActor
final class AssistantService {
    private let session: URLSession
    private let model = "qwen3.5:4b"

    init(session: URLSession = .shared) {
        self.session = session
    }

    func reply(to messages: [ChatMessage]) async throws -> String {
        guard let rawURL = ProcessInfo.processInfo.environment["JARVIS_API_BASE_URL"],
              let baseURL = URL(string: rawURL),
              baseURL.scheme == "https" else {
            return "Your JARVIS interface is ready. Connect your private AI endpoint by setting JARVIS_API_BASE_URL to an HTTPS server in the Xcode Run scheme."
        }

        let endpoint = baseURL.appending(path: "v1/chat/completions")
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60

        let payload = ChatCompletionRequest(
            model: model,
            messages: messages.map {
                .init(role: $0.role.rawValue, content: $0.text)
            }
        )
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let decoded = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        return decoded.choices.first?.message.content ?? "I couldn't produce a response."
    }
}

private struct ChatCompletionRequest: Encodable {
    struct Message: Encodable { let role: String; let content: String }
    let model: String
    let messages: [Message]
}

private struct ChatCompletionResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable { let content: String }
        let message: Message
    }
    let choices: [Choice]
}
