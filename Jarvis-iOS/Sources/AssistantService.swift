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
        guard let base = UserDefaults.standard.string(forKey: "jarvis.gateway.baseURL"),
              let baseURL = URL(string: base),
              baseURL.scheme == "https" else {
            throw AssistantError.notConfigured
        }
        let token = KeychainStore.loadToken()
        guard !token.isEmpty else { throw AssistantError.missingToken }
        guard let endpoint = URL(string: "/v1/chat/completions", relativeTo: baseURL)?.absoluteURL else {
            throw AssistantError.invalidURL
        }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 180

        let payload = ChatCompletionRequest(
            model: model,
            messages: messages.map { .init(role: $0.role.rawValue, content: $0.text) }
        )
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AssistantError.badResponse }
        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 401 { throw AssistantError.unauthorized }
            if http.statusCode == 503 { throw AssistantError.engineUnavailable }
            throw AssistantError.server(status: http.statusCode)
        }
        let decoded = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        return decoded.choices.first?.message.content ?? "I couldn't produce a response."
    }
}

enum AssistantError: LocalizedError {
    case notConfigured, missingToken, invalidURL, badResponse, unauthorized, engineUnavailable
    case server(status: Int)

    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Open Connection Settings and enter your private Tailscale HTTPS address."
        case .missingToken: return "The gateway token is missing. Add it in Connection Settings."
        case .invalidURL: return "The gateway address is invalid."
        case .badResponse: return "The gateway returned an invalid response."
        case .unauthorized: return "Gateway authentication failed. Check the API token in Connection Settings."
        case .engineUnavailable: return "The local AI gateway or Ollama is unavailable. Check your Windows PC."
        case .server(let status): return "The JARVIS gateway returned HTTP \(status)."
        }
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
