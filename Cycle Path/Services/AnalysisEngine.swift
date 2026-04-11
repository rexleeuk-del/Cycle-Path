import Foundation

// MARK: - Power Zone Analysis Engine
// Ported from web app's lib/analysis.ts

struct AnalysisEngine {

    // Zone boundaries as fraction of FTP
    static let zoneBounds: [(lower: Double, upper: Double)] = [
        (0.00, 0.55),  // Z1: Active Recovery
        (0.55, 0.75),  // Z2: Endurance
        (0.75, 0.90),  // Z3: Tempo
        (0.90, 1.05),  // Z4: Threshold
        (1.05, 99.0),  // Z5: VO2max+
    ]

    /// Returns zone 1-5 for a given wattage
    static func getZone(watts: Double, ftp: Double) -> Int {
        let ratio = watts / ftp
        for (i, bound) in zoneBounds.enumerated() {
            if ratio >= bound.lower && ratio < bound.upper {
                return i + 1
            }
        }
        return 5
    }

    /// Returns watt range string for a zone
    static func zoneWatts(zone: Int, ftp: Double) -> String {
        guard zone >= 1 && zone <= 5 else { return "" }
        let bound = zoneBounds[zone - 1]
        let low = Int(ftp * bound.lower)
        let high = Int(ftp * bound.upper)
        return zone == 5 ? ">\(low)W" : "\(low)-\(high)W"
    }

    // MARK: - Normalized Power

    /// 30-second rolling average raised to 4th power, averaged, then 4th root
    static func calculateNormalizedPower(watts: [Double]) -> Double {
        guard watts.count >= 30 else { return 0 }

        let windowSize = 30
        var rollingAvgs: [Double] = []

        for i in 0...(watts.count - windowSize) {
            let window = watts[i..<(i + windowSize)]
            let avg = window.reduce(0, +) / Double(windowSize)
            rollingAvgs.append(avg)
        }

        let fourthPowerAvg = rollingAvgs.reduce(0.0) { $0 + pow($1, 4) } / Double(rollingAvgs.count)
        return pow(fourthPowerAvg, 0.25)
    }

    /// Intensity Factor = NP / FTP
    static func calculateIF(normalizedPower: Double, ftp: Double) -> Double {
        guard ftp > 0 else { return 0 }
        return normalizedPower / ftp
    }

    /// TSS = (duration_s * NP * IF) / (FTP * 3600) * 100
    static func calculateTSS(durationSeconds: Int, normalizedPower: Double, ftp: Double) -> Double {
        guard ftp > 0 else { return 0 }
        let intensityFactor = calculateIF(normalizedPower: normalizedPower, ftp: ftp)
        return (Double(durationSeconds) * normalizedPower * intensityFactor) / (ftp * 3600) * 100
    }

    /// Estimate TSS when no power stream is available
    static func estimateTSSFromActivity(_ activity: StravaActivity, ftp: Double) -> Double {
        if let np = activity.weightedAverageWatts, np > 0, ftp > 0 {
            return calculateTSS(durationSeconds: activity.movingTime, normalizedPower: np, ftp: ftp)
        }
        if let sufferScore = activity.sufferScore, sufferScore > 0 {
            return Double(sufferScore) * 1.2
        }
        // Rough estimate from duration
        return Double(activity.movingTime) / 3600 * 50
    }

    // MARK: - Zone Distribution

    /// Calculate percentage of time in each zone
    static func calculateZoneDistribution(watts: [Double], ftp: Double) -> ZoneDistribution {
        guard !watts.isEmpty, ftp > 0 else { return .zero }

        var counts: [Int: Int] = [1: 0, 2: 0, 3: 0, 4: 0, 5: 0]
        for w in watts {
            let zone = getZone(watts: w, ftp: ftp)
            counts[zone, default: 0] += 1
        }

        let total = Double(watts.count)
        return ZoneDistribution(
            z1: (Double(counts[1] ?? 0) / total) * 100,
            z2: (Double(counts[2] ?? 0) / total) * 100,
            z3: (Double(counts[3] ?? 0) / total) * 100,
            z4: (Double(counts[4] ?? 0) / total) * 100,
            z5: (Double(counts[5] ?? 0) / total) * 100
        )
    }

    // MARK: - Power Curve

    /// Best power for various durations from a watt stream
    static func calculatePowerCurve(watts: [Double]) -> [PowerCurvePoint] {
        let durations = [5, 15, 30, 60, 120, 300, 600, 1200, 1800, 3600, 5400]
        var curve: [PowerCurvePoint] = []

        for duration in durations {
            guard watts.count >= duration else { continue }
            var bestAvg: Double = 0
            var windowSum = watts[0..<duration].reduce(0, +)
            bestAvg = windowSum / Double(duration)

            for i in 1...(watts.count - duration) {
                windowSum += watts[i + duration - 1] - watts[i - 1]
                let avg = windowSum / Double(duration)
                if avg > bestAvg { bestAvg = avg }
            }

            curve.append(PowerCurvePoint(
                seconds: duration,
                watts: bestAvg,
                label: durationLabel(duration)
            ))
        }
        return curve
    }

    // MARK: - PMC (Performance Management Chart)

