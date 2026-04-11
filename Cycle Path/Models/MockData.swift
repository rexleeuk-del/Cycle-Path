import Foundation

struct MockData {
    static let athlete = StravaAthlete(
        id: 12345, firstname: "Alex", lastname: "Yeoch", profile: nil,
        ftp: 260, weight: 72.0, city: "London", state: nil, country: "UK"
    )

    static let ftp: Int = 260
    static let weight: Double = 72.0
    static var ftpWkg: Double { Double(ftp) / weight }

    static let riderProfile = RiderProfile(
        type: .allRounder, best5s: 890, best1min: 480, best5min: 320, best20min: 275
    )

    static let hoursThisMonth: Double = 18.5
    static let ridesThisMonth: Int = 12
    static let weeklyTSS: Double = 420
    static let totalRides: Int = 247

    // MARK: - PMC Data
    static let pmcData: [PMCPoint] = {
        var points: [PMCPoint] = []
        let calendar = Calendar.current
        let today = Date()
        var ctl: Double = 55
        var atl: Double = 60

        for i in stride(from: 89, through: 0, by: -1) {
            guard let date = calendar.date(byAdding: .day, value: -i, to: today) else { continue }
            let dayOfWeek = calendar.component(.weekday, from: date)
            let baseTSS: Double
            switch dayOfWeek {
            case 1: baseTSS = 0
            case 7: baseTSS = Double.random(in: 80...140)
            case 3, 5: baseTSS = Double.random(in: 50...90)
            default: baseTSS = Double.random(in: 30...60)
            }
            let tss = baseTSS * Double.random(in: 0.7...1.3)
            let ctlK = 1 - exp(-1.0 / 42.0)
            let atlK = 1 - exp(-1.0 / 7.0)
            ctl = ctl + ctlK * (tss - ctl)
            atl = atl + atlK * (tss - atl)
            let tsb = ctl - atl
            points.append(PMCPoint(date: date, ctl: ctl, atl: atl, tsb: tsb, tss: tss))
        }
        return points
    }()

    static var currentCTL: Double { pmcData.last?.ctl ?? 0 }
    static var currentTSB: Double { pmcData.last?.tsb ?? 0 }

    // MARK: - Weaknesses
    static let weaknesses: [Weakness] = [
        Weakness(area: "Threshold Work", detail: "Only 8% of rides include sustained efforts at 88-105% FTP", severity: .high, metricValue: 8),
        Weakness(area: "Aerobic Base", detail: "Averaging 4.2 hrs/week — below recommended 5 hrs", severity: .medium, metricValue: 4.2),
        Weakness(area: "Cadence", detail: "Average cadence 78 rpm — below optimal 82-88 rpm range", severity: .low, metricValue: 78)
    ]

    // MARK: - Badges
    static let badges: [Badge] = [
        Badge(id: "first-pedal", name: "First Pedal", description: "Complete your first ride", icon: "🚴", tier: .bronze, earnedAt: Date()),
        Badge(id: "half-century", name: "Half-Century Club", description: "Complete 50 rides", icon: "🔄", tier: .bronze, earnedAt: Date()),
        Badge(id: "centurion", name: "Centurion", description: "Complete 100 rides", icon: "💯", tier: .silver, earnedAt: Date()),
        Badge(id: "power-up", name: "Power Up", description: "First ride with power meter", icon: "⚡", tier: .bronze, earnedAt: Date()),
        Badge(id: "getting-fit", name: "Getting Fit", description: "Reach CTL of 50", icon: "📈", tier: .bronze, earnedAt: Date()),
        Badge(id: "3wkg", name: "3 W/kg Club", description: "Achieve 3 watts per kilogram", icon: "🏋️", tier: .silver, earnedAt: Date()),
        Badge(id: "plan-loaded", name: "Plan Loaded", description: "Create your first training plan", icon: "📋", tier: .bronze, earnedAt: Date()),
        Badge(id: "week-warrior", name: "Week Warrior", description: "5+ rides in one week", icon: "🗓️", tier: .bronze, earnedAt: Date()),
        Badge(id: "road-warrior", name: "Road Warrior", description: "Complete 500 rides", icon: "🛣️", tier: .gold, earnedAt: nil),
        Badge(id: "century-ride", name: "Century Ride", description: "Complete a 100km ride", icon: "🏅", tier: .silver, earnedAt: nil),
        Badge(id: "4wkg", name: "4 W/kg Club", description: "Achieve 4 watts per kilogram", icon: "🔥", tier: .gold, earnedAt: nil),
        Badge(id: "ctl-beast", name: "CTL Beast", description: "Reach CTL of 100", icon: "💪", tier: .gold, earnedAt: nil),
    ]

