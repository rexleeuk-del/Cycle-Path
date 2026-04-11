import SwiftUI

struct RiderProfileCardView: View {
    let profile: RiderProfile
    let badges: [Badge]

    @State private var showAllBadges = false

    private var earnedBadges: [Badge] { badges.filter { $0.isEarned } }
    private var lockedBadges: [Badge] { badges.filter { !$0.isEarned } }

    var body: some View {
        VStack(spacing: 16) {
            // Rider Type
            VStack(spacing: 6) {
                Text(profile.type.emoji)
                    .font(.system(size: 40))
                Text(profile.type.rawValue)
                    .font(.title3.bold())
                Text(profile.type.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Divider()

            // Best Powers
            VStack(alignment: .leading, spacing: 8) {
                Text("Best Powers")
                    .font(.subheadline.bold())

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    powerMetric("5s", watts: profile.best5s)
                    powerMetric("1min", watts: profile.best1min)
                    powerMetric("5min", watts: profile.best5min)
                    powerMetric("20min", watts: profile.best20min)
                }
            }

            Divider()

            // Badges
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Badges")
                        .font(.subheadline.bold())
                    Spacer()
                    Text("\(earnedBadges.count)/\(badges.count)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                let displayedEarned = showAllBadges ? earnedBadges : Array(earnedBadges.prefix(8))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                    ForEach(displayedEarned) { badge in
                        badgeView(badge, earned: true)
                    }
                }

                if earnedBadges.count > 8 && !showAllBadges {
                    Button("Show all") { showAllBadges = true }
                        .font(.caption)
                        .foregroundStyle(AppColors.accent)
                }

                if !lockedBadges.isEmpty {
                    Text("Next to unlock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                        ForEach(lockedBadges.prefix(4)) { badge in
                            badgeView(badge, earned: false)
                        }
                    }
                }
            }
        }
    }

    private func powerMetric(_ label: String, watts: Double) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(Int(watts))W")
                .font(.subheadline.bold().monospacedDigit())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(Color(.tertiarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func badgeView(_ badge: Badge, earned: Bool) -> some View {
        VStack(spacing: 2) {
            Text(badge.icon)
                .font(.title3)
            Text(badge.name)
                .font(.system(size: 8))
                .lineLimit(1)
            Text(badge.tier.rawValue.capitalized)
                .font(.system(size: 7))
                .foregroundStyle(AppColors.badgeColor(badge.tier))
        }
        .opacity(earned ? 1.0 : 0.35)
    }
}

#Preview {
    CardView {
        RiderProfileCardView(
            profile: MockData.riderProfile,
            badges: MockData.badges
        )
    }
    .padding()
}
