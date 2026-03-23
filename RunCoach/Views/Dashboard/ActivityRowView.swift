import SwiftUI

// MARK: - Aktivitäts-Zeile in der Liste
// Zeigt kompakte Infos zu einer Laufaktivität.

struct ActivityRowView: View {
    let activity: Activity

    var body: some View {
        HStack(spacing: 12) {
            // Datum-Badge
            VStack(spacing: 2) {
                Text(activity.startDate.formatted(.dateTime.day()))
                    .font(.title3.bold())
                Text(activity.startDate.formatted(.dateTime.month(.abbreviated)))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 44)
            .padding(8)
            .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))

            // Hauptinfos
            VStack(alignment: .leading, spacing: 4) {
                Text(activity.name)
                    .font(.body.weight(.medium))
                    .lineLimit(1)

                HStack(spacing: 12) {
                    Label(
                        String(format: "%.2f km", activity.distanceKm),
                        systemImage: "arrow.triangle.swap"
                    )
                    Label(activity.durationString, systemImage: "clock")
                    Label(activity.paceString, systemImage: "speedometer")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            // KI-Analyse vorhanden?
            if activity.aiAnalysis != nil {
                Image(systemName: "brain.head.profile.fill")
                    .font(.caption)
                    .foregroundStyle(.purple.opacity(0.7))
            }
        }
        .padding(.vertical, 4)
    }
}
