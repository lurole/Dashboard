import Foundation
import SwiftData
import SwiftUI

// MARK: - App ViewModel (Zentraler Zustand)
// Verwaltet den globalen App-Zustand: Login-Status, Nutzerprofil, Fehler.

@Observable
final class AppViewModel {

    // MARK: - Zustand
    var isOnboardingComplete: Bool = false
    var userProfile: UserProfile?
    var isLoading: Bool = false
    var errorMessage: String?
    var showError: Bool = false

    private let keychain = KeychainService.shared
    private let authService = StravaAuthService.shared
    private let apiService = StravaAPIService.shared

    init() {
        // Beim App-Start prüfen ob der Nutzer bereits eingeloggt ist
        isOnboardingComplete = keychain.stravaAccessToken != nil && keychain.claudeAPIKey != nil
    }

    // MARK: - Strava + Einrichtung abschließen
    func completeOnboarding(
        clientSecret: String,
        claudeAPIKey: String,
        goal: RunningGoal,
        fitnessLevel: FitnessLevel,
        context: ModelContext
    ) async {
        isLoading = true
        errorMessage = nil

        do {
            // 1. Claude API Key sichern
            keychain.save(claudeAPIKey, forKey: Config.keychainClaudeAPIKey)

            // 2. Strava OAuth starten
            let athlete = try await authService.connectStrava(clientSecret: clientSecret)

            // 3. Nutzerprofil in Datenbank anlegen
            let profile = UserProfile(
                stravaAthleteID: athlete.id,
                firstName: athlete.firstname,
                lastName: athlete.lastname,
                goal: goal,
                fitnessLevel: fitnessLevel
            )
            profile.profileImageURL = athlete.profileMedium
            context.insert(profile)
            try context.save()

            userProfile = profile
            isOnboardingComplete = true

        } catch {
            showError(error.localizedDescription)
        }

        isLoading = false
    }

    // MARK: - Logout
    func logout(context: ModelContext) {
        keychain.deleteAll()

        // Alle lokalen Daten löschen
        try? context.delete(model: Activity.self)
        try? context.delete(model: TrainingPlan.self)
        try? context.delete(model: ChatMessage.self)
        try? context.delete(model: UserProfile.self)
        try? context.save()

        userProfile = nil
        isOnboardingComplete = false
    }

    // MARK: - Nutzerprofil laden (aus Datenbank)
    func loadProfile(context: ModelContext) {
        let descriptor = FetchDescriptor<UserProfile>()
        userProfile = try? context.fetch(descriptor).first
    }

    // MARK: - Fehler anzeigen
    func showError(_ message: String) {
        errorMessage = message
        showError = true
    }
}
