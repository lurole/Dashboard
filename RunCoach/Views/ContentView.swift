import SwiftUI
import SwiftData

// MARK: - Root View
// Entscheidet ob Onboarding oder Hauptapp angezeigt wird.

struct ContentView: View {

    @Environment(AppViewModel.self) private var appVM
    @Environment(\.modelContext) private var context

    var body: some View {
        if appVM.isOnboardingComplete {
            MainTabView()
                .onAppear { appVM.loadProfile(context: context) }
        } else {
            OnboardingView()
        }
    }
}

// MARK: - Haupt-Navigation (3 Tabs)
struct MainTabView: View {

    @Environment(AppViewModel.self) private var appVM

    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "chart.bar.fill")
                }

            PlanView()
                .tabItem {
                    Label("Trainingsplan", systemImage: "calendar")
                }

            ChatView()
                .tabItem {
                    Label("Coach", systemImage: "bubble.left.and.bubble.right.fill")
                }
        }
        .alert("Fehler", isPresented: Binding(
            get: { appVM.showError },
            set: { appVM.showError = $0 }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(appVM.errorMessage ?? "Unbekannter Fehler")
        }
    }
}
