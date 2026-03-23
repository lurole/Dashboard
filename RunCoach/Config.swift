import Foundation

// MARK: - App-Konfiguration
// Trage hier deine Strava App-Daten ein.
// Den Claude API Key gibst du beim ersten App-Start ein (wird sicher im Keychain gespeichert).

enum Config {

    // MARK: Strava
    // Erstelle deine App unter: https://www.strava.com/settings/api
    // WICHTIG: Setze bei "Authorization Callback Domain" den Wert: localhost
    static let stravaClientID = "DEINE_STRAVA_CLIENT_ID"   // <-- hier eintragen
    static let stravaRedirectURI = "runcoach://auth"
    static let stravaScopes = "activity:read_all,read"

    // Strava API Endpoints
    static let stravaAPIBase     = "https://www.strava.com/api/v3"
    static let stravaAuthURL     = "https://www.strava.com/oauth/mobile/authorize"
    static let stravaTokenURL    = "https://www.strava.com/oauth/token"

    // MARK: Claude API
    static let claudeAPIURL      = "https://api.anthropic.com/v1/messages"
    static let claudeModel       = "claude-sonnet-4-6"
    static let claudeAPIVersion  = "2023-06-01"
    static let claudeMaxTokens   = 2048

    // MARK: Keychain Keys (interne Bezeichner, nicht ändern)
    static let keychainStravaAccessToken  = "strava_access_token"
    static let keychainStravaRefreshToken = "strava_refresh_token"
    static let keychainStravaExpiresAt    = "strava_expires_at"
    static let keychainStravaClientSecret = "strava_client_secret"  // Du gibst das beim Onboarding ein
    static let keychainClaudeAPIKey       = "claude_api_key"
}
