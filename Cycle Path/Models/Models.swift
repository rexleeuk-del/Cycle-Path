import Foundation

// MARK: - Strava Models

struct StravaAthlete: Codable, Identifiable {
    let id: Int
    let firstname: String
    let lastname: String
    let profile: String?
    let ftp: Int?
    let weight: Double?
    let city: String?
    let state: String?
    let country: String?
}

struct StravaActivity: Codable, Identifiable {
    let id: Int
    let name: String
    let type: String
    let startDate: String
    let movingTime: Int
    let elapsedTime: Int
    let distance: Double
    let totalElevationGain: Double
    let averageWatts: Double?
    let maxWatts: Int?
    let weightedAverageWatts: Double?
    let averageHeartrate: Double?
    let maxHeartrate: Double?
    let averageCadence: Double?
    let sufferScore: Int?
    let kilojoules: Double?
    let averageSpeed: Double
    let maxSpeed: Double

    enum CodingKeys: String, CodingKey {
        case id, name, type, distance, kilojoules
        case startDate = "start_date"
        case movingTime = "moving_time"
        case elapsedTime = "elapsed_time"
        case totalElevationGain = "total_elevation_gain"
        case averageWatts = "average_watts"
        case maxWatts = "max_watts"
        case weightedAverageWatts = "weighted_average_watts"
        case averageHeartrate = "average_heartrate"
        case maxHeartrate = "max_heartrate"
        case averageCadence = "average_cadence"
        case sufferScore = "suffer_score"
        case averageSpeed = "average_speed"
        case maxSpeed = "max_speed"
    }
}

struct StravaStream: Codable {
    let type: String
    let data: [Double]
}

// MARK: - Computed Metrics

struct ZoneDistribution: Codable {
    var z1: Double
    var z2: Double
    var z3: Double
    var z4: Double
    var z5: Double

    static let zero = ZoneDistribution(z1: 0, z2: 0, z3: 0, z4: 0, z5: 0)
}

struct PowerCurvePoint: Identifiable {
    let id = UUID()
    let seconds: Int
    let watts: Double
    let label: String
}

struct RideMetrics {
    let tss: Double
    let normalizedPower: Double
    let intensityFactor: Double
    let zoneDistribution: ZoneDistribution
    let powerCurve: [PowerCurvePoint]
}

// MARK: - PMC (Performance Management Chart)

struct PMCPoint: Identifiable {
    let id = UUID()
    let date: Date
    let ctl: Double
    let atl: Double
    let tsb: Double
    let tss: Double
}

// MARK: - Rider Profile

enum RiderType: String, CaseIterable {
    case sprinter = "Sprinter"
    case climber = "Climber"
    case ttSpecialist = "TT Specialist"
    case dieselClimber = "Diesel Climber"
    case puncheur = "Puncheur"
    case allRounder = "All-Rounder"
    case unknown = "Unknown"

    var emoji: String {
        switch self {
        case .sprinter: return "⚡"
        case .climber: return "⛰️"
        case .ttSpecialist: return "🕐"
        case .dieselClimber: return "🏔️"
        case .puncheur: return "💥"
        case .allRounder: return "⚖️"
        case .unknown: return "❓"
        }
    }

    var description: String {
        switch self {
        case .sprinter: return "Explosive power over short durations"
        case .climber: return "High power-to-weight for sustained efforts"
        case .ttSpecialist: return "Strong sustained threshold power"
        case .dieselClimber: return "Endurance climber with steady output"
        case .puncheur: return "Punchy efforts on short steep climbs"
        case .allRounder: return "Balanced across all power durations"
        case .unknown: return "Ride more to determine your type"
        }
    }
}

struct RiderProfile {
    let type: RiderType
    let best5s: Double
    let best1min: Double
    let best5min: Double
    let best20min: Double
}

// MARK: - Weakness Analysis

enum WeaknessSeverity: String {
    case low, medium, high
}

struct Weakness: Identifiable {
    let id = UUID()
    let area: String
    let detail: String
    let severity: WeaknessSeverity
    let metricValue: Double?
}

struct WeaknessAnalysis {
    let weaknesses: [Weakness]
    let strengths: [String]
    let fromDate: Date?
    let toDate: Date?
    let activityCount: Int
}

// MARK: - Training Plan

struct TrainingPlan: Identifiable, Codable {
    let id: String
    let createdAt: String
    let startDate: String
    let durationWeeks: Int
    let goal: String
    let weeks: [TrainingWeek]
}

struct TrainingWeek: Identifiable, Codable {
    var id: Int { weekNumber }
    let weekNumber: Int
    let phase: TrainingPhase
    let totalTSS: Double
    let sessions: [TrainingSession]
}

enum TrainingPhase: String, Codable {
    case base, build, peak, recovery
}

struct TrainingSession: Identifiable, Codable {
    let id: String
    let dayOfWeek: Int
    let type: SessionType
    let name: String
    let description: String
    let durationMinutes: Int
    let targetTSS: Double
    let zones: [SessionZone]

    enum CodingKeys: String, CodingKey {
        case id, dayOfWeek, type, name, description, durationMinutes, targetTSS, zones
    }

    init(id: String = UUID().uuidString, dayOfWeek: Int, type: SessionType, name: String, description: String, durationMinutes: Int, targetTSS: Double, zones: [SessionZone]) {
        self.id = id
        self.dayOfWeek = dayOfWeek
        self.type = type
        self.name = name
        self.description = description
        self.durationMinutes = durationMinutes
        self.targetTSS = targetTSS
        self.zones = zones
    }
}

enum SessionType: String, Codable, CaseIterable {
    case endurance, threshold, vo2max, recovery, long, race

    var displayName: String { rawValue.capitalized }

    var zoneLabel: String {
        switch self {
        case .endurance: return "Z2"
        case .threshold: return "Z4"
        case .vo2max: return "Z5"
        case .recovery: return "Z1"
        case .long: return "Z2"
        case .race: return "Z5"
        }
    }
}

struct SessionZone: Codable {
    let zone: Int
    let durationMinutes: Int
    let powerTarget: String?
    let hrTarget: String?
}

// MARK: - Analytics Data

struct PowerCurveDataPoint: Identifiable {
    let id = UUID()
    let label: String
    let seconds: Int
    let bestAllTime: Double
    let bestLast90Days: Double
}

struct ZoneWeekPoint: Identifiable {
    let id = UUID()
    let weekLabel: String
    let z1Hours: Double
    let z2Hours: Double
    let z3Hours: Double
    let z4Hours: Double
    let z5Hours: Double
}

struct EFPoint: Identifiable {
    let id = UUID()
    let date: Date
    let ef: Double
    let activityName: String
}

struct FTPHistoryPoint: Identifiable {
    let id = UUID()
    let date: Date
    let estimatedFTP: Double
}

// MARK: - Badges

enum BadgeTier: String, CaseIterable {
    case bronze, silver, gold, platinum
}

struct Badge: Identifiable {
    let id: String
    let name: String
    let description: String
    let icon: String
    let tier: BadgeTier
    var earnedAt: Date?

    var isEarned: Bool { earnedAt != nil }
}

// MARK: - Week Snapshot

struct WeekSnapshot: Identifiable {
    let id = UUID()
    let label: String
    let actualTSS: Double
    let targetTSS: Double
    let rideDays: [Bool]

    var completionPercent: Double {
        guard targetTSS > 0 else { return 0 }
        return min((actualTSS / targetTSS) * 100, 150)
    }
}
