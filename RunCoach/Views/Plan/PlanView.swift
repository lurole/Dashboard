import SwiftUI
import SwiftData

// MARK: - Trainingsplan-Ansicht
// Zeigt den aktuellen Wochenplan oder ermöglicht das Generieren eines neuen.

struct PlanView: View {

    @Environment(AppViewModel.self) private var appVM
    @Environment(\.modelContext) private var context
    @State private var viewModel = PlanViewModel()
    @Query(sort: \Activity.startDate, order: .reverse) private var activities: [Activity]

    var body: some View {
        NavigationStack {
            Group {
                if let plan = viewModel.currentPlan {
                    // Plan anzeigen
                    PlanContentView(plan: plan) {
                        generateNewPlan()
                    }
                } else {
                    // Kein Plan vorhanden
                    ContentUnavailableView {
                        Label("Kein Trainingsplan", systemImage: "calendar.badge.plus")
                    } description: {
                        Text("Lass deinen KI-Coach einen personalisierten Wochenplan erstellen.")
                    } actions: {
                        Button(action: generateNewPlan) {
                            if viewModel.isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Label("Plan erstellen", systemImage: "sparkles")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.isLoading)
                    }
                }
            }
            .navigationTitle("Trainingsplan")
            .toolbar {
                if viewModel.currentPlan != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: generateNewPlan) {
                            if viewModel.isLoading {
                                ProgressView()
                            } else {
                                Image(systemName: "arrow.clockwise")
                            }
                        }
                        .disabled(viewModel.isLoading)
                    }
                }
            }
            .onAppear {
                viewModel.loadCurrentPlan(context: context)
            }
            .alert("Fehler", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    private func generateNewPlan() {
        guard let profile = appVM.userProfile else { return }
        Task {
            await viewModel.generatePlan(
                profile: profile,
                activities: Array(activities),
                context: context
            )
        }
    }
}

// MARK: - Plan-Inhalt
private struct PlanContentView: View {
    let plan: TrainingPlan
    var onRefresh: () -> Void

    var body: some View {
        List {
            // Ziel & Datum
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Ziel: \(plan.goal)", systemImage: "target")
                        .font(.body.weight(.medium))
                    Text("Erstellt am \(plan.createdAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            // Trainingseinheiten nach Wochentag
            Section("Diese Woche") {
                if plan.workouts.isEmpty {
                    // Rohe Textantwort anzeigen wenn kein Parsing möglich war
                    Text(plan.rawAIResponse)
                        .font(.body)
                } else {
                    ForEach(plan.workouts.sorted { $0.dayOfWeek < $1.dayOfWeek }) { workout in
                        NavigationLink(destination: WorkoutDetailView(workout: workout)) {
                            WorkoutRowView(workout: workout)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Trainingseinheit-Zeile
private struct WorkoutRowView: View {
    let workout: Workout

    var body: some View {
        HStack(spacing: 12) {
            // Wochentag
            Text(workout.dayName)
                .font(.caption.bold())
                .frame(width: 28)
                .foregroundStyle(.secondary)

            // Typ-Emoji
            Text(workout.type.emoji)
                .font(.title3)

            // Details
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.title)
                    .font(.body)
                    .lineLimit(1)
                HStack(spacing: 8) {
                    if let km = workout.targetDistanceKm {
                        Text("\(String(format: "%.1f", km)) km")
                    }
                    if let min = workout.targetDurationMinutes {
                        Text("\(min) min")
                    }
                    Text(workout.intensityLevel.rawValue)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            // Erledigt-Checkmark
            if workout.isCompleted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
        .padding(.vertical, 2)
        .opacity(workout.type == .rest ? 0.5 : 1.0)
    }
}