    // MARK: - Training Plan
    static let trainingPlan = TrainingPlan(
        id: "plan-001", createdAt: "2026-04-07", startDate: "2026-04-14",
        durationWeeks: 8, goal: "Build FTP from 260W to 280W over 8 weeks",
        weeks: [
            TrainingWeek(weekNumber: 1, phase: .base, totalTSS: 380, sessions: [
                TrainingSession(dayOfWeek: 1, type: .endurance, name: "Endurance Spin", description: "Steady Z2 to build aerobic base", durationMinutes: 90, targetTSS: 65, zones: [
                    SessionZone(zone: 1, durationMinutes: 10, powerTarget: "<143W", hrTarget: nil),
                    SessionZone(zone: 2, durationMinutes: 70, powerTarget: "143-195W", hrTarget: nil),
                    SessionZone(zone: 1, durationMinutes: 10, powerTarget: "<143W", hrTarget: nil)
                ]),
                TrainingSession(dayOfWeek: 2, type: .threshold, name: "Sweet Spot Intervals", description: "2x20 min at 88-95% FTP to raise threshold", durationMinutes: 75, targetTSS: 72, zones: [
                    SessionZone(zone: 1, durationMinutes: 10, powerTarget: "<143W", hrTarget: nil),
                    SessionZone(zone: 4, durationMinutes: 20, powerTarget: "229-247W", hrTarget: nil),
                    SessionZone(zone: 1, durationMinutes: 5, powerTarget: "<143W", hrTarget: nil),
                    SessionZone(zone: 4, durationMinutes: 20, powerTarget: "229-247W", hrTarget: nil),
                    SessionZone(zone: 1, durationMinutes: 10, powerTarget: "<143W", hrTarget: nil)
                ]),
                TrainingSession(dayOfWeek: 3, type: .recovery, name: "Recovery Spin", description: "Easy spinning to promote recovery", durationMinutes: 45, targetTSS: 25, zones: [
                    SessionZone(zone: 1, durationMinutes: 45, powerTarget: "<143W", hrTarget: nil)
                ]),
                TrainingSession(dayOfWeek: 4, type: .vo2max, name: "VO2max Repeats", description: "5x3 min at 106-120% FTP with 3 min recovery", durationMinutes: 70, targetTSS: 80, zones: [
                    SessionZone(zone: 1, durationMinutes: 10, powerTarget: "<143W", hrTarget: nil),
                    SessionZone(zone: 5, durationMinutes: 15, powerTarget: "276-312W", hrTarget: nil),
                    SessionZone(zone: 1, durationMinutes: 15, powerTarget: "<143W", hrTarget: nil),
                    SessionZone(zone: 1, durationMinutes: 10, powerTarget: "<143W", hrTarget: nil)
                ]),
                TrainingSession(dayOfWeek: 6, type: .long, name: "Long Endurance Ride", description: "Extended Z2 ride for aerobic development", durationMinutes: 150, targetTSS: 130, zones: [
                    SessionZone(zone: 1, durationMinutes: 15, powerTarget: "<143W", hrTarget: nil),
                    SessionZone(zone: 2, durationMinutes: 120, powerTarget: "143-195W", hrTarget: nil),
                    SessionZone(zone: 1, durationMinutes: 15, powerTarget: "<143W", hrTarget: nil)
                ])
            ]),
            TrainingWeek(weekNumber: 2, phase: .base, totalTSS: 400, sessions: [
                TrainingSession(dayOfWeek: 1, type: .endurance, name: "Endurance Spin", description: "Steady Z2 to build aerobic base", durationMinutes: 90, targetTSS: 65, zones: []),
                TrainingSession(dayOfWeek: 2, type: .threshold, name: "Over-Under Intervals", description: "3x12 min alternating 95%/105% FTP", durationMinutes: 80, targetTSS: 85, zones: []),
                TrainingSession(dayOfWeek: 3, type: .recovery, name: "Recovery Spin", description: "Easy spinning", durationMinutes: 45, targetTSS: 25, zones: []),
                TrainingSession(dayOfWeek: 4, type: .vo2max, name: "VO2max Pyramids", description: "1-2-3-3-2-1 min at 110% FTP", durationMinutes: 70, targetTSS: 85, zones: []),
                TrainingSession(dayOfWeek: 6, type: .long, name: "Long Ride + Tempo", description: "Long ride with 30 min Z3 block", durationMinutes: 165, targetTSS: 140, zones: [])
            ])
        ]
    )

