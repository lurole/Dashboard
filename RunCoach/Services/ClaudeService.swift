import Foundation

// MARK: - Claude AI Service
// Sendet Anfragen an die Anthropic Claude API (claude-sonnet-4-6).
// Wird für Trainingsanalysen, Trainingspläne und den Chat-Coach verwendet.

final class ClaudeService {

    static let shared = ClaudeService()
    private init() {}

    private let keychain = KeychainService.shared

    // MARK: - System-Prompt (Persönlichkeit des Coaches)
    private let systemPrompt = """
    Du bist ein erfahrener Laufcoach mit über 10 Jahren Erfahrung. \
    Du hast Athleten aller Leistungsstufen trainiert — von Anfängern bis zu Marathonläufern. \
    Dein Coaching-Stil ist:
    - Motivierend und positiv, aber direkt und ehrlich
    - Wissenschaftlich fundiert (basierend auf aktueller Sportwissenschaft)
    - Individuell angepasst an das Ziel und Niveau des Athleten
    - Praktisch und umsetzbar

    Du antwortest immer auf Deutsch. \
    Bei der Trainingsanalyse gibst du konkrete Verbesserungsvorschläge. \
    Bei Trainingsplänen achtest du auf ausreichend Regeneration (80/20 Regel: 80% leicht, 20% intensiv). \
    Du verwendest Emojis sparsam und nur wenn sie den Text auflockern.
    """

    // MARK: - Trainingsaktivität analysieren
    func analyzeActivity(_ activity: Activity, profile: UserProfile) async throws -> String {
        let userMessage = """
        Bitte analysiere meinen letzten Lauf und gib mir Feedback:

        \(activity.summaryForAI)

        Mein Profil:
        \(profile.summaryForAI)

        Analysiere folgende Aspekte:
        1. War die Pace für mein Niveau angemessen?
        2. Was lief gut?
        3. Was könnte ich verbessern?
        4. Wie sollte das nächste Training aussehen?
        """

        return try await sendMessage(userMessage: userMessage, conversationHistory: [])
    }

    // MARK: - Trainingsplan generieren
    func generateTrainingPlan(profile: UserProfile, recentActivities: [Activity]) async throws -> String {
        var activitiesSummary = ""
        if recentActivities.isEmpty {
            activitiesSummary = "Noch keine Aktivitäten vorhanden."
        } else {
            let last5 = Array(recentActivities.prefix(5))
            activitiesSummary = last5.map { $0.summaryForAI }.joined(separator: "\n\n---\n\n")
        }

        let userMessage = """
        Erstelle mir einen Trainingsplan für die kommende Woche.

        Mein Profil:
        \(profile.summaryForAI)

        Meine letzten Aktivitäten:
        \(activitiesSummary)

        Bitte erstelle einen 7-Tage-Plan (Montag bis Sonntag) mit:
        - Konkreten Trainingseinheiten (Distanz, Pace-Bereich, Intensität)
        - Ruhetagen zur Regeneration
        - Kurzer Erklärung für jede Einheit

        Formatiere den Plan übersichtlich mit Wochentagen.
        """

        return try await sendMessage(userMessage: userMessage, conversationHistory: [])
    }

    // MARK: - Chat mit dem Coach
    func chat(userMessage: String, history: [ChatMessage], profile: UserProfile) async throws -> String {
        // Kontext-Nachricht am Anfang (damit der Coach den Athleten kennt)
        let contextMessage = ChatMessage(role: .user,
            content: "Mein Profil: \(profile.summaryForAI)")
        let contextResponse = ChatMessage(role: .assistant,
            content: "Verstanden! Ich kenne dein Profil und werde mein Coaching darauf abstimmen.")

        // Vollständige Konversationshistorie aufbauen
        var fullHistory: [[String: String]] = [
            contextMessage.apiRepresentation,
            contextResponse.apiRepresentation
        ]

        // Letzte 20 Nachrichten aus der Historie hinzufügen (Kontextfenster begrenzen)
        let recentHistory = history.suffix(20)
        fullHistory += recentHistory.map { $0.apiRepresentation }

        return try await sendMessage(userMessage: userMessage, conversationHistory: fullHistory)
    }

    // MARK: - Kernnachricht senden
    private func sendMessage(userMessage: String, conversationHistory: [[String: String]]) async throws -> String {

        guard let apiKey = keychain.claudeAPIKey, !apiKey.isEmpty else {
            throw ClaudeError.noAPIKey
        }

        // Nachrichten zusammenstellen
        var messages = conversationHistory
        messages.append(["role": "user", "content": userMessage])

        // Request-Body
        let requestBody: [String: Any] = [
            "model":       Config.claudeModel,
            "max_tokens":  Config.claudeMaxTokens,
            "system":      systemPrompt,
            "messages":    messages
        ]

        var request = URLRequest(url: URL(string: Config.claudeAPIURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json",   forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey,               forHTTPHeaderField: "x-api-key")
        request.setValue(Config.claudeAPIVersion, forHTTPHeaderField: "anthropic-version")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ClaudeError.networkError
        }

        // Fehlerbehandlung
        if httpResponse.statusCode == 401 {
            throw ClaudeError.invalidAPIKey
        }
        if httpResponse.statusCode == 429 {
            throw ClaudeError.rateLimited
        }
        guard httpResponse.statusCode == 200 else {
            throw ClaudeError.apiError("HTTP \(httpResponse.statusCode)")
        }

        // Antwort parsen
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let content = json?["content"] as? [[String: Any]],
              let firstBlock = content.first,
              let text = firstBlock["text"] as? String
        else {
            throw ClaudeError.invalidResponse
        }

        return text
    }
}

// MARK: - Fehler
enum ClaudeError: LocalizedError {
    case noAPIKey
    case invalidAPIKey
    case rateLimited
    case networkError
    case invalidResponse
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .noAPIKey:         return "Kein Claude API Key hinterlegt. Bitte in den Einstellungen eintragen."
        case .invalidAPIKey:    return "Ungültiger Claude API Key. Bitte in den Einstellungen prüfen."
        case .rateLimited:      return "Zu viele Anfragen. Bitte kurz warten."
        case .networkError:     return "Netzwerkfehler. Bitte Internetverbindung prüfen."
        case .invalidResponse:  return "Unerwartete Antwort von der KI."
        case .apiError(let msg): return "Claude API Fehler: \(msg)"
        }
    }
}
