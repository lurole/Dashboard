import Foundation
import AuthenticationServices

// MARK: - Strava OAuth 2.0 Service
// Kümmert sich um das Verbinden des Strava-Accounts und das Erneuern von Tokens.

@MainActor
final class StravaAuthService: NSObject, ASWebAuthenticationPresentationContextProviding {

    static let shared = StravaAuthService()
    private override init() { super.init() }

    private let keychain = KeychainService.shared

    // MARK: - Strava verbinden (OAuth-Fluss starten)
    // Diese Funktion öffnet Safari, der Nutzer loggt sich bei Strava ein,
    // und wird danach automatisch zurück zur App geleitet.
    func connectStrava(clientSecret: String) async throws -> StravaAthlete {

        // Strava-Client-Secret sicher speichern (wird für Token-Refresh benötigt)
        keychain.save(clientSecret, forKey: Config.keychainStravaClientSecret)

        // 1. Autorisierungs-URL bauen
        var components = URLComponents(string: Config.stravaAuthURL)!
        components.queryItems = [
            URLQueryItem(name: "client_id",     value: Config.stravaClientID),
            URLQueryItem(name: "redirect_uri",  value: Config.stravaRedirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "approval_prompt", value: "auto"),
            URLQueryItem(name: "scope",         value: Config.stravaScopes)
        ]

        guard let authURL = components.url else {
            throw StravaError.invalidURL
        }

        // 2. Safari-Browser öffnen und auf Callback warten
        let callbackURL = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: "runcoach"
            ) { callbackURL, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else if let callbackURL = callbackURL {
                    continuation.resume(returning: callbackURL)
                } else {
                    continuation.resume(throwing: StravaError.authCancelled)
                }
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            session.start()
        }

        // 3. Autorisierungs-Code aus der Callback-URL extrahieren
        guard let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false),
              let code = components.queryItems?.first(where: { $0.name == "code" })?.value
        else {
            throw StravaError.noCodeInCallback
        }

        // 4. Code gegen Access Token tauschen
        return try await exchangeCodeForToken(code: code, clientSecret: clientSecret)
    }

    // MARK: - Code gegen Token tauschen
    private func exchangeCodeForToken(code: String, clientSecret: String) async throws -> StravaAthlete {
        var request = URLRequest(url: URL(string: Config.stravaTokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: String] = [
            "client_id":     Config.stravaClientID,
            "client_secret": clientSecret,
            "code":          code,
            "grant_type":    "authorization_code"
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200
        else {
            throw StravaError.tokenExchangeFailed
        }

        return try saveTokensAndDecodeAthlete(from: data)
    }

    // MARK: - Token erneuern (wenn abgelaufen)
    func refreshTokenIfNeeded() async throws {
        guard keychain.isStravaTokenExpired else { return }  // Noch gültig

        guard let refreshToken = keychain.stravaRefreshToken,
              let clientSecret = keychain.load(key: Config.keychainStravaClientSecret)
        else { throw StravaError.noRefreshToken }

        var request = URLRequest(url: URL(string: Config.stravaTokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: String] = [
            "client_id":     Config.stravaClientID,
            "client_secret": clientSecret,
            "refresh_token": refreshToken,
            "grant_type":    "refresh_token"
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200
        else { throw StravaError.tokenRefreshFailed }

        // Neue Tokens speichern (Athlet-Daten kommen hier nicht zurück)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        if let accessToken = json?["access_token"] as? String {
            keychain.save(accessToken, forKey: Config.keychainStravaAccessToken)
        }
        if let refreshToken = json?["refresh_token"] as? String {
            keychain.save(refreshToken, forKey: Config.keychainStravaRefreshToken)
        }
        if let expiresAt = json?["expires_at"] as? Double {
            keychain.save(String(expiresAt), forKey: Config.keychainStravaExpiresAt)
        }
    }

    // MARK: - Tokens speichern und Athlet dekodieren
    private func saveTokensAndDecodeAthlete(from data: Data) throws -> StravaAthlete {
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]

        guard let accessToken = json?["access_token"] as? String else {
            throw StravaError.invalidTokenResponse
        }

        keychain.save(accessToken, forKey: Config.keychainStravaAccessToken)

        if let refreshToken = json?["refresh_token"] as? String {
            keychain.save(refreshToken, forKey: Config.keychainStravaRefreshToken)
        }
        if let expiresAt = json?["expires_at"] as? Double {
            keychain.save(String(expiresAt), forKey: Config.keychainStravaExpiresAt)
        }

        // Athleten-Daten aus der Antwort extrahieren
        guard let athleteJSON = json?["athlete"] as? [String: Any],
              let id = athleteJSON["id"] as? Int,
              let firstName = athleteJSON["firstname"] as? String,
              let lastName = athleteJSON["lastname"] as? String
        else { throw StravaError.invalidAthleteData }

        return StravaAthlete(
            id: id,
            firstname: firstName,
            lastname: lastName,
            profileMedium: athleteJSON["profile_medium"] as? String
        )
    }

    // MARK: - ASWebAuthenticationPresentationContextProviding
    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        ASPresentationAnchor()
    }
}

// MARK: - Strava Athlet (temporäres Modell aus OAuth-Antwort)
struct StravaAthlete {
    let id: Int
    let firstname: String
    let lastname: String
    let profileMedium: String?
}

// MARK: - Fehler
enum StravaError: LocalizedError {
    case invalidURL
    case authCancelled
    case noCodeInCallback
    case tokenExchangeFailed
    case tokenRefreshFailed
    case invalidTokenResponse
    case invalidAthleteData
    case noRefreshToken
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:           return "Ungültige Strava-URL"
        case .authCancelled:        return "Anmeldung abgebrochen"
        case .noCodeInCallback:     return "Kein Autorisierungs-Code erhalten"
        case .tokenExchangeFailed:  return "Token-Austausch fehlgeschlagen"
        case .tokenRefreshFailed:   return "Token-Erneuerung fehlgeschlagen"
        case .invalidTokenResponse: return "Ungültige Token-Antwort"
        case .invalidAthleteData:   return "Athleten-Daten konnten nicht gelesen werden"
        case .noRefreshToken:       return "Kein Refresh-Token vorhanden — bitte neu verbinden"
        case .apiError(let msg):    return "Strava API Fehler: \(msg)"
        }
    }
}
