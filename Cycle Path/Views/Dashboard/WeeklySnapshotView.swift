import SwiftUI

struct WeeklySnapshotView: View {
    let snapshots: [WeekSnapshot]

    var body: some View {
        VStack(spacing: 14) {
            ForEach(snapshots) { week in
                weekRow(week)
            }
        }
    }

    private func weekRow(_ week: WeekSnapshot) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(week.label)
                    .font(.caption.bold())
                    .frame(width: 80, alignment: .leading)

                // Mini calendar dots
                HStack(spacing: 4) {
                    ForEach(0..<7, id: \.self) { day in
                        Circle()
                            .fill(week.rideDays[day] ? AppColors.accent : Color.clear)
                            .stroke(week.rideDays[day] ? AppColors.accent : Color.secondary.opacity(0.3), lineWidth: 1)
                            .frame(width: 8, height: 8)
                    }
                }

                Spacer()

                Text("\(Int(week.actualTSS))")
                    .font(.caption.bold().monospacedDigit())

                if week.targetTSS > 0 {
                    Text("/ \(Int(week.targetTSS))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                completionBadge(week)
                    .frame(width: 36)
            }

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.secondary.opacity(0.1))
                        .frame(height: 3)

                    RoundedRectangle(cornerRadius: 2)
                        .fill(progressColor(week))
                        .frame(width: geo.size.width * min(week.completionPercent / 100, 1.0), height: 3)
                }
            }
            .frame(height: 3)
        }
    }

    @ViewBuilder
    private func completionBadge(_ week: WeekSnapshot) -> some View {
        let pct = week.completionPercent
        if pct >= 90 {
            Image(systemName: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(AppColors.accent)
        } else {
            Text("\(Int(pct))%")
                .font(.caption2.bold().monospacedDigit())
                .foregroundStyle(progressColor(week))
        }
    }

    private func progressColor(_ week: WeekSnapshot) -> Color {
        if week.completionPercent >= 90 { return AppColors.accent }
        if week.label == "This week" { return AppColors.ctlBlue }
        return .orange
    }

}

#Preview {
    CardView {
        WeeklySnapshotView(snapshots: MockData.weeklySnapshots)
    }
    .padding()
}
