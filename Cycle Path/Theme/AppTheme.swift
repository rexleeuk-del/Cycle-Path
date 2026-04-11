import SwiftUI

// MARK: - Color Scheme matching web app

struct AppColors {
    static let accent = Color(hex: "00c896")
    static let accentDark = Color(hex: "00a87d")

    // Training Zones
    static let zone1 = Color(hex: "94a3b8")
    static let zone2 = Color(hex: "60a5fa")
    static let zone3 = Color(hex: "facc15")
    static let zone4 = Color(hex: "fb923c")
    static let zone5 = Color(hex: "f87171")

    static func zoneColor(_ zone: Int) -> Color {
        switch zone {
        case 1: return zone1
        case 2: return zone2
        case 3: return zone3
        case 4: return zone4
        case 5: return zone5
        default: return zone1
        }
    }

    // Status
    static let fresh = Color(hex: "22c55e")
    static let optimal = Color(hex: "fb923c")
    static let fatigued = Color(hex: "ef4444")

    // PMC
    static let ctlBlue = Color(hex: "3b82f6")
    static let tsbGreen = Color(hex: "22c55e")

    // Session type colors
    static func sessionColor(_ type: SessionType) -> Color {
        switch type {
        case .endurance, .long: return zone2
        case .threshold: return zone4
        case .vo2max, .race: return zone5
        case .recovery: return zone1
        }
    }

    // Badge tier colors
    static func badgeColor(_ tier: BadgeTier) -> Color {
        switch tier {
        case .bronze: return Color(hex: "cd7f32")
        case .silver: return Color(hex: "9ca3af")
        case .gold: return Color(hex: "f59e0b")
        case .platinum: return Color(hex: "818cf8")
        }
    }

    // TSB status
    static func tsbColor(_ tsb: Double) -> Color {
        if tsb > 15 { return fresh }
        if tsb > 5 { return Color(hex: "86efac") }
        if tsb > -5 { return optimal }
        if tsb > -15 { return Color(hex: "f97316") }
        return fatigued
    }

    static func tsbLabel(_ tsb: Double) -> String {
        if tsb > 15 { return "Very Fresh" }
        if tsb > 5 { return "Fresh" }
        if tsb > -5 { return "Optimal" }
        if tsb > -15 { return "Tired" }
        return "Fatigued"
    }
}

// MARK: - Zone Labels

struct ZoneInfo {
    static let labels: [Int: String] = [
        1: "Active Recovery",
        2: "Endurance",
        3: "Tempo",
        4: "Threshold",
        5: "VO2max"
    ]

    static let shortLabels: [Int: String] = [
        1: "Z1", 2: "Z2", 3: "Z3", 4: "Z4", 5: "Z5"
    ]
}

// MARK: - Hex Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r, g, b: Double
        switch hex.count {
        case 6:
            r = Double((int >> 16) & 0xFF) / 255
            g = Double((int >> 8) & 0xFF) / 255
            b = Double(int & 0xFF) / 255
        default:
            r = 0; g = 0; b = 0
        }
        self.init(red: r, green: g, blue: b)
    }
}

let dayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
