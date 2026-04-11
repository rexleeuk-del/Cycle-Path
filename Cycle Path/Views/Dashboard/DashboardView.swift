import SwiftUI

struct DashboardView: View {
    @Environment(UserProfileStore.self) private var profile
    @Environment(StravaService.self) private var strava
    private let athlete = MockData.athlete

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerSection
                    statsRow
                    pmcSection
                    weeklySnapshotSection
                    riderProfileSection
                    nextWorkoutSection
                    glossarySection
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .task {
                // Auto-sync on first appear if connected and no data yet
                if strava.isAuthenticated && profile.pmcData.isEmpty {
                    await profile.syncActivities(strava: strava)
                }
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        let firstName = strava.athlete?.firstname ?? athlete.firstname
        let currentCTL = profile.pmcData.last?.ctl ?? MockData.currentCTL
        let currentTSB = profile.pmcData.last?.tsb ?? MockData.currentTSB

        return HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Welcome back, \(firstName)")
                    .font(.title2.bold())
                HStack(spacing: 12) {
                    Label("\(profile.ftp)W", systemImage: "bolt.fill")
                        .foregroundStyle(AppColors.accent)
                    Text("\(String(format: "%.1f", profile.wPerKg)) W/kg")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                HStack(spacing: 4) {
                    Text("Fitness")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(Int(currentCTL))")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(AppColors.ctlBlue)
                }
                HStack(spacing: 4) {
                    Text("Form")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(format: "%+.0f", currentTSB))
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(AppColors.tsbColor(currentTSB))
                }
                Text(AppColors.tsbLabel(currentTSB))
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(AppColors.tsbColor(currentTSB).opacity(0.15))
                    .foregroundStyle(AppColors.tsbColor(currentTSB))
                    .clipShape(Capsule())
            }
        }
        .padding(.top, 8)
    }

    // MARK: - Stats Row

    private var statsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                StatCard(label: "Hours", value: String(format: "%.1f", computedHoursThisMonth), unit: "h")
                StatCard(label: "Rides", value: "\(computedRidesThisMonth)", unit: "this mo")
                StatCard(label: "Weekly TSS", value: "\(Int(computedWeeklyTSS))", unit: "")
                StatCard(label: "FTP", value: "\(profile.ftp)", unit: "W")
                StatCard(label: "Total Rides", value: "\(profile.activities.isEmpty ? MockData.totalRides : profile.activities.count)", unit: "")
            }
        }
    }

    // MARK: - PMC Section

    private var pmcSection: some View {
        let data = profile.pmcData.isEmpty ? MockData.pmcData : profile.pmcData
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Performance Management")
                    .font(.headline)
                Spacer()
                if profile.isSyncing {
                    ProgressView()
                        .controlSize(.small)
                } else if strava.isAuthenticated {
                    Button {
                        Task { await profile.syncActivities(strava: strava) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption)
                    }
                    .tint(AppColors.accent)
                }
            }

            if let error = profile.syncError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            CardView {
                PMCChartView(data: data)
            }

            if let lastSync = profile.lastSyncDate {
                Text("Last synced: \(lastSync.formatted(.relative(presentation: .named)))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Weekly Snapshot

    private var weeklySnapshotSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Weekly Training")
                .font(.headline)

            CardView {
                WeeklySnapshotView(snapshots: MockData.weeklySnapshots)
            }
        }
    }

    // MARK: - Rider Profile

    private var riderProfileSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Rider Profile")
                .font(.headline)

            CardView {
                RiderProfileCardView(
                    profile: MockData.riderProfile,
                    badges: MockData.badges
                )
            }
        }
    }

    // MARK: - Next Workout

    private var nextWorkoutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Next Workout")
                .font(.headline)

            if let session = MockData.nextSession {
                CardView {
                    NextWorkoutCardView(session: session)
                }
            }
        }
    }

    // MARK: - Glossary

    private var glossarySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Metrics Glossary")
                .font(.headline)

            CardView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    GlossaryItem(term: "FTP", definition: "Functional Threshold Power — max sustainable watts for 1 hour")
                    GlossaryItem(term: "TSS", definition: "Training Stress Score — workout load relative to FTP")
                    GlossaryItem(term: "Fitness", definition: "42-day exponentially weighted moving average of training load (blue line)")
                    GlossaryItem(term: "Fatigue", definition: "7-day exponentially weighted moving average of training load (purple line)")
                    GlossaryItem(term: "Form", definition: "Fitness minus Fatigue — indicates readiness to train or race")
                    GlossaryItem(term: "W/kg", definition: "Watts per kilogram — power relative to body weight")
                }
            }
        }
    }

    // MARK: - Computed Stats

    private var computedHoursThisMonth: Double {
        guard !profile.activities.isEmpty else { return MockData.hoursThisMonth }
        let calendar = Calendar.current
        let now = Date()
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]

        return profile.activities
            .filter {
                if let d = formatter.date(from: $0.startDate) { return d >= startOfMonth }
                return false
            }
            .reduce(0.0) { $0 + Double($1.movingTime) / 3600.0 }
    }

    private var computedRidesThisMonth: Int {
        guard !profile.activities.isEmpty else { return MockData.ridesThisMonth }
        let calendar = Calendar.current
        let now = Date()
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]

        return profile.activities.filter {
            if let d = formatter.date(from: $0.startDate) { return d >= startOfMonth }
            return false
        }.count
    }

    private var computedWeeklyTSS: Double {
        guard !profile.pmcData.isEmpty else { return MockData.weeklyTSS }
        // Sum TSS from last 7 days of PMC data
        let last7 = profile.pmcData.suffix(7)
        return last7.reduce(0.0) { $0 + $1.tss }
    }
}

// MARK: - Supporting Views

struct StatCard: View {
    let label: String
    let value: String
    let unit: String

    var body: some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title3.bold().monospacedDigit())
                if !unit.isEmpty {
                    Text(unit)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(minWidth: 70)
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct GlossaryItem: View {
    let term: String
    let definition: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(term)
                .font(.caption.bold())
                .foregroundStyle(AppColors.accent)
            Text(definition)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

struct CardView<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    DashboardView()
}
