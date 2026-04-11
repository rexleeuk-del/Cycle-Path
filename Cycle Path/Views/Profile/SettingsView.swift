import SwiftUI

struct SettingsView: View {
    @AppStorage("darkMode") private var darkMode = false
    @AppStorage("units") private var useMetric = true

    var body: some View {
        List {
            Section("Appearance") {
                Toggle("Dark Mode", isOn: $darkMode)
                Toggle("Metric Units", isOn: $useMetric)
            }

            Section("Connected Accounts") {
                HStack {
                    Image(systemName: "link")
                        .foregroundStyle(AppColors.accent)
                    Text("Strava")
                    Spacer()
                    Text("Connected")
                        .font(.caption)
                        .foregroundStyle(AppColors.accent)
                }
            }

            Section("Data") {
                HStack {
                    Text("Activities Synced")
                    Spacer()
                    Text("\(MockData.totalRides)")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Current FTP")
                    Spacer()
                    Text("\(MockData.ftp)W")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Weight")
                    Spacer()
                    Text(String(format: "%.1f kg", MockData.weight))
                        .foregroundStyle(.secondary)
                }
            }

            Section("About") {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Build")
                    Spacer()
                    Text("1")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
