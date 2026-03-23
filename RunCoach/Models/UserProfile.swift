import Foundation
import SwiftData

// MARK: - Nutzerprofil
// Speichert das Ziel und Fitnesslevel des Läufers.

@Model
final class UserProfile {

    var stravaAthleteID: Int       // Eindeutige Strava-Nutzer-ID
    var firstName: String
    var lastName: String
    var profileImageURL: String?

    var goal: RunningGoal          // Trainingsziel (5k, 10k, etc.)
    var fitnessLevel: FitnessLevel // Erfahrungslevel

    var targetRaceDate: Date?      // Optionales Wettkampfdatum
    var weeklyKmTarget: Double     // Gewünschte Wochendistanz in km

    var createdAt: Date

    init(
        stravaAthleteID: Int,
        firstName: String,
        lastName: String,
        goal: RunningGoal = .fiveK,
        fitnessLevel: FitnessLevel = .beginner,
        weeklyKmTarget: Double = 20.0
    ) {
        self.stravaAthleteID = stravaAthleteID
        self.firstName = firstName
        self.lastName = lastName
        self.goal = goal
        self.fitnessLevel = fitnessLevel
        self.weeklyKmTarget = weeklyKmTarget
        self.createdAt = Date()
    }
}

// MARK: - Trainingsziel
enum RunningGoal: String, Codable, CaseIterable {
    case fiveK         = "5k"
    case tenK          = "10k"
    case halfMarathon  = "Halbmarathon"
    case marathon      = "Marathon"

    var displayName: String { rawValue }

    var targetDistanceKm: Double {
        switch self {
        case .fiveK:        return 5.0
        case .tenK:         return 10.0
        case .halfMarathon: return 21.1
        case .marathon:     return 42.2
        }
    }

    var emoji: String {
        switch self {
        case .fiveK:        return "🏃"
        case .tenK:         return "🏃‍♂️"
        case .halfMarathon: return "🥈"
        case .marathon:     return "🏅"
        }
    }
}

// MARK: - Fitnesslevel
enum FitnessLevel: String, Codable, CaseIterable {
    case beginner     = "Einsteiger"
    case intermediate = "Mittel"
    case advanced     = "Fortgeschritten"

    var displayName: String { rawValue }

    var description: String {
        switch self {
        case .beginner:     return "Ich laufe weniger als 6 Monate regelmäßig"
        case .intermediate: return "Ich laufe seit 6-24 Monaten regelmäßig"
        case .advanced:     return "Ich laufe seit mehr als 2 Jahren regelmäßig"
        }
    }
}

// MARK: - Zusammenfassung für KI
extension UserProfile {
    var summaryForAI: String {
        """
        Läufer: \(firstName) \(lastName)
        Ziel: \(goal.displayName) (\(goal.targetDistanceKm) km)
        Fitnesslevel: \(fitnessLevel.displayName) — \(fitnessLevel.description)
        Gewünschte Wochendistanz: \(Int(weeklyKmTarget)) km
        """
    }
}
