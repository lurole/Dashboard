import Foundation

// MARK: - Strava API Service
// Lädt Laufaktivitäten und Athleten-Daten von der Strava REST API v3.

final class StravaAPIService {

    static let shared = StravaAPIService()
    private init() {}

    private let keychain = KeychainService.shared
    private let authService = StravaAuthService.shared

    // MARK: - Aktivitäten laden
    // Lädt die letzten 'count' Aktivitäten vom Strava-Account.
    func fetchActivities(page: Int = 1, perPage: Int = 30) async throws -> [Activity] {

        // Token erneuern falls nötig
        try await authService.refreshTokenIfNeeded()

        guard let token = keychain.stravaAccessToken else {
            throw StravaError.apiError("Kein Access Token vorhanden")
        }

        var components = URLComponents(string: "\(Config.stravaAPIBase)/athlete/activities")!
        components.queryItems = [
            URLQueryItem(name: "page",     value: String(page)),
            URLQueryItem(name: "per_page", value: String(perPage))
        ]

        var request = URLRequest(url: components.url!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200
        else {
            throw StravaError.apiError("HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)")
        }

        // JSON dekodieren
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601

        let stravaActivities = try decoder.decode([StravaActivityDTO].self, from: data)

        // Nur Läufe (Runs) filtern und in unser Activity-Model umwandeln
        return stravaActivities
            .filter { $0.type == "Run" }
            .map { $0.toActivity() }
    }

    // MARK: - Athleten-Daten laden
    func fetchAthlete() async throws -> StravaAthlete {
        try await authService.refreshTokenIfNeeded()

        guard let token = keychain.stravaAccessToken else {
            throw StravaError.apiError("Kein Access Token vorhanden")
        }

        var request = URLRequest(url: URL(string: "\(Config.stravaAPIBase)/athlete")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200
        else { throw StravaError.apiError("Athlet konnte nicht geladen werden") }

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let id = json?["id"] as? Int,
              let firstName = json?["firstname"] as? String,
              let lastName = json?["lastname"] as? String
        else { throw StravaError.invalidAthleteData }

        return StravaAthlete(
            id: id,
            firstname: firstName,
            lastname: lastName,
            profileMedium: json?["profile_medium"] as? String
        )
    }
}

// MARK: - Strava API Datenstruktur (Data Transfer Object)
// Diese Struct spiegelt die JSON-Antwort der Strava API wider.

private struct StravaActivityDTO: Decodable {
    let id: Int
    let name: String
    let type: String
    let distance: Double
    let movingTime: Int
    let elapsedTime: Int
    let averageSpeed: Double
    let maxSpeed: Double
    let averageHeartrate: Double?
    let maxHeartrate: Double?
    let totalElevationGain: Double
    let startDateLocal: Date

    // Strava-DTO in unser Activity-Modell umwandeln
    func toActivity() -> Activity {
        Activity(
            stravaID: id,
            name: name,
            type: type,
            distanceMeters: distance,
            movingTimeSeconds: movingTime,
            elapsedTimeSeconds: elapsedTime,
            averageSpeedMS: averageSpeed,
            maxSpeedMS: maxSpeed,
            averageHeartrate: averageHeartrate,
            maxHeartrate: maxHeartrate,
            totalElevationGain: totalElevationGain,
            startDate: startDateLocal
        )
    }
}
