import SwiftUI

@Observable
class UserProfileStore {
    var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: "hasCompletedOnboarding") }
    }

    var ftp: Int {
        didSet { UserDefaults.standard.set(ftp, forKey: "userFTP") }
    }

    var weight: Double {
        didSet { UserDefaults.standard.set(weight, forKey: "userWeight") }
    }

    var age: Int {
        didSet { UserDefaults.standard.set(age, forKey: "userAge") }
    }

    var gender: String {
        didSet { UserDefaults.standard.set(gender, forKey: "userGender") }
    }

    var email: String {
        didSet { UserDefaults.standard.set(email, forKey: "userEmail") }
    }

    var trainingDays: Set<Int> {
        didSet { UserDefaults.standard.set(Array(trainingDays), forKey: "trainingDays") }
    }

    var planDurationWeeks: Int {
        didSet { UserDefaults.standard.set(planDurationWeeks, forKey: "planDurationWeeks") }
    }

    var currentPlan: TrainingPlan? {
        didSet {
            if let plan = currentPlan, let data = try? JSONEncoder().encode(plan) {
                UserDefaults.standard.set(data, forKey: "currentPlan")
            } else {
                UserDefaults.standard.removeObject(forKey: "currentPlan")
            }
        }
    }

    // Synced Strava data
    var activities: [StravaActivity] = []
    var pmcData: [PMCPoint] = []
    var isSyncing = false
    var syncError: String?
    var lastSyncDate: Date? {
        get {
            let ts = UserDefaults.standard.double(forKey: "lastSyncDate")
            return ts > 0 ? Date(timeIntervalSince1970: ts) : nil
        }
        set {
            if let date = newValue {
                UserDefaults.standard.set(date.timeIntervalSince1970, forKey: "lastSyncDate")
            }
        }
    }

    init() {
        let defaults = UserDefaults.standard
        self.hasCompletedOnboarding = defaults.bool(forKey: "hasCompletedOnboarding")
        self.ftp = defaults.object(forKey: "userFTP") as? Int ?? 200
        self.weight = defaults.object(forKey: "userWeight") as? Double ?? 72.0
        self.age = defaults.object(forKey: "userAge") as? Int ?? 30
        self.gender = defaults.string(forKey: "userGender") ?? "Male"
        self.email = defaults.string(forKey: "userEmail") ?? ""
        self.planDurationWeeks = defaults.object(forKey: "planDurationWeeks") as? Int ?? 8

        if let arr = defaults.array(forKey: "trainingDays") as? [Int] {
            self.trainingDays = Set(arr)
        } else {
            self.trainingDays = [1, 3, 5, 6]
        }

        if let data = defaults.data(forKey: "currentPlan") {
            self.currentPlan = try? JSONDecoder().decode(TrainingPlan.self, from: data)
        } else {
            self.currentPlan = nil
        }
    }

    var wPerKg: Double {
        guard weight > 0 else { return 0 }
        return Double(ftp) / weight
    }

    var projectedFTPGain: Int {
        let days = trainingDays.count
        let weeklyRate = 0.6 + Double(days) * 0.3
        let gain = Int(round(Double(planDurationWeeks) * weeklyRate))
        return min(30, gain)
    }

    /// Sync profile data from Strava athlete
    func syncFromStrava(_ athlete: StravaAthlete) {
        if let ftpVal = athlete.ftp, ftpVal > 0 {
            ftp = ftpVal
        }
        if let weightVal = athlete.weight, weightVal > 0 {
            weight = weightVal
        }
    }

    /// Fetch activities from Strava and compute analytics
    @MainActor
    func syncActivities(strava: StravaService) async {
        guard strava.isAuthenticated else { return }

        isSyncing = true
        syncError = nil

        do {
            // Fetch last 90 days of activities
            let fetchedActivities = try await strava.getActivities(days: 90)
            activities = fetchedActivities

            // Compute PMC from activities
            pmcData = buildPMCFromActivities(fetchedActivities, days: 90)

            lastSyncDate = Date()
            isSyncing = false
        } catch {
            syncError = error.localizedDescription
            isSyncing = false
        }
    }

    /// Build PMC data from real Strava activities
    private func buildPMCFromActivities(_ activities: [StravaActivity], days: Int) -> [PMCPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let startDate = calendar.date(byAdding: .day, value: -days, to: today) else { return [] }

        // Map activities to daily TSS
        var dailyTSS: [Date: Double] = [:]
        let ftpD = Double(ftp)

        for activity in activities {
            // Parse date
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            let actDate: Date
            if let d = formatter.date(from: activity.startDate) {
                actDate = calendar.startOfDay(for: d)
            } else {
                // Try without fractional seconds
                formatter.formatOptions = [.withInternetDateTime]
                guard let d = formatter.date(from: activity.startDate) else { continue }
                actDate = calendar.startOfDay(for: d)
            }

            // Estimate TSS
            let tss: Double
            if let np = activity.weightedAverageWatts, ftpD > 0 {
                let ifactor = np / ftpD
                let hours = Double(activity.movingTime) / 3600.0
                tss = hours * pow(ifactor, 2) * 100
            } else if let avg = activity.averageWatts, ftpD > 0 {
                let ifactor = avg / ftpD
                let hours = Double(activity.movingTime) / 3600.0
                tss = hours * pow(ifactor, 2) * 100
            } else {
                // No power data — rough estimate from duration
                let hours = Double(activity.movingTime) / 3600.0
                tss = hours * 50 // ~50 TSS/hour as fallback
            }

            dailyTSS[actDate, default: 0] += tss
        }

        // Build PMC using exponential moving averages
        var ctl = 0.0  // 42-day EMA (fitness)
        var atl = 0.0  // 7-day EMA (fatigue)
        var points: [PMCPoint] = []

        for dayOffset in 0...days {
            guard let date = calendar.date(byAdding: .day, value: dayOffset, to: startDate) else { continue }
            let tss = dailyTSS[date] ?? 0

            ctl = ctl + (tss - ctl) / 42.0
            atl = atl + (tss - atl) / 7.0
            let tsb = ctl - atl

            points.append(PMCPoint(date: date, ctl: ctl, atl: atl, tsb: tsb, tss: tss))
        }

        return points
    }

    func generatePlan() {
        let target = ftp + projectedFTPGain
        let sortedDays = trainingDays.sorted()
        let plan = PlanGenerator.generatePlan(
            currentFTP: ftp,
            targetFTP: target,
            weight: weight,
            durationWeeks: planDurationWeeks,
            trainingDayIndices: sortedDays
        )
        currentPlan = plan
    }
}
