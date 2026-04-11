import SwiftUI

struct ProfileView: View {
    @Environment(UserProfileStore.self) private var profile
    @Environment(StravaService.self) private var strava
    private let athlete = MockData.athlete

    @State private var showSettings = false
    @State private var isEditingProfile = false

    // Editing state
    @State private var editFTP = ""
    @State private var editWeight = ""
    @State private var editAge = 30
    @State private var editGender = "Male"
    @State private var editDays: Set<Int> = []
    @State private var editDuration = 8

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerSection

                    athleteCard

                    profileDetailsSection

                    ftpSection

                    performanceBenchmarks

                    riderTypeSection

                    settingsSection
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $isEditingProfile) {
                EditProfileSheet(
                    profile: profile,
                    ftpText: $editFTP,
                    weightText: $editWeight,
                    age: $editAge,
                    gender: $editGender,
                    selectedDays: $editDays,
                    durationWeeks: $editDuration
                )
            }
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Athlete Profile")
                .font(.title2.bold())
            Text("Your baselines, performance benchmarks, and race targets")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var athleteCard: some View {
        CardView {
            HStack(spacing: 16) {
                let initial = strava.athlete?.firstname.prefix(1) ?? athlete.firstname.prefix(1)
                Circle()
                    .fill(AppColors.accent.opacity(0.2))
                    .frame(width: 60, height: 60)
                    .overlay {
                        Text(String(initial))
                            .font(.title2.bold())
                            .foregroundStyle(AppColors.accent)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    if let stravaAthlete = strava.athlete {
                        Text("\(stravaAthlete.firstname) \(stravaAthlete.lastname)")
                            .font(.headline)
                        if let city = stravaAthlete.city, let country = stravaAthlete.country {
                            Label("\(city), \(country)", systemImage: "location")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("\(athlete.firstname) \(athlete.lastname)")
                            .font(.headline)
                    }

                    if strava.isAuthenticated {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption)
                            Text("Connected to Strava")
                                .font(.caption)
                        }
                        .foregroundStyle(AppColors.accent)
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "circle.dashed")
                                .font(.caption)
                            Text("Strava not connected")
                                .font(.caption)
                        }
                        .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
        }
    }

    // MARK: - Profile Details (editable fields summary)

    private var profileDetailsSection: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Training Profile")
                        .font(.subheadline.bold())
                    Spacer()
                    Button {
                        editFTP = "\(profile.ftp)"
                        editWeight = String(format: "%.1f", profile.weight)
                        editAge = profile.age
                        editGender = profile.gender
                        editDays = profile.trainingDays
                        editDuration = profile.planDurationWeeks
                        isEditingProfile = true
                    } label: {
                        Label("Edit", systemImage: "pencil")
                            .font(.caption.bold())
                    }
                    .tint(AppColors.accent)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    profileDetail("Gender", value: profile.gender)
                    profileDetail("Age", value: "\(profile.age)")
                    profileDetail("Training Days", value: "\(profile.trainingDays.count) days/week")
                    profileDetail("Plan Duration", value: "\(profile.planDurationWeeks) weeks")
                }

                let sortedDays = profile.trainingDays.sorted()
                let dayLabels = sortedDays.compactMap { dayNames[safe: $0] }
                HStack(spacing: 4) {
                    Text("Schedule:")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(dayLabels.joined(separator: ", "))
                        .font(.caption.bold())
                }
            }
        }
    }

    private func profileDetail(_ label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.bold())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(.tertiarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - FTP Section

    private var ftpSection: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Threshold Power")
                    .font(.subheadline.bold())

                HStack(spacing: 20) {
                    VStack(spacing: 4) {
                        Text("FTP")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text("\(profile.ftp)")
                                .font(.title.bold().monospacedDigit())
                            Text("W")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Divider().frame(height: 40)

                    VStack(spacing: 4) {
                        Text("W/kg")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(String(format: "%.2f", profile.wPerKg))
                            .font(.title.bold().monospacedDigit())
                    }

                    Divider().frame(height: 40)

                    VStack(spacing: 4) {
                        Text("Weight")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(String(format: "%.1f", profile.weight))
                                .font(.title.bold().monospacedDigit())
                            Text("kg")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                // Zone table
                Divider()

                Text("Power Zones")
                    .font(.caption.bold())

                let ftpVal = Double(profile.ftp)
                ForEach(1...5, id: \.self) { zone in
                    zoneRow(zone: zone, ftp: ftpVal)
                }
            }
        }
    }

    private func zoneRow(zone: Int, ftp: Double) -> some View {
        let bounds: [(Double, Double)] = [
            (0, 0.55), (0.55, 0.75), (0.75, 0.90), (0.90, 1.05), (1.05, 1.50)
        ]
        let (low, high) = bounds[zone - 1]
        let lowW = Int(ftp * low)
        let highW = Int(ftp * high)
        let rangeText = zone == 5 ? ">\(lowW)W" : "\(lowW)-\(highW)W"

        return HStack {
            HStack(spacing: 6) {
                Circle()
                    .fill(AppColors.zoneColor(zone))
                    .frame(width: 8, height: 8)
                Text("Z\(zone)")
                    .font(.caption.bold().monospacedDigit())
            }
            .frame(width: 50, alignment: .leading)

            Text(ZoneInfo.labels[zone] ?? "")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            Text(rangeText)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private var performanceBenchmarks: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Performance Benchmarks")
                    .font(.subheadline.bold())

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    benchmarkCard("5s Peak", watts: MockData.riderProfile.best5s, wkg: MockData.riderProfile.best5s / profile.weight)
                    benchmarkCard("1min Peak", watts: MockData.riderProfile.best1min, wkg: MockData.riderProfile.best1min / profile.weight)
                    benchmarkCard("5min Peak", watts: MockData.riderProfile.best5min, wkg: MockData.riderProfile.best5min / profile.weight)
                    benchmarkCard("20min Peak", watts: MockData.riderProfile.best20min, wkg: MockData.riderProfile.best20min / profile.weight)
                }
            }
        }
    }

    private func benchmarkCard(_ label: String, watts: Double, wkg: Double) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(Int(watts))W")
                .font(.subheadline.bold().monospacedDigit())
            Text(String(format: "%.1f W/kg", wkg))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(AppColors.accent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(.tertiarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var riderTypeSection: some View {
        CardView {
            VStack(spacing: 12) {
                Text(MockData.riderProfile.type.emoji)
                    .font(.system(size: 36))
                Text(MockData.riderProfile.type.rawValue)
                    .font(.headline)
                Text(MockData.riderProfile.type.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Divider()

                Text("All Rider Types")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                    ForEach(RiderType.allCases.filter { $0 != .unknown }, id: \.rawValue) { type in
                        VStack(spacing: 2) {
                            Text(type.emoji)
                                .font(.title3)
                            Text(type.rawValue)
                                .font(.caption2)
                        }
                        .opacity(type == MockData.riderProfile.type ? 1.0 : 0.4)
                    }
                }
            }
        }
    }

    private var settingsSection: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Settings")
                    .font(.subheadline.bold())

                NavigationLink {
                    SettingsView()
                } label: {
                    HStack {
                        Label("App Settings", systemImage: "gear")
                            .font(.subheadline)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)

                Divider()

                if strava.isAuthenticated {
                    Button(role: .destructive) {
                        strava.logout()
                    } label: {
                        HStack {
                            Label("Disconnect Strava", systemImage: "arrow.right.square")
                                .font(.subheadline)
                            Spacer()
                        }
                        .foregroundStyle(.red)
                    }
                } else {
                    Button {
                        Task {
                            await strava.startOAuth()
                            if strava.isAuthenticated, let athlete = strava.athlete {
                                profile.syncFromStrava(athlete)
                                await profile.syncActivities(strava: strava)
                            }
                        }
                    } label: {
                        HStack {
                            if strava.isAuthenticating {
                                ProgressView()
                                    .controlSize(.small)
                                Text("Connecting...")
                                    .font(.subheadline)
                            } else {
                                Label("Connect Strava", systemImage: "arrow.triangle.2.circlepath")
                                    .font(.subheadline)
                            }
                            Spacer()
                        }
                        .foregroundStyle(Color(hex: "FC4C02"))
                    }
                    .disabled(strava.isAuthenticating)

                    if let error = strava.authError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
            }
        }
    }
}

