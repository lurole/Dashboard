import SwiftUI

// MARK: - Detail-Ansicht einer Trainingseinheit

struct WorkoutDetailView: View {
    let workout: Workout

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // Header
                HStack(spacing: 16) {
                    Text(workout.type.emoji)
                        .font(.system(size: 50))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(workout.type.rawValue)
                            .font(.title3.bold())
                        Text(workout.intensityLevel.rawValue)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(.orange.opacity(0.15), in: Capsule())
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 14))

                // Zielwerte
                if workout.targetDistanceKm != nil || workout.targetDurationMinutes != nil {
                    HStack(spacing: 12) {
                        if let km = workout.targetDistanceKm {
                            InfoPill(icon: "arrow.triangle.swap", text: "\(String(format: "%.1f", km)) km", color: .blue)
                        }
                        if let min = workout.targetDurationMinutes {
                            InfoPill(icon: "clock.fill", text: "\(min) min", color: .green)
                        }
                    }
                }

                // Beschreibung
                VStack(alignment: .leading, spacing: 8) {
                    Text("Beschreibung").font(.headline)
                    Text(workout.description)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .navigationTitle(workout.dayName)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct InfoPill: View {
    let icon: String
    let text: String
    let color: Color

    var body: some View {
        Label(text, systemImage: icon)
            .font(.subheadline.bold())
            .foregroundStyle(color)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(color.opacity(0.12), in: Capsule())
    }
}
