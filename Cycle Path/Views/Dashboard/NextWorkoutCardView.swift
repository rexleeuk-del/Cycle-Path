import SwiftUI

struct NextWorkoutCardView: View {
    let session: TrainingSession

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(dayNames[safe: session.dayOfWeek] ?? "")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)

                Text(session.type.zoneLabel)
                    .font(.caption2.bold())
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(AppColors.sessionColor(session.type).opacity(0.2))
                    .foregroundStyle(AppColors.sessionColor(session.type))
                    .clipShape(Capsule())

                Spacer()
            }

            Text(session.name)
                .font(.headline)

            Text(session.description)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 16) {
                Label("\(session.durationMinutes) min", systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Label("TSS \(Int(session.targetTSS))", systemImage: "flame")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Zone breakdown
            if !session.zones.isEmpty {
                Divider()
                VStack(spacing: 4) {
                    ForEach(session.zones, id: \.zone) { zone in
                        HStack {
                            Text("Z\(zone.zone)")
                                .font(.caption2.bold().monospacedDigit())
                                .foregroundStyle(AppColors.zoneColor(zone.zone))
                                .frame(width: 24, alignment: .leading)
                            Text("\(zone.durationMinutes) min")
                                .font(.caption2.monospacedDigit())
                            if let power = zone.powerTarget {
                                Spacer()
                                Text(power)
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

#Preview {
    if let session = MockData.nextSession {
        CardView {
            NextWorkoutCardView(session: session)
        }
        .padding()
    }
}
