import SwiftUI

struct OnboardingView: View {
    @Environment(UserProfileStore.self) private var profile
    @Environment(StravaService.self) private var strava
    @State private var step = 0
    @State private var ftpText = "200"
    @State private var weightText = "72"
    @State private var age = 30
    @State private var gender = "Male"
    @State private var selectedDays: Set<Int> = [1, 3, 5, 6]
    @State private var durationWeeks = 8

    // Sign up state
    @State private var email = ""
    @State private var password = ""
    @State private var isConnectingStrava = false

    private let totalSteps = 5
    private let genderOptions = ["Male", "Female", "Other"]
    private let weekOptions = Array(2...24)
    private let allDays: [(index: Int, name: String)] = [
        (1, "Mon"), (2, "Tue"), (3, "Wed"), (4, "Thu"), (5, "Fri"), (6, "Sat"), (0, "Sun")
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Progress bar
            progressBar
                .padding(.horizontal, 24)
                .padding(.top, 16)

            // Content
            TabView(selection: $step) {
                welcomeStep.tag(0)
                bodyStep.tag(1)
                daysStep.tag(2)
                durationStep.tag(3)
                signUpStep.tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut(duration: 0.3), value: step)

            // Navigation buttons
            navigationButtons
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
    }

    // MARK: - Progress Bar

    private var progressBar: some View {
        HStack(spacing: 6) {
            ForEach(0..<totalSteps, id: \.self) { i in
                Capsule()
                    .fill(i <= step ? AppColors.accent : Color.secondary.opacity(0.2))
                    .frame(height: 4)
            }
        }
    }

    // MARK: - Step 1: Welcome + FTP

    private var welcomeStep: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer().frame(height: 40)

                Image(systemName: "figure.outdoor.cycle")
                    .font(.system(size: 64))
                    .foregroundStyle(AppColors.accent)

