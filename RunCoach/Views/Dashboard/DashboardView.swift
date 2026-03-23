import SwiftUI
import SwiftData

// MARK: - Dashboard
// Zeigt eine Übersicht der letzten Läufe und Wochenstatistiken.

struct DashboardView: View {

    @Environment(AppViewModel.self) private var appVM
    @Environment(\.modelContext) private var context
    @State private var viewModel = DashboardViewModel()
    @State private var selectedActivity: Activity?

    var body: some View {
        NavigationStack {
            List {
                // Wochenstatistiken
                Section {
                    WeeklyStatsCard(stats: viewModel.weeklyStats)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .listRowBackground(Color.clear)
                }

                // Letzte Läufe
                Section("Letzte Läufe") {
                    if viewModel.activities.isEmpty && !viewModel.isLoading {
                        ContentUnavailableView(
                            "Noch keine Läufe",
                            systemImage: "figure.run",
                            description: Text("Synchronisiere mit Strava um deine Läufe zu laden.")
                        )
                    } else {
                        ForEach(viewModel.activities) { activity in
                            NavigationLink(destination: AnalysisView(activity: activity)) {
                                ActivityRowView(activity: activity)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Dashboard")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await viewModel.syncWithStrava(context: context) }
                    } label: {
                        if viewModel.isLoading {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(viewModel.isLoading)
                }

                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink(destination: SettingsView()) {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .refreshable {
                await viewModel.syncWithStrava(context: context)
            }
            .onAppear {
                viewModel.loadActivities(context: context)
            }
        }
    }
}

// MARK: - Wochenstatistik-Karte
private struct WeeklyStatsCard: View {
    let stats: WeeklyStats

    var body: some View {
        HStack(spacing: 0) {
            StatItem(value: "\(stats.totalRuns)", label: "Läufe")
            Divider().frame(height: 40)
            StatItem(
                value: String(format: "%.1f", stats.totalDistanceKm),
                label: "km diese Woche"
            )
            Divider().frame(height: 40)
            StatItem(value: stats.totalTimeString, label: "Zeit")
        }
        .padding()
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct StatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(.orange)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
