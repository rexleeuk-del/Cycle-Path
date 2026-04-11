import SwiftUI

struct PlanView: View {
    @Environment(UserProfileStore.self) private var profile
    @State private var showBuilder = false
    @State private var expandedWeek: Int? = 1

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerSection

                    if let plan = profile.currentPlan {
                        planDisplay(plan)
                    } else {
                        emptyState
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Training Plan")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showBuilder) {
                PlanBuilderSheet(profile: profile) { plan in
                    profile.currentPlan = plan
                    expandedWeek = 1
                    showBuilder = false
                }
            }
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Training Plan")
                .font(.title2.bold())
            Text("Rule-based plans built around your FTP goal")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        CardView {
            VStack(spacing: 16) {
                Image(systemName: "figure.outdoor.cycle")
                    .font(.system(size: 48))
                    .foregroundStyle(AppColors.accent.opacity(0.6))

                Text("No Training Plan")
                    .font(.headline)

                Text("Create a personalised plan based on your current FTP, target FTP, available training days, and plan duration.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button {
                    showBuilder = true
                } label: {
                    Label("Build Plan", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.accent)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Plan Display

    @ViewBuilder
    private func planDisplay(_ plan: TrainingPlan) -> some View {
        // Goal card
        planGoalCard(plan)

        // Summary stats
        planSummary(plan)

        // New plan button
        Button {
            showBuilder = true
        } label: {
            Label("Build New Plan", systemImage: "arrow.clockwise")
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
        }
        .buttonStyle(.bordered)
        .tint(AppColors.accent)

        // Weeks
        ForEach(plan.weeks) { week in
            weekSection(week)
        }

        // Coaching principles
        coachingPrinciples
    }

    private func planGoalCard(_ plan: TrainingPlan) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "target")
                        .foregroundStyle(AppColors.accent)
                    Text("Goal")
                        .font(.subheadline.bold())
                }
                Text(plan.goal)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 16) {
                    Label("\(plan.durationWeeks) weeks", systemImage: "calendar")
                    Label("Starts \(plan.startDate)", systemImage: "play.fill")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }

    private func planSummary(_ plan: TrainingPlan) -> some View {
        let totalSessions = plan.weeks.flatMap(\.sessions).count
        let totalTSS = plan.weeks.reduce(0.0) { $0 + $1.totalTSS }
        let phases = plan.weeks.map(\.phase)
        let baseCount = phases.filter { $0 == .base }.count
        let buildCount = phases.filter { $0 == .build }.count
        let peakCount = phases.filter { $0 == .peak }.count
        let recoveryCount = phases.filter { $0 == .recovery }.count

        return CardView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Plan Summary")
                    .font(.subheadline.bold())

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    summaryItem("Total Sessions", value: "\(totalSessions)")
                    summaryItem("Total TSS", value: "\(Int(totalTSS))")
                    summaryItem("Avg Weekly TSS", value: "\(Int(totalTSS / Double(plan.durationWeeks)))")
                    summaryItem("Sessions/Week", value: "\(totalSessions / plan.durationWeeks)")
                }

                Divider()

                Text("Phase Breakdown")
                    .font(.caption.bold())

                HStack(spacing: 0) {
                    if baseCount > 0 { phaseBar("Base", count: baseCount, total: plan.durationWeeks, color: AppColors.zone2) }
                    if buildCount > 0 { phaseBar("Build", count: buildCount, total: plan.durationWeeks, color: AppColors.zone4) }
                    if peakCount > 0 { phaseBar("Peak", count: peakCount, total: plan.durationWeeks, color: AppColors.zone5) }
                    if recoveryCount > 0 { phaseBar("Recovery", count: recoveryCount, total: plan.durationWeeks, color: AppColors.zone1) }
                }
                .clipShape(Capsule())
                .frame(height: 8)

