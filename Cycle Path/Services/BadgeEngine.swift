import Foundation

// MARK: - Badge Computation Engine
// Ported from web app's lib/badges.ts

struct BadgeEngine {

    static func computeBadges(
        activities: [StravaActivity],
        ftp: Int,
        weight: Double,
        pmcData: [PMCPoint],
        hasPlan: Bool
    ) -> [Badge] {
        var badges: [Badge] = []

        // MARK: - Ride Count Badges
        let rideCount = activities.count

        badges.append(Badge(
            id: "first-pedal", name: "First Pedal",
            description: "Complete your first ride", icon: "🚴", tier: .bronze,
            earnedAt: rideCount >= 1 ? earliestDate(activities) : nil
        ))

        badges.append(Badge(
            id: "half-century", name: "Half-Century Club",
            description: "Complete 50 rides", icon: "🔄", tier: .bronze,
            earnedAt: rideCount >= 50 ? nthRideDate(activities, n: 50) : nil
        ))

        badges.append(Badge(
            id: "centurion", name: "Centurion",
            description: "Complete 100 rides", icon: "💯", tier: .silver,
            earnedAt: rideCount >= 100 ? nthRideDate(activities, n: 100) : nil
        ))

        badges.append(Badge(
            id: "road-warrior", name: "Road Warrior",
            description: "Complete 500 rides", icon: "🛣️", tier: .gold,
            earnedAt: rideCount >= 500 ? nthRideDate(activities, n: 500) : nil
        ))

        // MARK: - Distance Badges
        let maxDistance = activities.map(\.distance).max() ?? 0

        badges.append(Badge(
            id: "century-ride", name: "Century Ride",
            description: "Complete a 100km ride", icon: "🏅", tier: .silver,
            earnedAt: maxDistance >= 100_000 ? dateOfFirst(activities) { $0.distance >= 100_000 } : nil
        ))

        badges.append(Badge(
            id: "gran-fondo", name: "Gran Fondo",
            description: "Complete a 160km ride", icon: "🏆", tier: .gold,
            earnedAt: maxDistance >= 160_000 ? dateOfFirst(activities) { $0.distance >= 160_000 } : nil
        ))

        // Total distance
        let totalDistance = activities.reduce(0.0) { $0 + $1.distance }
        badges.append(Badge(
            id: "10k-club", name: "10,000km Club",
            description: "Ride 10,000 km total", icon: "🌍", tier: .gold,
            earnedAt: totalDistance >= 10_000_000 ? Date() : nil
        ))

        // MARK: - Elevation Badges
        let maxElevation = activities.map(\.totalElevationGain).max() ?? 0
        let totalElevation = activities.reduce(0.0) { $0 + $1.totalElevationGain }

        badges.append(Badge(
            id: "hill-climber", name: "Hill Climber",
            description: "1,000m elevation in a single ride", icon: "⛰️", tier: .bronze,
            earnedAt: maxElevation >= 1000 ? dateOfFirst(activities) { $0.totalElevationGain >= 1000 } : nil
        ))

        badges.append(Badge(
            id: "alpe-conqueror", name: "Alpe Conqueror",
            description: "2,000m elevation in a single ride", icon: "🏔️", tier: .silver,
            earnedAt: maxElevation >= 2000 ? dateOfFirst(activities) { $0.totalElevationGain >= 2000 } : nil
        ))

        badges.append(Badge(
            id: "everesting", name: "Everesting",
            description: "8,848m cumulative elevation", icon: "🗻", tier: .gold,
            earnedAt: totalElevation >= 8848 ? Date() : nil
        ))

        // MARK: - Power Badges
        let hasPowerData = activities.contains { $0.averageWatts != nil }

        badges.append(Badge(
            id: "power-up", name: "Power Up",
            description: "First ride with power meter", icon: "⚡", tier: .bronze,
            earnedAt: hasPowerData ? dateOfFirst(activities) { $0.averageWatts != nil } : nil
        ))

        let ftpWkg = weight > 0 ? Double(ftp) / weight : 0

        badges.append(Badge(
            id: "wattage-warrior", name: "Wattage Warrior",
            description: "Reach FTP of 250W", icon: "💪", tier: .silver,
            earnedAt: ftp >= 250 ? Date() : nil
        ))

        badges.append(Badge(
            id: "3wkg", name: "3 W/kg Club",
            description: "Achieve 3 watts per kilogram", icon: "🏋️", tier: .silver,
            earnedAt: ftpWkg >= 3.0 ? Date() : nil
        ))

        badges.append(Badge(
            id: "4wkg", name: "4 W/kg Club",
            description: "Achieve 4 watts per kilogram", icon: "🔥", tier: .gold,
            earnedAt: ftpWkg >= 4.0 ? Date() : nil
        ))

        badges.append(Badge(
            id: "watts-machine", name: "Watts Machine",
            description: "Reach FTP of 350W", icon: "⚙️", tier: .platinum,
            earnedAt: ftp >= 350 ? Date() : nil
        ))

        // MARK: - Fitness (CTL) Badges
        let maxCTL = pmcData.map(\.ctl).max() ?? 0

        badges.append(Badge(
            id: "getting-fit", name: "Getting Fit",
            description: "Reach CTL of 50", icon: "📈", tier: .bronze,
            earnedAt: maxCTL >= 50 ? Date() : nil
        ))

        badges.append(Badge(
            id: "seriously-fit", name: "Seriously Fit",
            description: "Reach CTL of 80", icon: "💚", tier: .silver,
            earnedAt: maxCTL >= 80 ? Date() : nil
        ))

        badges.append(Badge(
            id: "ctl-beast", name: "CTL Beast",
            description: "Reach CTL of 100", icon: "🦁", tier: .gold,
            earnedAt: maxCTL >= 100 ? Date() : nil
        ))

        // MARK: - Consistency Badges
        badges.append(Badge(
            id: "week-warrior", name: "Week Warrior",
            description: "5+ rides in one week", icon: "🗓️", tier: .bronze,
            earnedAt: hasWeekWith5Rides(activities) ? Date() : nil
        ))

        // MARK: - Plan Badge
        badges.append(Badge(
            id: "plan-loaded", name: "Plan Loaded",
            description: "Create your first training plan", icon: "📋", tier: .bronze,
            earnedAt: hasPlan ? Date() : nil
        ))

        return badges
    }

    // MARK: - Helpers

    private static func earliestDate(_ activities: [StravaActivity]) -> Date? {
        activities.compactMap { parseDate($0.startDate) }.min()
    }

    private static func nthRideDate(_ activities: [StravaActivity], n: Int) -> Date? {
        let sorted = activities.compactMap { parseDate($0.startDate) }.sorted()
        return n <= sorted.count ? sorted[n - 1] : nil
    }

    private static func dateOfFirst(_ activities: [StravaActivity], where predicate: (StravaActivity) -> Bool) -> Date? {
        activities.first(where: predicate).flatMap { parseDate($0.startDate) }
    }

    private static func hasWeekWith5Rides(_ activities: [StravaActivity]) -> Bool {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: activities) { activity -> Int in
            guard let date = parseDate(activity.startDate) else { return 0 }
            return calendar.component(.weekOfYear, from: date) * 100 + calendar.component(.year, from: date)
        }
        return grouped.values.contains { $0.count >= 5 }
    }

    private static func parseDate(_ str: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        return formatter.date(from: str)
    }
}
