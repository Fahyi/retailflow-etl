import Foundation

/// A single message in the RetailFlow Assistant chat.
struct ChatMessage: Identifiable, Equatable {
    let id: UUID
    let role: Role
    let text: String
    let timestamp: Date
    let source: Source?

    enum Role: String {
        case user
        case assistant
    }

    /// How the assistant response was generated.
    enum Source: String {
        /// Response came from the backend AI provider (Ollama or OpenRouter).
        case backend = "AI"
        /// Response was blocked by the backend guardrail.
        case guardrail = "Guardrail"
    }

    init(
        id: UUID = UUID(),
        role: Role,
        text: String,
        timestamp: Date = Date(),
        source: Source? = nil
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.timestamp = timestamp
        self.source = source
    }
}