                HStack(spacing: 12) {
                    if baseCount > 0 { phaseLegend("Base \(baseCount)w", color: AppColors.zone2) }
                    if buildCount > 0 { phaseLegend("Build \(buildCount)w", color: AppColors.zone4) }
                    if peakCount > 0 { phaseLegend("Peak \(peakCount)w", color: AppColors.zone5) }
                    if recoveryCount > 0 { phaseLegend("Recovery \(recoveryCount)w", color: AppColors.zone1) }
                }
            }
        }
    }

    private func summaryItem(_ label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.bold().monospacedDigit())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(Color(.tertiarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func phaseBar(_ label: String, count: Int, total: Int, color: Color) -> some View {
        GeometryReader { geo in
            color.frame(width: geo.size.width * Double(count) / Double(total))
        }
    }

    private func phaseLegend(_ text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text).font(.caption2).foregroundStyle(.secondary)
        }
    }

    // MARK: - Week Section

    private func weekSection(_ week: TrainingWeek) -> some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    expandedWeek = expandedWeek == week.weekNumber ? nil : week.weekNumber
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Week \(week.weekNumber)")
                            .font(.subheadline.bold())
                        Text(week.phase.rawValue.capitalized)
                            .font(.caption)
                            .foregroundStyle(phaseColor(week.phase))
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("TSS \(Int(week.totalTSS))")
                            .font(.caption.bold().monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text("\(week.sessions.count) sessions")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Image(systemName: expandedWeek == week.weekNumber ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)

            if expandedWeek == week.weekNumber {
                VStack(spacing: 8) {
                    ForEach(week.sessions) { session in
                        sessionRow(session)
                    }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 8)
            }
        }
    }

    private func sessionRow(_ session: TrainingSession) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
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

                    if session.durationMinutes > 0 {
                        Text("\(session.durationMinutes) min")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }

                Text(session.name)
                    .font(.subheadline.bold())

                Text(session.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if session.targetTSS > 0 {
                    Label("TSS \(Int(session.targetTSS))", systemImage: "flame")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                // Zone breakdown bar
                if !session.zones.isEmpty && session.durationMinutes > 0 {
                    Divider()

                    GeometryReader { geo in
                        HStack(spacing: 0) {
                            ForEach(Array(session.zones.enumerated()), id: \.offset) { _, zone in
                                let fraction = Double(zone.durationMinutes) / Double(session.durationMinutes)
                                AppColors.zoneColor(zone.zone)
                                    .frame(width: max(geo.size.width * fraction, 2))
                            }
                        }
                        .clipShape(Capsule())
                    }
                    .frame(height: 6)

                    // Zone detail
                    VStack(spacing: 3) {
                        ForEach(Array(session.zones.enumerated()), id: \.offset) { _, zone in
                            HStack {
                                Text("Z\(zone.zone)")
                                    .font(.caption2.bold().monospacedDigit())
                                    .foregroundStyle(AppColors.zoneColor(zone.zone))
                                    .frame(width: 24, alignment: .leading)
                                Text("\(zone.durationMinutes)min")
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

    private var coachingPrinciples: some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                Label("Coaching Principles", systemImage: "lightbulb.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(AppColors.accent)

                VStack(alignment: .leading, spacing: 6) {
                    principle("80% easy, 20% hard")
                    principle("Consistency beats intensity")
                    principle("Adapt if fatigued — skip intensity before volume")
                    principle("Fuel hard sessions — don't train fasted above Z2")
                    principle("Sleep is training — 8 hours accelerates adaptation")
                }
            }
        }
    }

    private func principle(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(AppColors.accent)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func phaseColor(_ phase: TrainingPhase) -> Color {
        switch phase {
        case .base: return AppColors.zone2
        case .build: return AppColors.zone4
        case .peak: return AppColors.zone5
        case .recovery: return AppColors.zone1
        }
    }
}

// MARK: - Plan Builder Sheet

struct PlanBuilderSheet: View {
    let profile: UserProfileStore
    let onGenerate: (TrainingPlan) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var currentFTP: String = ""
    @State private var weight: String = ""
    @State private var durationWeeks: Int = 8
    @State private var selectedDays: Set<Int> = []

    init(profile: UserProfileStore, onGenerate: @escaping (TrainingPlan) -> Void) {
        self.profile = profile
        self.onGenerate = onGenerate
        _currentFTP = State(initialValue: "\(profile.ftp)")
        _weight = State(initialValue: "\(profile.weight)")
        _durationWeeks = State(initialValue: profile.planDurationWeeks)
        _selectedDays = State(initialValue: profile.trainingDays)
    }

    private let allDays: [(index: Int, name: String)] = [
        (1, "Mon"), (2, "Tue"), (3, "Wed"), (4, "Thu"), (5, "Fri"), (6, "Sat"), (0, "Sun")
    ]

    private let weekOptions = Array(2...24)

    var body: some View {
        NavigationStack {
            Form {
                // FTP Section
                Section {
                    HStack {
                        Text("Current FTP")
                        Spacer()
                        TextField("Watts", text: $currentFTP)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("W")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Weight")
                        Spacer()
                        TextField("kg", text: $weight)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("kg")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Your Numbers")
                } footer: {
                    if let ftp = Int(currentFTP), let w = Double(weight), w > 0 {
                        let wkg = Double(ftp) / w
                        let gain = projectedFTPGain
                        let projectedWkg = Double(ftp + gain) / w
                        Text("Current: \(String(format: "%.2f", wkg)) W/kg · Projected: \(String(format: "%.2f", projectedWkg)) W/kg (+\(gain)W over \(durationWeeks) weeks)")
                    }
                }

                // Duration
                Section("Plan Duration") {
                    Picker("Weeks", selection: $durationWeeks) {
                        ForEach(weekOptions, id: \.self) { w in
                            Text("\(w) weeks").tag(w)
                        }
                    }

                    if durationWeeks <= 4 {
                        Label("Short plan — will focus on build phase only", systemImage: "info.circle")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if durationWeeks >= 8 {
                        Label("Includes base, build, and peak phases with recovery weeks", systemImage: "info.circle")
                            .font(.caption)
                            .foregroundStyle(AppColors.accent)
                    }
                }

                // Training Days
                Section {
                    ForEach(allDays, id: \.index) { day in
                        Button {
                            if selectedDays.contains(day.index) {
                                selectedDays.remove(day.index)
                            } else {
                                selectedDays.insert(day.index)
                            }
                        } label: {
                            HStack {
                                Text(day.name)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if selectedDays.contains(day.index) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(AppColors.accent)
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Training Days")
                } footer: {
                    Text("\(selectedDays.count) days selected · ~\(String(format: "%.1f", Double(selectedDays.count) * 1.5)) hours/week estimated")
                }

                // Preview section
                Section {
                    previewSection
                }

                // Generate button
                Section {
                    Button {
                        generatePlan()
                    } label: {
                        HStack {
                            Spacer()
                            Label("Generate Plan", systemImage: "bolt.fill")
                                .font(.headline)
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                    .disabled(selectedDays.count < 2 || Int(currentFTP) == nil)
                    .listRowBackground(selectedDays.count >= 2 ? AppColors.accent : Color.gray)
                    .foregroundStyle(.white)
                }
            }
            .navigationTitle("Build Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var previewSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Plan Preview")
                .font(.subheadline.bold())

            let sortedDays = selectedDays.sorted()
            let dayLabels = sortedDays.compactMap { idx in dayNames[safe: idx] }

            HStack(spacing: 4) {
                ForEach(allDays, id: \.index) { day in
                    Text(String(day.name.prefix(1)))
                        .font(.caption2.bold().monospacedDigit())
                        .frame(width: 28, height: 28)
                        .background(selectedDays.contains(day.index) ? AppColors.accent : Color(.tertiarySystemGroupedBackground))
                        .foregroundStyle(selectedDays.contains(day.index) ? .white : .secondary)
                        .clipShape(Circle())
                }
            }

            Text("Training on: \(dayLabels.joined(separator: ", "))")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let ftp = Int(currentFTP) {
                let gain = projectedFTPGain
                HStack(spacing: 4) {
                    Text("Projected FTP:")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(ftp)W → \(ftp + gain)W (+\(gain)W)")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(AppColors.accent)
                }
            }

            if durationWeeks >= 8 {
                let baseW = max(2, Int(round(Double(durationWeeks) * 0.3)))
                let buildW = durationWeeks - baseW - (durationWeeks >= 10 ? 2 : 0) - durationWeeks / 4
                Text("Phases: ~\(baseW)w base → ~\(max(1, buildW))w build → peak")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// Projected FTP gain based on plan duration and training days
    /// ~1.5W/week for shorter plans, tapering for longer ones
    private var projectedFTPGain: Int {
        let weeks = durationWeeks
        let days = selectedDays.count
        // More days/week = higher weekly gain rate: 2 days ~1W/wk, 4 days ~1.8W/wk, 6 days ~2.2W/wk
        let weeklyRate = 0.6 + Double(days) * 0.3
        let gain = Int(round(Double(weeks) * weeklyRate))
        return min(30, gain)
    }

    private func generatePlan() {
        guard let ftp = Int(currentFTP),
              let w = Double(weight),
              selectedDays.count >= 2 else { return }

        // Save updated values back to profile
        profile.ftp = ftp
        profile.weight = w
        profile.trainingDays = selectedDays
        profile.planDurationWeeks = durationWeeks

        let target = ftp + projectedFTPGain
        let sortedDays = selectedDays.sorted()
        let plan = PlanGenerator.generatePlan(
            currentFTP: ftp,
            targetFTP: target,
            weight: w,
            durationWeeks: durationWeeks,
            trainingDayIndices: sortedDays
        )
        onGenerate(plan)
    }
}

#Preview {
    PlanView()
}
