import SwiftUI

// MARK: - KI-Analyse einer Laufaktivität
// Zeigt die KI-Analyse des Coaches zu einem einzelnen Lauf.

struct AnalysisView: View {

    @Environment(AppViewModel.self) private var appVM
    @Environment(\.modelContext) private var context
    @State private var viewModel = AnalysisViewModel()

    let activity: Activity

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // Lauf-Zusammenfassung
                ActivityStatsGrid(activity: activity)
                    .padding(.horizontal)

                Divider()

                // KI-Analyse
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Coach Analyse", systemImage: "brain.head.profile.fill")
                            .font(.headline)
                            .foregroundStyle(.purple)
                        Spacer()

                        // Analyse erneuern
                        if activity.aiAnalysis != nil {
                            Button {
                                viewModel.resetAnalysis(for: activity)
                                loadAnalysis()
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .font(.caption)
                            }
                            .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal)

                    if viewModel.isLoading {
                        VStack(spacing: 12) {
                            ProgressView()
                            Text("Dein Coach analysiert den Lauf...")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)

                    } else if let error = viewModel.errorMessage {
                        VStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            Button("Erneut versuchen") { loadAnalysis() }
                                .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()

                    } else if !viewModel.analysisText.isEmpty {
                        Text(viewModel.analysisText)
                            .font(.body)
                            .padding(.horizontal)

                        if let date = activity.analysisDate {
                            Text("Analysiert am \(date.formatted(date: .abbreviated, time: .shortened))")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .padding(.horizontal)
                        }
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationTitle(activity.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { loadAnalysis() }
    }

    private func loadAnalysis() {
        guard let profile = appVM.userProfile else { return }
        Task {
            await viewModel.analyzeActivity(activity, profile: profile)
        }
    }
}

// MARK: - Statistik-Grid für einen Lauf
private struct ActivityStatsGrid: View {
    let activity: Activity

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatCard(title: "Distanz", value: String(format: "%.2f km", activity.distanceKm), icon: "arrow.triangle.swap", color: .blue)
            StatCard(title: "Zeit", value: activity.durationString, icon: "clock.fill", color: .green)
            StatCard(title: "Ø Pace", value: activity.paceString, icon: "speedometer", color: .orange)
            StatCard(title: "Höhengewinn", value: "\(Int(activity.totalElevationGain)) m", icon: "mountain.2.fill", color: .brown)
            if let hr = activity.averageHeartrate {
                StatCard(title: "Ø Herzfrequenz", value: "\(Int(hr)) bpm", icon: "heart.fill", color: .red)
            }
            if let maxHr = activity.maxHeartrate {
                StatCard(title: "Max. HF", value: "\(Int(maxHr)) bpm", icon: "heart.circle.fill", color: .pink)
            }
        }
    }
}

private struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.title3.bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    }
}
