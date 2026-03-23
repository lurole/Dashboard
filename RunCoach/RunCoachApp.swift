import SwiftUI
import SwiftData

// MARK: - App Entry Point
// Dies ist der Startpunkt der App. Hier wird der Datenbank-Container erstellt.

@main
struct RunCoachApp: App {

    // ModelContainer verwaltet die lokale Datenbank (SwiftData)
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(
                for: Activity.self,
                     TrainingPlan.self,
                     ChatMessage.self,
                     UserProfile.self
            )
        } catch {
            fatalError("Datenbank konnte nicht erstellt werden: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            // AppViewModel verwaltet den globalen App-Zustand (Login, Profil)
            ContentView()
                .environment(AppViewModel())
        }
        .modelContainer(container)
    }
}
