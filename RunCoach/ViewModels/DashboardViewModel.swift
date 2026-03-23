import Foundation
import SwiftData

// MARK: - Dashboard ViewModel
// Lädt Strava-Aktivitäten und synchronisiert sie mit der lokalen Datenbank.

@Observable
final class DashboardViewModel {

    var activities: [Activity] = []
    var isLoading: Bool = false
    var errorMessage: String?
    var lastSyncDate: Date?

    private let apiService = StravaAPIService.shared

    // MARK: - Aktivitäten laden (von Datenbank)
    func loadActivities(context: ModelContext) {
        var descriptor = FetchDescriptor<Activity>(
            sortBy: [SortDescriptor(\.startDate, order: .reverse)]
        )
        descriptor.fetchLimit = 50
        activities = (try? context.fetch(descriptor)) ?? []
    }

    // MARK: - Mit Strava synchronisieren
    func syncWithStrava(context: ModelContext) async {
        isLoading = true
        errorMessage = nil

        do {
            let fetched = try await apiService.fetchActivities(page: 1, perPage: 30)

            // Vorhandene Strava-IDs abfragen um Duplikate zu vermeiden
            let existingIDs = Set(activities.map { $0.stravaID })

            var newCount = 0
            for activity in fetched {
                if !existingIDs.contains(activity.stravaID) {
                    context.insert(activity)
                    newCount += 1
                }
            }

            if newCount > 0 {
                try context.save()
            }

            // Lokale Liste neu laden
            loadActivities(context: context)
            lastSyncDate = Date()

        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Wochenstatistiken
    var weeklyStats: WeeklyStats {
        let calendar = Calendar.current
        let startOfWeek = calendar.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()

        let thisWeek = activities.filter { $0.startDate >= startOfWeek }

        return WeeklyStats(
            totalRuns: thisWeek.count,
            totalDistanceKm: thisWeek.reduce(0) { $0 + $1.distanceKm },
            totalTimeSeconds: thisWeek.reduce(0) { $0 + $1.movingTimeSeconds }
        )
    }
}

// MARK: - Wochenstatistiken
struct WeeklyStats {
    let totalRuns: Int
    let totalDistanceKm: Double
    let totalTimeSeconds: Int

    var totalTimeString: String {
        let hours = totalTimeSeconds / 3600
        let minutes = (totalTimeSeconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)min"
        }
        return "\(minutes) min"
    }
}
