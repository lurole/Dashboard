import Foundation
import SwiftData

// MARK: - Chat-Nachricht
// Jede Nachricht im Gespräch mit dem KI-Coach wird hier gespeichert.

@Model
final class ChatMessage {

    var id: UUID
    var role: MessageRole    // "user" oder "assistant"
    var content: String      // Nachrichteninhalt
    var timestamp: Date

    init(role: MessageRole, content: String) {
        self.id = UUID()
        self.role = role
        self.content = content
        self.timestamp = Date()
    }
}

// MARK: - Absender-Rolle
enum MessageRole: String, Codable {
    case user      = "user"
    case assistant = "assistant"
}

// MARK: - Format für Claude API
// Wandelt ChatMessage in das Format um, das die Claude API erwartet
extension ChatMessage {
    var apiRepresentation: [String: String] {
        ["role": role.rawValue, "content": content]
    }
}
