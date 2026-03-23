import Foundation
import SwiftData

// MARK: - Trainingsplan ViewModel
// Generiert und verwaltet wöchentliche Trainingspläne.

@Observable
final class PlanViewModel {

    var currentPlan: TrainingPlan?
    var isLoading: Bool = false
    var errorMessage: String?

    private let claudeService = ClaudeService.shared

    // MARK: - Aktuellen Plan laden
    func loadCurrentPlan(context: ModelContext) {
        let descriptor = FetchDescriptor<TrainingPlan>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        currentPlan = try? context.fetch(descriptor).first
    }

    // MARK: - Neuen Trainingsplan generieren
    func generatePlan(profile: UserProfile, activities: [Activity], context: ModelContext) async {
        isLoading = true
        errorMessage = nil

        do {
            // Letzte 5 Aktivitäten für Kontext mitgeben
            let recentActivities = Array(activities.prefix(5))

            // Claude um Plan bitten
            let planText = try await claudeService.generateTrainingPlan(
                profile: profile,
                recentActivities: recentActivities
            )

            // Wochenstartdatum (Montag dieser Woche)
            let calendar = Calendar.current
            let weekStart = calendar.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()

            // Plan in Datenbank speichern
            let plan = TrainingPlan(
                weekStartDate: weekStart,
                goal: profile.goal.displayName,
                rawAIResponse: planText,
                workouts: parsePlanToWorkouts(from: planText)
            )
            context.insert(plan)
            try context.save()

            currentPlan = plan

        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Plan-Text in strukturierte Workouts umwandeln
    // Einfaches Parsing: Sucht nach Wochentags-Keywords im Text
    private func parsePlanToWorkouts(from text: String) -> [Workout] {
        let days = [
            (1, "Montag"), (2, "Dienstag"), (3, "Mittwoch"),
            (4, "Donnerstag"), (5, "Freitag"), (6, "Samstag"), (7, "Sonntag")
        ]

        var workouts: [Workout] = []
        let lines = text.components(separatedBy: "\n")

        for (dayNum, dayName) in days {
            // Zeile suchen die den Wochentag enthält
            if let line = lines.first(where: { $0.localizedCaseInsensitiveContains(dayName) }) {
                let isRest = line.localizedCaseInsensitiveContains("Ruhe") ||
                             line.localizedCaseInsensitiveContains("Pause") ||
                             line.localizedCaseInsensitiveContains("frei")

                let workout = Workout(
                    dayOfWeek: dayNum,
                    type: isRest ? .rest : detectWorkoutType(from: line),
                    title: extractTitle(from: line, dayName: dayName),
                    description: line,
                    targetDistanceKm: extractDistance(from: line),
                    targetDurationMinutes: extractDuration(from: line),
                    intensityLevel: isRest ? .veryLow : detectIntensity(from: line)
                )
                workouts.append(workout)
            }
        }

        return workouts
    }

    private func detectWorkoutType(from text: String) -> WorkoutType {
        let lower = text.lowercased()
        if lower.contains("intervall") { return .intervals }
        if lower.contains("tempo")     { return .tempoRun }
        if lower.contains("lang")      { return .longRun }
        if lower.contains("locker") || lower.contains("regeneration") { return .recovery }
        return .easyRun
    }

    private func detectIntensity(from text: String) -> IntensityLevel {
        let lower = text.lowercased()
        if lower.contains("intervall") || lower.contains("wettkampf") { return .high }
        if lower.contains("tempo")  { return .medium }
        if lower.contains("locker") { return .low }
        return .low
    }

    private func extractTitle(from text: String, dayName: String) -> String {
        // Wochentag aus dem Titel entfernen
        let cleaned = text
            .replacingOccurrences(of: "\(dayName):", with: "")
            .replacingOccurrences(of: "\(dayName) –", with: "")
            .replacingOccurrences(of: "**", with: "")
            .trimmingCharacters(in: .whitespaces)
        return cleaned.isEmpty ? dayName : String(cleaned.prefix(60))
    }

    private func extractDistance(from text: String) -> Double? {
        // Sucht Muster wie "5 km", "10km", "5.5km"
        let pattern = #"(\d+(?:\.\d+)?)\s*km"#
        if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: 1), in: text) {
            return Double(text[range])
        }
        return nil
    }

    private func extractDuration(from text: String) -> Int? {
        // Sucht Muster wie "45 Minuten", "30min"
        let pattern = #"(\d+)\s*(?:min|Minuten|Minute)"#
        if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: 1), in: text) {
            return Int(text[range])
        }
        return nil
    }
}
