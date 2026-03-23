import Foundation
import SwiftData

// MARK: - Trainingsplan
// Ein wöchentlicher Plan mit einzelnen Trainingseinheiten.

@Model
final class TrainingPlan {

    var weekStartDate: Date
    var goal: String               // z.B. "10k in unter 55 Minuten"
    var rawAIResponse: String      // Original-Antwort von Claude
    var workouts: [Workout]        // Einzelne Trainingseinheiten
    var createdAt: Date

    var isCurrentWeek: Bool {
        let calendar = Calendar.current
        return calendar.isDate(weekStartDate, equalTo: Date(), toGranularity: .weekOfYear)
    }

    init(weekStartDate: Date, goal: String, rawAIResponse: String, workouts: [Workout] = []) {
        self.weekStartDate = weekStartDate
        self.goal = goal
        self.rawAIResponse = rawAIResponse
        self.workouts = workouts
        self.createdAt = Date()
    }
}

// MARK: - Einzelne Trainingseinheit
// Wird als JSON in SwiftData gespeichert (Codable)
struct Workout: Codable, Identifiable {
    var id: UUID = UUID()
    var dayOfWeek: Int             // 1 = Montag, 7 = Sonntag
    var type: WorkoutType
    var title: String              // z.B. "Lockerer 5km Lauf"
    var description: String        // Detaillierte Anweisungen
    var targetDistanceKm: Double?
    var targetDurationMinutes: Int?
    var intensityLevel: IntensityLevel
    var isCompleted: Bool = false

    var dayName: String {
        let days = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
        let index = max(0, min(dayOfWeek - 1, 6))
        return days[index]
    }
}

// MARK: - Trainingstyp
enum WorkoutType: String, Codable, CaseIterable {
    case easyRun      = "Lockerer Lauf"
    case tempoRun     = "Tempolauf"
    case intervals    = "Intervalle"
    case longRun      = "Langer Lauf"
    case recovery     = "Regeneration"
    case rest         = "Ruhetag"
    case crossTraining = "Alternativtraining"

    var emoji: String {
        switch self {
        case .easyRun:       return "🟢"
        case .tempoRun:      return "🟡"
        case .intervals:     return "🔴"
        case .longRun:       return "🔵"
        case .recovery:      return "🟣"
        case .rest:          return "⚪"
        case .crossTraining: return "🟠"
        }
    }
}

// MARK: - Intensitätslevel
enum IntensityLevel: String, Codable {
    case veryLow  = "Sehr leicht"
    case low      = "Leicht"
    case medium   = "Mittel"
    case high     = "Hart"
    case veryHigh = "Sehr hart"
}