                VStack(spacing: 8) {
                    Text("Welcome to Cycle Path")
                        .font(.title.bold())
                    Text("Let's set up your profile to create a personalised training plan.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("What is your current FTP?")
                        .font(.headline)

                    HStack {
                        TextField("Watts", text: $ftpText)
                            .keyboardType(.numberPad)
                            .font(.title2.bold().monospacedDigit())
                            .multilineTextAlignment(.center)
                            .padding()
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                        Text("W")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }

                    Text("FTP (Functional Threshold Power) is the maximum power you can sustain for one hour. If you're unsure, 200W is a good starting point.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 8)

                Spacer()
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Step 2: Body (weight, gender, age)

    private var bodyStep: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer().frame(height: 40)

                Image(systemName: "person.text.rectangle")
                    .font(.system(size: 48))
                    .foregroundStyle(AppColors.accent)

                Text("About You")
                    .font(.title2.bold())

                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Weight")
                            .font(.subheadline.bold())
                        HStack {
                            TextField("kg", text: $weightText)
                                .keyboardType(.decimalPad)
                                .font(.title3.bold().monospacedDigit())
                                .multilineTextAlignment(.center)
                                .padding()
                                .background(Color(.secondarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            Text("kg")
                                .foregroundStyle(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Gender")
                            .font(.subheadline.bold())
                        Picker("Gender", selection: $gender) {
                            ForEach(genderOptions, id: \.self) { g in
                                Text(g).tag(g)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Age")
                            .font(.subheadline.bold())
                        HStack {
                            Text("\(age)")
                                .font(.title3.bold().monospacedDigit())
                                .frame(width: 48)
                            Slider(value: Binding(
                                get: { Double(age) },
                                set: { age = Int($0) }
                            ), in: 16...80, step: 1)
                            .tint(AppColors.accent)
                        }
                    }

                    if let ftp = Int(ftpText), let w = Double(weightText), w > 0 {
                        HStack {
                            Text("W/kg:")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(String(format: "%.2f", Double(ftp) / w))
                                .font(.caption.bold().monospacedDigit())
                                .foregroundStyle(AppColors.accent)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 8)

                Spacer()
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Step 3: Training Days

    private var daysStep: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer().frame(height: 40)

                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 48))
                    .foregroundStyle(AppColors.accent)

                VStack(spacing: 8) {
                    Text("Training Days")
                        .font(.title2.bold())
                    Text("Which days do you want to train?")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 8) {
                    ForEach(allDays, id: \.index) { day in
                        Button {
                            if selectedDays.contains(day.index) {
                                selectedDays.remove(day.index)
                            } else {
                                selectedDays.insert(day.index)
                            }
                        } label: {
                            VStack(spacing: 4) {
                                Text(day.name)
                                    .font(.caption.bold())
                                Image(systemName: selectedDays.contains(day.index) ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(selectedDays.contains(day.index) ? AppColors.accent.opacity(0.15) : Color(.secondarySystemGroupedBackground))
                            .foregroundStyle(selectedDays.contains(day.index) ? AppColors.accent : .secondary)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                .padding(.horizontal, 8)

                Text("\(selectedDays.count) days selected · ~\(String(format: "%.1f", Double(selectedDays.count) * 1.5)) hours/week")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if selectedDays.count < 2 {
                    Label("Select at least 2 training days", systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }

                Spacer()
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Step 4: Plan Duration + Summary

    private var durationStep: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer().frame(height: 40)

                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 48))
                    .foregroundStyle(AppColors.accent)

                VStack(spacing: 8) {
                    Text("Plan Duration")
                        .font(.title2.bold())
                    Text("How long do you want your training plan?")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Picker("Weeks", selection: $durationWeeks) {
                    ForEach(weekOptions, id: \.self) { w in
                        Text("\(w) weeks").tag(w)
                    }
                }
                .pickerStyle(.wheel)
                .frame(height: 120)

                if durationWeeks <= 4 {
                    Label("Short plan — focuses on build phase", systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if durationWeeks >= 8 {
                    Label("Includes base, build, and peak phases", systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(AppColors.accent)
                }

                summaryCard
                    .padding(.horizontal, 8)

                Spacer()
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Step 5: Sign Up / Connect Strava

    private var signUpStep: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer().frame(height: 40)

                Image(systemName: "person.badge.plus")
                    .font(.system(size: 48))
                    .foregroundStyle(AppColors.accent)

                VStack(spacing: 8) {
                    Text("Create Your Account")
                        .font(.title2.bold())
                    Text("Sign up to save your data and sync across devices, or connect with Strava to import your rides.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                // Strava connect button
                Button {
                    connectWithStrava()
                } label: {
                    HStack(spacing: 10) {
                        if strava.isAuthenticating {
                            ProgressView()
                                .tint(.white)
                        } else if strava.isAuthenticated {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3.bold())
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.title3.bold())
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(strava.isAuthenticated ? "Connected to Strava" : "Connect with Strava")
                                .font(.headline)
                            if let name = strava.athlete {
                                Text("\(name.firstname) \(name.lastname)")
                                    .font(.caption)
                                    .opacity(0.8)
                            } else {
                                Text("Import your rides and power data")
                                    .font(.caption)
                                    .opacity(0.8)
                            }
                        }
                        Spacer()
                        if !strava.isAuthenticated && !strava.isAuthenticating {
                            Image(systemName: "chevron.right")
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(strava.isAuthenticated ? AppColors.accent : Color(hex: "FC4C02"))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(strava.isAuthenticating || strava.isAuthenticated)
                .padding(.horizontal, 8)

                if let error = strava.authError {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal, 8)
                }

                if strava.isAuthenticated {
                    Button {
                        completeOnboarding()
                    } label: {
                        Text("Continue")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.accent)
                    .padding(.horizontal, 8)
                }

                dividerWithText("or")
                    .padding(.horizontal, 8)

                // Email sign up
                VStack(spacing: 12) {
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    SecureField("Password", text: $password)
                        .textContentType(.newPassword)
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    Button {
                        signUpWithEmail()
                    } label: {
                        Text("Sign Up with Email")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.accent)
                    .disabled(email.isEmpty || password.count < 6)
                }
                .padding(.horizontal, 8)

                dividerWithText("or")
                    .padding(.horizontal, 8)

                // Skip for now
                Button {
                    completeOnboarding()
                } label: {
                    Text("Skip for now")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .underline()
                }

                Text("You can always connect Strava or create an account later in Settings.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)

                Spacer()
            }
            .padding(.horizontal)
        }
    }

    private func dividerWithText(_ text: String) -> some View {
        HStack {
            Rectangle()
                .fill(Color.secondary.opacity(0.3))
                .frame(height: 1)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
            Rectangle()
                .fill(Color.secondary.opacity(0.3))
                .frame(height: 1)
        }
    }

    // MARK: - Summary Card

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your Plan Summary")
                .font(.subheadline.bold())

            Divider()

            summaryRow("FTP", value: "\(ftpText)W")

            if let w = Double(weightText), w > 0, let ftp = Int(ftpText) {
                summaryRow("W/kg", value: String(format: "%.2f", Double(ftp) / w))
            }

            summaryRow("Weight", value: "\(weightText)kg")
            summaryRow("Gender", value: gender)
            summaryRow("Age", value: "\(age)")

            let sortedDays = selectedDays.sorted()
            let dayLabels = sortedDays.compactMap { idx in dayNames[safe: idx] }
            summaryRow("Training Days", value: dayLabels.joined(separator: ", "))

            summaryRow("Duration", value: "\(durationWeeks) weeks")

            if let ftp = Int(ftpText) {
                let days = selectedDays.count
                let weeklyRate = 0.6 + Double(days) * 0.3
                let gain = min(30, Int(round(Double(durationWeeks) * weeklyRate)))
                Divider()
                HStack {
                    Text("Projected FTP")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(ftp)W → \(ftp + gain)W (+\(gain)W)")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(AppColors.accent)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func summaryRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.caption.bold())
        }
    }

    // MARK: - Navigation Buttons

    private var navigationButtons: some View {
        Group {
            if step < totalSteps - 1 {
                // Steps 0-3: Back + Next
                HStack(spacing: 16) {
                    if step > 0 {
                        Button {
                            withAnimation { step -= 1 }
                        } label: {
                            Text("Back")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.bordered)
                        .tint(.secondary)
                    }

                    Button {
                        withAnimation { step += 1 }
                    } label: {
                        Text("Next")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.accent)
                    .disabled(!canProceed)
                }
            } else {
                // Step 4 (sign up): just a Back button, actions are inline
                HStack {
                    Button {
                        withAnimation { step -= 1 }
                    } label: {
                        Text("Back")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.bordered)
                    .tint(.secondary)
                }
            }
        }
    }

    private var canProceed: Bool {
        switch step {
        case 0: return Int(ftpText) != nil && (Int(ftpText) ?? 0) > 0
        case 1: return Double(weightText) != nil && (Double(weightText) ?? 0) > 0
        case 2: return selectedDays.count >= 2
        case 3: return true
        default: return true
        }
    }

    // MARK: - Actions

    private func connectWithStrava() {
        Task {
            await strava.startOAuth()
            if strava.isAuthenticated, let athlete = strava.athlete {
                // Update local text fields for the summary card
                if let ftp = athlete.ftp, ftp > 0 {
                    ftpText = "\(ftp)"
                }
                if let weight = athlete.weight, weight > 0 {
                    weightText = String(format: "%.1f", weight)
                }
                // Sync profile and activities
                profile.syncFromStrava(athlete)
                await profile.syncActivities(strava: strava)
            }
        }
    }

    private func signUpWithEmail() {
        // TODO: Implement email sign up with backend
        // For now, save profile and complete onboarding
        profile.email = email
        completeOnboarding()
    }

    private func completeOnboarding() {
        guard let ftp = Int(ftpText), let weight = Double(weightText) else { return }

        profile.ftp = ftp
        profile.weight = weight
        profile.age = age
        profile.gender = gender
        profile.trainingDays = selectedDays
        profile.planDurationWeeks = durationWeeks
        profile.generatePlan()
        profile.hasCompletedOnboarding = true
    }
}

#Preview {
    OnboardingView()
        .environment(UserProfileStore())
        .environment(StravaService())
}
