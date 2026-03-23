import SwiftUI

// MARK: - Einstellungen
// API-Keys aktualisieren und Profil anpassen.

struct SettingsView: View {

    @Environment(AppViewModel.self) private var appVM
    @Environment(\.modelContext) private var context

    @State private var claudeAPIKey: String = ""
    @State private var stravaClientSecret: String = ""
    @State private var showLogoutConfirm: Bool = false
    @State private var savedConfirmation: Bool = false

    private let keychain = KeychainService.shared

    var body: some View {
        Form {
            // Profil-Info
            if let profile = appVM.userProfile {
                Section("Profil") {
                    LabeledContent("Name", value: "\(profile.firstName) \(profile.lastName)")
                    LabeledContent("Ziel", value: profile.goal.displayName)
                    LabeledContent("Level", value: profile.fitnessLevel.displayName)
                }
            }

            // API Keys
            Section {
                SecureField("Claude API Key", text: $claudeAPIKey, prompt: Text("sk-ant-..."))
                    .textContentType(.password)
                    .autocorrectionDisabled()
                    .autocapitalization(.none)

                SecureField("Strava Client Secret", text: $stravaClientSecret)
                    .textContentType(.password)
                    .autocorrectionDisabled()

                Button {
                    if !claudeAPIKey.isEmpty {
                        keychain.save(claudeAPIKey, forKey: Config.keychainClaudeAPIKey)
                    }
                    if !stravaClientSecret.isEmpty {
                        keychain.save(stravaClientSecret, forKey: Config.keychainStravaClientSecret)
                    }
                    claudeAPIKey = ""
                    stravaClientSecret = ""
                    savedConfirmation = true
                } label: {
                    Label("Speichern", systemImage: "checkmark.circle")
                }
                .disabled(claudeAPIKey.isEmpty && stravaClientSecret.isEmpty)

            } header: {
                Text("API Keys")
            } footer: {
                Text("Keys werden sicher im Keychain gespeichert. Leer lassen um den bestehenden Key zu behalten.")
            }

            // Logout
            Section {
                Button(role: .destructive) {
                    showLogoutConfirm = true
                } label: {
                    Label("Abmelden & Daten löschen", systemImage: "rectangle.portrait.and.arrow.right")
                }
            }
        }
        .navigationTitle("Einstellungen")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Gespeichert", isPresented: $savedConfirmation) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Die API Keys wurden sicher gespeichert.")
        }
        .confirmationDialog(
            "Wirklich abmelden?",
            isPresented: $showLogoutConfirm,
            titleVisibility: .visible
        ) {
            Button("Abmelden & alle Daten löschen", role: .destructive) {
                appVM.logout(context: context)
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Alle lokalen Daten (Aktivitäten, Chat-Verlauf, Trainingsplan) werden gelöscht.")
        }
    }
}