    // MARK: - Power Curve Data
    static let powerCurveData: [PowerCurveDataPoint] = [
        PowerCurveDataPoint(label: "5s", seconds: 5, bestAllTime: 890, bestLast90Days: 845),
        PowerCurveDataPoint(label: "15s", seconds: 15, bestAllTime: 720, bestLast90Days: 690),
        PowerCurveDataPoint(label: "30s", seconds: 30, bestAllTime: 580, bestLast90Days: 540),
        PowerCurveDataPoint(label: "1min", seconds: 60, bestAllTime: 480, bestLast90Days: 455),
        PowerCurveDataPoint(label: "2min", seconds: 120, bestAllTime: 395, bestLast90Days: 370),
        PowerCurveDataPoint(label: "5min", seconds: 300, bestAllTime: 320, bestLast90Days: 310),
        PowerCurveDataPoint(label: "10min", seconds: 600, bestAllTime: 295, bestLast90Days: 285),
        PowerCurveDataPoint(label: "20min", seconds: 1200, bestAllTime: 275, bestLast90Days: 268),
        PowerCurveDataPoint(label: "30min", seconds: 1800, bestAllTime: 262, bestLast90Days: 255),
        PowerCurveDataPoint(label: "60min", seconds: 3600, bestAllTime: 245, bestLast90Days: 238),
        PowerCurveDataPoint(label: "90min", seconds: 5400, bestAllTime: 228, bestLast90Days: 220),
    ]

    // MARK: - Zone Distribution History
    static let zoneWeekData: [ZoneWeekPoint] = [
        ZoneWeekPoint(weekLabel: "W1", z1Hours: 1.5, z2Hours: 4.2, z3Hours: 1.0, z4Hours: 0.8, z5Hours: 0.3),
        ZoneWeekPoint(weekLabel: "W2", z1Hours: 1.2, z2Hours: 3.8, z3Hours: 0.8, z4Hours: 1.0, z5Hours: 0.4),
        ZoneWeekPoint(weekLabel: "W3", z1Hours: 1.8, z2Hours: 4.5, z3Hours: 1.2, z4Hours: 0.6, z5Hours: 0.2),
        ZoneWeekPoint(weekLabel: "W4", z1Hours: 0.8, z2Hours: 2.0, z3Hours: 0.5, z4Hours: 0.3, z5Hours: 0.1),
        ZoneWeekPoint(weekLabel: "W5", z1Hours: 1.4, z2Hours: 4.0, z3Hours: 0.9, z4Hours: 0.9, z5Hours: 0.3),
        ZoneWeekPoint(weekLabel: "W6", z1Hours: 1.6, z2Hours: 4.8, z3Hours: 1.1, z4Hours: 0.7, z5Hours: 0.4),
        ZoneWeekPoint(weekLabel: "W7", z1Hours: 1.3, z2Hours: 3.5, z3Hours: 0.7, z4Hours: 1.1, z5Hours: 0.5),
        ZoneWeekPoint(weekLabel: "W8", z1Hours: 1.7, z2Hours: 4.3, z3Hours: 1.0, z4Hours: 0.8, z5Hours: 0.3),
    ]

    static var nextSession: TrainingSession? {
        trainingPlan.weeks.first?.sessions.first(where: { $0.type != .recovery })
    }

    // MARK: - Weekly Snapshots
    static let weeklySnapshots: [WeekSnapshot] = [
        WeekSnapshot(label: "This week", actualTSS: 280, targetTSS: 380, rideDays: [false, true, true, true, false, false, false]),
        WeekSnapshot(label: "Last week", actualTSS: 365, targetTSS: 380, rideDays: [false, true, true, false, true, false, true]),
        WeekSnapshot(label: "2 weeks ago", actualTSS: 410, targetTSS: 400, rideDays: [false, true, true, true, true, false, true]),
        WeekSnapshot(label: "3 weeks ago", actualTSS: 190, targetTSS: 380, rideDays: [false, true, false, true, false, false, false]),
    ]
}
