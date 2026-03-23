import Foundation
import SwiftData

// MARK: - Chat ViewModel
// Verwaltet das Gespräch mit dem KI-Coach.

@Observable
final class ChatViewModel {

    var messages: [ChatMessage] = []
    var inputText: String = ""
    var isLoading: Bool = false
    var errorMessage: String?

    private let claudeService = ClaudeService.shared

    // MARK: - Nachrichten laden (aus Datenbank)
    func loadMessages(context: ModelContext) {
        let descriptor = FetchDescriptor<ChatMessage>(
            sortBy: [SortDescriptor(\.timestamp, order: .forward)]
        )
        messages = (try? context.fetch(descriptor)) ?? []

        // Willkommensnachricht wenn noch keine Chat-Historie
        if messages.isEmpty {
            let welcome = ChatMessage(
                role: .assistant,
                content: "Hallo! Ich bin dein persönlicher Laufcoach. 👋\n\nIch kann dir helfen mit:\n• Analyse deiner Läufe\n• Trainingstipps & Technik\n• Ernährung & Regeneration\n• Motivation & Zielsetzung\n\nWas beschäftigt dich gerade?"
            )
            context.insert(welcome)
            try? context.save()
            messages = [welcome]
        }
    }

    // MARK: - Nachricht senden
    func sendMessage(context: ModelContext, profile: UserProfile?) async {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isLoading else { return }

        // Eingabe sofort leeren (bessere UX)
        inputText = ""

        // Nutzernachricht speichern
        let userMessage = ChatMessage(role: .user, content: text)
        context.insert(userMessage)
        messages.append(userMessage)
        try? context.save()

        isLoading = true
        errorMessage = nil

        do {
            // Profil für Kontext brauchen wir (falls vorhanden)
            guard let profile = profile else {
                throw ClaudeError.noAPIKey  // Fallback
            }

            // Claude antworten lassen
            let response = try await claudeService.chat(
                userMessage: text,
                history: Array(messages.dropLast()),  // Letzte eigene Nachricht nicht doppelt senden
                profile: profile
            )

            // Antwort speichern
            let assistantMessage = ChatMessage(role: .assistant, content: response)
            context.insert(assistantMessage)
            messages.append(assistantMessage)
            try? context.save()

        } catch {
            errorMessage = error.localizedDescription
            // Fehlermeldung im Chat anzeigen
            let errorMsg = ChatMessage(
                role: .assistant,
                content: "Entschuldigung, es gab einen Fehler: \(error.localizedDescription)"
            )
            context.insert(errorMsg)
            messages.append(errorMsg)
            try? context.save()
        }

        isLoading = false
    }

    // MARK: - Chat-Verlauf löschen
    func clearHistory(context: ModelContext) {
        for message in messages {
            context.delete(message)
        }
        try? context.save()
        messages = []
        loadMessages(context: context)
    }
}
