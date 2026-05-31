import Foundation

struct OpenAIService {
    /// Resolves the API key: prefer Keychain, fall back to Secrets.openAIKey.
    private static var apiKey: String {
        if let stored = KeychainHelper.load(key: "openai_api_key"),
           !stored.trimmingCharacters(in: .whitespaces).isEmpty {
            return stored
        }
        return Secrets.openAIKey
    }

    static func sendMessage(messages: [[String: String]], systemPrompt: String) async throws -> String {
        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var allMessages: [[String: Any]] = [
            ["role": "system", "content": systemPrompt]
        ]
        for msg in messages {
            allMessages.append(msg as [String: Any])
        }

        let body: [String: Any] = [
            "model": "gpt-4o",
            "messages": allMessages,
            "max_tokens": 300
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(OpenAIResponse.self, from: data)
        return response.choices.first?.message.content ?? "I couldn't think of a response."
    }
}

// MARK: - Decodable Models
struct OpenAIResponse: Decodable {
    let choices: [Choice]
    
    struct Choice: Decodable {
        let message: Message
    }
    
    struct Message: Decodable {
        let content: String
    }
}
