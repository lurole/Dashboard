import Foundation
import SwiftData

// MARK: - Laufaktivität (von Strava)
// Jede Aktivität entspricht einem Lauf aus Strava.

@Model
final class Activity {

    // Strava Activity ID (eindeutig)
    var stravaID: Int
    var name: String
    var type: String               // "Run", "Walk", "Ride" usw.

    // Distanz und Zeit
    var distanceMeters: Double     // in Metern
    var movingTimeSeconds: Int     // in Sekunden
    var elapsedTimeSeconds: Int

    // Pace und Herzfrequenz
    var averageSpeedMS: Double     // m/s — wird in Min/km umgerechnet
    var maxSpeedMS: Double
    var averageHeartrate: Double?  // optional (braucht HR-Monitor)
    var maxHeartrate: Double?

    // Höhe
    var totalElevationGain: Double // in Metern

    // Datum
    var startDate: Date

    // Analysestatus
    var aiAnalysis: String?        // KI-Analyse (wird nach Abruf gespeichert)
    var analysisDate: Date?

    init(
        stravaID: Int,
        name: String,
        type: String = "Run",
        distanceMeters: Double,
        movingTimeSeconds: Int,
        elapsedTimeSeconds: Int,
        averageSpeedMS: Double,
        maxSpeedMS: Double = 0,
        averageHeartrate: Double? = nil,
        maxHeartrate: Double? = nil,
        totalElevationGain: Double = 0,
        startDate: Date
    ) {
        self.stravaID = stravaID
        self.name = name
        self.type = type
        self.distanceMeters = distanceMeters
        self.movingTimeSeconds = movingTimeSeconds
        self.elapsedTimeSeconds = elapsedTimeSeconds
        self.averageSpeedMS = averageSpeedMS
        self.maxSpeedMS = maxSpeedMS
        self.averageHeartrate = averageHeartrate
        self.maxHeartrate = maxHeartrate
        self.totalElevationGain = totalElevationGain
        self.startDate = startDate
    }
}

// MARK: - Hilfs-Berechnungen
extension Activity {

    /// Distanz in Kilometer
    var distanceKm: Double {
        distanceMeters / 1000.0
    }

    /// Durchschnittspace in Min/km (z.B. 5.30 = 5 Minuten 30 Sekunden)
    var averagePaceMinPerKm: Double {
        guard averageSpeedMS > 0 else { return 0 }
        return (1000.0 / averageSpeedMS) / 60.0
    }

    /// Pace als lesbarer String, z.B. "5:30 min/km"
    var paceString: String {
        let totalSeconds = Int((1000.0 / max(averageSpeedMS, 0.1)))
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d min/km", minutes, seconds)
    }

    /// Laufzeit als lesbarer String, z.B. "45:30"
    var durationString: String {
        let hours = movingTimeSeconds / 3600
        let minutes = (movingTimeSeconds % 3600) / 60
        let seconds = movingTimeSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }

    /// Kompakte Zusammenfassung für die KI
    var summaryForAI: String {
        var summary = """
        Lauf: \(name)
        Datum: \(startDate.formatted(date: .abbreviated, time: .omitted))
        Distanz: \(String(format: "%.2f", distanceKm)) km
        Zeit: \(durationString)
        Pace: \(paceString)
        Höhengewinn: \(Int(totalElevationGain)) m
        """
        if let hr = averageHeartrate {
            summary += "\nDurchschnittliche Herzfrequenz: \(Int(hr)) bpm"
        }
        if let maxHr = maxHeartrate {
            summary += "\nMax. Herzfrequenz: \(Int(maxHr)) bpm"
        }
        return summary
    }
}