// MARK: - Edit Profile Sheet

struct EditProfileSheet: View {
    let profile: UserProfileStore
    @Binding var ftpText: String
    @Binding var weightText: String
    @Binding var age: Int
    @Binding var gender: String
    @Binding var selectedDays: Set<Int>
    @Binding var durationWeeks: Int

    @Environment(\.dismiss) private var dismiss

    private let genderOptions = ["Male", "Female", "Other"]
    private let weekOptions = Array(2...24)
    private let allDays: [(index: Int, name: String)] = [
        (1, "Mon"), (2, "Tue"), (3, "Wed"), (4, "Thu"), (5, "Fri"), (6, "Sat"), (0, "Sun")
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Power & Weight") {
                    HStack {
                        Text("FTP")
                        Spacer()
                        TextField("Watts", text: $ftpText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("W")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Weight")
                        Spacer()
                        TextField("kg", text: $weightText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("kg")
                            .foregroundStyle(.secondary)
                    }
                    if let ftp = Int(ftpText), let w = Double(weightText), w > 0 {
                        HStack {
                            Text("W/kg")
                            Spacer()
                            Text(String(format: "%.2f", Double(ftp) / w))
                                .foregroundStyle(AppColors.accent)
                                .bold()
                        }
                    }
                }

                Section("Personal") {
                    Picker("Gender", selection: $gender) {
                        ForEach(genderOptions, id: \.self) { g in
                            Text(g).tag(g)
                        }
                    }
                    HStack {
                        Text("Age")
                        Spacer()
                        Stepper("\(age)", value: $age, in: 16...80)
                    }
                }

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
                    Text("\(selectedDays.count) days selected")
                }

                Section("Plan Duration") {
                    Picker("Weeks", selection: $durationWeeks) {
                        ForEach(weekOptions, id: \.self) { w in
                            Text("\(w) weeks").tag(w)
                        }
                    }
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                        dismiss()
                    }
                    .bold()
                    .disabled(Int(ftpText) == nil || Double(weightText) == nil || selectedDays.count < 2)
                }
            }
        }
    }

    private func save() {
        guard let ftp = Int(ftpText), let weight = Double(weightText) else { return }
        profile.ftp = ftp
        profile.weight = weight
        profile.age = age
        profile.gender = gender
        profile.trainingDays = selectedDays
        profile.planDurationWeeks = durationWeeks
    }
}

#Preview {
    ProfileView()
        .environment(UserProfileStore())
        .environment(StravaService())
}