    /// Build PMC from daily TSS values over N days
    static func buildPMC(dailyTSS: [(date: Date, tss: Double)], initialCTL: Double = 0, initialATL: Double = 0) -> [PMCPoint] {
        let ctlK = 1 - exp(-1.0 / 42.0)
        let atlK = 1 - exp(-1.0 / 7.0)

        var ctl = initialCTL
        var atl = initialATL
        var points: [PMCPoint] = []

        for day in dailyTSS {
            ctl = ctl + ctlK * (day.tss - ctl)
            atl = atl + atlK * (day.tss - atl)
            let tsb = ctl - atl
            points.append(PMCPoint(date: day.date, ctl: ctl, atl: atl, tsb: tsb, tss: day.tss))
        }

        return points
    }

    // MARK: - Rider Profile

    /// Derive rider type from power-to-weight at key durations
    static func buildRiderProfile(best5s: Double, best1min: Double, best5min: Double, best20min: Double, weight: Double) -> RiderProfile {
        guard weight > 0 else {
            return RiderProfile(type: .unknown, best5s: best5s, best1min: best1min, best5min: best5min, best20min: best20min)
        }

        let wkg5s = best5s / weight
        let wkg1min = best1min / weight
        let wkg5min = best5min / weight
        let ftpEstimate = best20min * 0.95
        let ftpWkg = ftpEstimate / weight

        let type = deriveRiderType(wkg5s: wkg5s, wkg1min: wkg1min, wkg5min: wkg5min, ftpWkg: ftpWkg)

        return RiderProfile(type: type, best5s: best5s, best1min: best1min, best5min: best5min, best20min: best20min)
    }

    private static func deriveRiderType(wkg5s: Double, wkg1min: Double, wkg5min: Double, ftpWkg: Double) -> RiderType {
        // Sprinter: explosive short power
        if wkg5s > 12 && wkg1min > 7 {
            return .sprinter
        }
        // Climber: high sustained power-to-weight
        if ftpWkg > 3.5 && wkg5min > 4.5 && (wkg5min / wkg5s) > 0.45 {
            return .climber
        }
        // TT Specialist: strong threshold
        if ftpWkg > 3.8 && wkg5s < 14 {
            return .ttSpecialist
        }
        // Diesel Climber: steady but not explosive
        if ftpWkg > 3.5 && wkg5s < 12 {
            return .dieselClimber
        }
        // Puncheur: good 1-min power relative to sprint
        if wkg1min > 7 && wkg5s < 14 {
            return .puncheur
        }
        // All-Rounder
        if ftpWkg > 2.5 {
            return .allRounder
        }

        return .unknown
    }

    // MARK: - Weakness Analysis

    static func analyseWeaknesses(activities: [StravaActivity], ftp: Double) -> [Weakness] {
        var weaknesses: [Weakness] = []

        guard !activities.isEmpty else { return weaknesses }

        // Check average cadence
        let cadences = activities.compactMap { $0.averageCadence }
        if !cadences.isEmpty {
            let avgCadence = cadences.reduce(0, +) / Double(cadences.count)
            if avgCadence < 82 {
                weaknesses.append(Weakness(
                    area: "Cadence",
                    detail: String(format: "Average cadence %.0f rpm — below optimal 82-88 rpm range", avgCadence),
                    severity: .low,
                    metricValue: avgCadence
                ))
            }
        }

        // Check weekly volume
        let totalHours = activities.reduce(0.0) { $0 + Double($1.movingTime) / 3600 }
        let weeks = max(1, Double(activities.count) / 4)
        let weeklyHours = totalHours / weeks
        if weeklyHours < 5 {
            weaknesses.append(Weakness(
                area: "Aerobic Base",
                detail: String(format: "Averaging %.1f hrs/week — below recommended 5 hrs", weeklyHours),
                severity: .medium,
                metricValue: weeklyHours
            ))
        }

        // Check threshold work
        if ftp > 0 {
            let thresholdRides = activities.filter { activity in
                guard let np = activity.weightedAverageWatts else { return false }
                let ifactor = np / ftp
                return ifactor >= 0.88 && ifactor <= 1.05
            }
            let pct = Double(thresholdRides.count) / Double(activities.count) * 100
            if pct < 15 {
                weaknesses.append(Weakness(
                    area: "Threshold Work",
                    detail: String(format: "Only %.0f%% of rides include sustained efforts at 88-105%% FTP", pct),
                    severity: .high,
                    metricValue: pct
                ))
            }
        }

        // Check long rides
        let longRides = activities.filter { Double($0.movingTime) / 3600 > 3 }
        if longRides.count < 2 {
            weaknesses.append(Weakness(
                area: "Long Rides",
                detail: "Fewer than 2 rides over 3 hours in this period",
                severity: .medium,
                metricValue: Double(longRides.count)
            ))
        }

        return weaknesses
    }

    // MARK: - Helpers

    static func durationLabel(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds)s" }
        if seconds < 3600 { return "\(seconds / 60)min" }
        let hrs = Double(seconds) / 3600
        return String(format: "%.1fhr", hrs)
    }

    static func formatDuration(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let mins = (seconds % 3600) / 60
        if hours > 0 { return "\(hours)h \(mins)m" }
        return "\(mins)m"
    }

    static func formatDistance(_ meters: Double) -> String {
        String(format: "%.1f km", meters / 1000)
    }
}
