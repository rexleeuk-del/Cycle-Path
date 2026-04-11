import Foundation

// MARK: - Rule-Based Training Plan Generator
// Ported from web app's lib/planGenerator.ts

struct PlanGenerator {

    // MARK: - Segment helpers

    static func warmup(ftp: Int, mins: Int = 10) -> SessionZone {
        SessionZone(zone: 1, durationMinutes: mins, powerTarget: "<\(Int(Double(ftp) * 0.55))W", hrTarget: nil)
    }

    static func cooldown(ftp: Int, mins: Int = 10) -> SessionZone {
        SessionZone(zone: 1, durationMinutes: mins, powerTarget: "<\(Int(Double(ftp) * 0.55))W", hrTarget: nil)
    }

    static func seg(zone: Int, mins: Int, ftp: Int, pctLow: Double, pctHigh: Double? = nil) -> SessionZone {
        let low = Int(Double(ftp) * pctLow)
        let target: String
        if let high = pctHigh {
            target = "\(low)-\(Int(Double(ftp) * high))W"
        } else {
            target = "\(low)W"
        }
        return SessionZone(zone: zone, durationMinutes: mins, powerTarget: target, hrTarget: nil)
    }

    static func estimateTSS(zones: [SessionZone], ftp: Int) -> Double {
        guard ftp > 0 else { return 0 }
        let ftpD = Double(ftp)
        // Estimate watts from zone midpoints
        let zoneMidpoints: [Int: Double] = [
            1: 0.50, 2: 0.65, 3: 0.83, 4: 0.97, 5: 1.12
        ]
        return zones.reduce(0.0) { total, z in
            let pct = zoneMidpoints[z.zone] ?? 0.65
            let watts = ftpD * pct
            let ifactor = watts / ftpD
            return total + (Double(z.durationMinutes) / 60.0) * pow(ifactor, 2) * 100
        }.rounded()
    }

    // MARK: - Session builders

    static func buildRestSession(dayOfWeek: Int) -> TrainingSession {
        TrainingSession(dayOfWeek: dayOfWeek, type: .recovery, name: "Rest Day",
                        description: "Full rest allows adaptation from training stress.",
                        durationMinutes: 0, targetTSS: 0, zones: [])
    }

    static func buildActiveRecovery(dayOfWeek: Int, ftp: Int) -> TrainingSession {
        let zones = [warmup(ftp: ftp, mins: 5),
                     seg(zone: 1, mins: 40, ftp: ftp, pctLow: 0.50),
                     cooldown(ftp: ftp, mins: 5)]
        return TrainingSession(dayOfWeek: dayOfWeek, type: .recovery, name: "Active Recovery Spin",
                               description: "Low-intensity movement accelerates recovery without adding meaningful training stress.",
                               durationMinutes: 50, targetTSS: estimateTSS(zones: zones, ftp: ftp), zones: zones)
    }

    static func buildZ2(dayOfWeek: Int, ftp: Int, duration: Int, why: String) -> TrainingSession {
        let main = duration - 20
        let zones = [warmup(ftp: ftp),
                     seg(zone: 2, mins: main, ftp: ftp, pctLow: 0.55, pctHigh: 0.75),
                     cooldown(ftp: ftp)]
        return TrainingSession(dayOfWeek: dayOfWeek, type: .endurance, name: "Zone 2 Endurance (\(duration)min)",
                               description: why, durationMinutes: duration,
                               targetTSS: estimateTSS(zones: zones, ftp: ftp), zones: zones)
    }

    static func buildLongRide(dayOfWeek: Int, ftp: Int, duration: Int, why: String) -> TrainingSession {
        let main = duration - 20
        let hrs = duration / 60
        let rem = duration % 60
        let name = rem > 0 ? "Long Ride (\(hrs)h\(rem)min)" : "Long Ride (\(hrs)h)"
        let zones = [warmup(ftp: ftp),
                     seg(zone: 2, mins: main, ftp: ftp, pctLow: 0.55, pctHigh: 0.75),
                     cooldown(ftp: ftp)]
        return TrainingSession(dayOfWeek: dayOfWeek, type: .long, name: name,
                               description: why, durationMinutes: duration,
                               targetTSS: estimateTSS(zones: zones, ftp: ftp), zones: zones)
    }

    static func buildSweetSpot(dayOfWeek: Int, ftp: Int, sets: Int, setMins: Int, why: String) -> TrainingSession {
        var zones: [SessionZone] = [warmup(ftp: ftp)]
        for i in 0..<sets {
            zones.append(seg(zone: 3, mins: setMins, ftp: ftp, pctLow: 0.88, pctHigh: 0.93))
            if i < sets - 1 { zones.append(seg(zone: 1, mins: 5, ftp: ftp, pctLow: 0.50)) }
        }
        zones.append(cooldown(ftp: ftp))
        let total = zones.reduce(0) { $0 + $1.durationMinutes }
        return TrainingSession(dayOfWeek: dayOfWeek, type: .threshold, name: "\(sets)x\(setMins)min Sweet Spot",
                               description: why, durationMinutes: total,
                               targetTSS: estimateTSS(zones: zones, ftp: ftp), zones: zones)
    }

    static func buildThreshold(dayOfWeek: Int, ftp: Int, sets: Int, setMins: Int, restMins: Int, why: String) -> TrainingSession {
        var zones: [SessionZone] = [warmup(ftp: ftp)]
        for i in 0..<sets {
            zones.append(seg(zone: 4, mins: setMins, ftp: ftp, pctLow: 0.95, pctHigh: 1.05))
            if i < sets - 1 { zones.append(seg(zone: 1, mins: restMins, ftp: ftp, pctLow: 0.50)) }
        }
        zones.append(cooldown(ftp: ftp))
        let total = zones.reduce(0) { $0 + $1.durationMinutes }
        return TrainingSession(dayOfWeek: dayOfWeek, type: .threshold, name: "\(sets)x\(setMins)min Threshold",
                               description: why, durationMinutes: total,
                               targetTSS: estimateTSS(zones: zones, ftp: ftp), zones: zones)
    }

    static func buildOverUnders(dayOfWeek: Int, ftp: Int, sets: Int, why: String) -> TrainingSession {
        var zones: [SessionZone] = [warmup(ftp: ftp)]
        for i in 0..<sets {
            zones.append(seg(zone: 3, mins: 3, ftp: ftp, pctLow: 0.88))
            zones.append(seg(zone: 4, mins: 2, ftp: ftp, pctLow: 1.05))
            zones.append(seg(zone: 3, mins: 3, ftp: ftp, pctLow: 0.88))
            zones.append(seg(zone: 4, mins: 2, ftp: ftp, pctLow: 1.05))
            if i < sets - 1 { zones.append(seg(zone: 1, mins: 5, ftp: ftp, pctLow: 0.50)) }
        }
        zones.append(cooldown(ftp: ftp))
        let total = zones.reduce(0) { $0 + $1.durationMinutes }
        return TrainingSession(dayOfWeek: dayOfWeek, type: .threshold, name: "Over-Unders (\(sets) sets)",
                               description: why, durationMinutes: total,
                               targetTSS: estimateTSS(zones: zones, ftp: ftp), zones: zones)
    }

    static func buildVO2(dayOfWeek: Int, ftp: Int, sets: Int, setMins: Int, why: String) -> TrainingSession {
        var zones: [SessionZone] = [warmup(ftp: ftp)]
        for _ in 0..<sets {
            zones.append(seg(zone: 5, mins: setMins, ftp: ftp, pctLow: 1.06, pctHigh: 1.20))
            zones.append(seg(zone: 1, mins: setMins, ftp: ftp, pctLow: 0.50))
        }
        zones.append(cooldown(ftp: ftp))
        let total = zones.reduce(0) { $0 + $1.durationMinutes }
        return TrainingSession(dayOfWeek: dayOfWeek, type: .vo2max, name: "\(sets)x\(setMins)min VO2 Max",
                               description: why, durationMinutes: total,
                               targetTSS: estimateTSS(zones: zones, ftp: ftp), zones: zones)
    }

    static func buildCadenceDrills(dayOfWeek: Int, ftp: Int, why: String) -> TrainingSession {
        let zones: [SessionZone] = [
            warmup(ftp: ftp),
            seg(zone: 2, mins: 8, ftp: ftp, pctLow: 0.60),
            seg(zone: 1, mins: 4, ftp: ftp, pctLow: 0.50),
            seg(zone: 2, mins: 8, ftp: ftp, pctLow: 0.60),
            seg(zone: 1, mins: 4, ftp: ftp, pctLow: 0.50),
            seg(zone: 2, mins: 8, ftp: ftp, pctLow: 0.60),
            cooldown(ftp: ftp)
        ]
        let total = zones.reduce(0) { $0 + $1.durationMinutes }
        return TrainingSession(dayOfWeek: dayOfWeek, type: .endurance, name: "Cadence Efficiency Drills",
                               description: why, durationMinutes: total,
                               targetTSS: estimateTSS(zones: zones, ftp: ftp), zones: zones)
    }

    static func buildTempo(dayOfWeek: Int, ftp: Int, duration: Int, why: String) -> TrainingSession {
        let main = duration - 20
        let zones = [warmup(ftp: ftp),
                     seg(zone: 3, mins: main, ftp: ftp, pctLow: 0.76, pctHigh: 0.90),
                     cooldown(ftp: ftp)]
        return TrainingSession(dayOfWeek: dayOfWeek, type: .endurance, name: "\(duration)min Tempo Ride",
                               description: why, durationMinutes: duration,
                               targetTSS: estimateTSS(zones: zones, ftp: ftp), zones: zones)
    }

    static func buildRaceSim(dayOfWeek: Int, ftp: Int, why: String) -> TrainingSession {
        let zones: [SessionZone] = [
            warmup(ftp: ftp, mins: 15),
            seg(zone: 3, mins: 20, ftp: ftp, pctLow: 0.85),
            seg(zone: 4, mins: 15, ftp: ftp, pctLow: 0.97),
            seg(zone: 5, mins: 2, ftp: ftp, pctLow: 1.15),
            seg(zone: 3, mins: 5, ftp: ftp, pctLow: 0.82),
            seg(zone: 4, mins: 10, ftp: ftp, pctLow: 0.97),
            cooldown(ftp: ftp, mins: 15)
        ]
        let total = zones.reduce(0) { $0 + $1.durationMinutes }
        return TrainingSession(dayOfWeek: dayOfWeek, type: .race, name: "Race Simulation",
                               description: why, durationMinutes: total,
                               targetTSS: estimateTSS(zones: zones, ftp: ftp), zones: zones)
    }

    // MARK: - Phase planning

    enum Phase: String {
        case base, build, peak, taper, recovery
    }

    struct WeekPlan {
        let phase: Phase
        let weekInPhase: Int
        let loadFactor: Double
    }

    static func buildPhasePlan(numWeeks: Int, hasEvent: Bool) -> [WeekPlan] {
        var plan: [WeekPlan] = []

        if numWeeks <= 4 {
            for i in 0..<numWeeks {
                if numWeeks == 4 && i == 3 {
                    plan.append(WeekPlan(phase: .recovery, weekInPhase: 1, loadFactor: 0.6))
                } else {
                    plan.append(WeekPlan(phase: .build, weekInPhase: i + 1, loadFactor: 1.0 + Double(i) * 0.08))
                }
            }
            return plan
        }

        let taperWeeks = hasEvent ? (numWeeks >= 12 ? 2 : 1) : 0
        let remaining = numWeeks - taperWeeks
        let recoveryWeeks = remaining / 4
        let buildAndBase = remaining - recoveryWeeks
        let baseWeeks = numWeeks >= 8 ? max(2, Int(round(Double(buildAndBase) * 0.3))) : 0
        let peakWeeks = numWeeks >= 10 ? min(3, Int(round(Double(buildAndBase) * 0.15))) : 0
        let buildWeeks = buildAndBase - baseWeeks - peakWeeks

        var baseCount = 0, buildCount = 0, peakCount = 0, recoveryCount = 0
        var weeksSinceRecovery = 0

        for _ in 0..<remaining {
            weeksSinceRecovery += 1
            if weeksSinceRecovery == 4 && recoveryCount < recoveryWeeks {
                recoveryCount += 1
                plan.append(WeekPlan(phase: .recovery, weekInPhase: recoveryCount, loadFactor: 0.6))
                weeksSinceRecovery = 0
            } else if baseCount < baseWeeks {
                baseCount += 1
                plan.append(WeekPlan(phase: .base, weekInPhase: baseCount, loadFactor: 1.0 + Double(baseCount - 1) * 0.05))
            } else if buildCount < buildWeeks {
                buildCount += 1
                plan.append(WeekPlan(phase: .build, weekInPhase: buildCount, loadFactor: 1.0 + Double(buildCount - 1) * 0.07))
            } else if peakCount < peakWeeks {
                peakCount += 1
                plan.append(WeekPlan(phase: .peak, weekInPhase: peakCount, loadFactor: 1.0))
            } else {
                buildCount += 1
                plan.append(WeekPlan(phase: .build, weekInPhase: buildCount, loadFactor: 1.0 + Double(buildCount - 1) * 0.07))
            }
        }

        for i in 0..<taperWeeks {
            plan.append(WeekPlan(phase: .taper, weekInPhase: i + 1, loadFactor: 0.5))
        }

        return plan
    }

    // MARK: - Phase week builder

    static func buildPhaseWeek(
        phase: Phase, weekInPhase: Int, trainingDayIndices: [Int],
        ftp: Int, weeklyHours: Double
    ) -> (sessions: [TrainingSession], focusLabel: String) {

        let n = trainingDayIndices.count
        let totalMins = weeklyHours * 60
        let longRideMins = min(240, Int(round(totalMins * 0.38)))
        let medRideMins = max(60, Int(round(totalMins * 0.22)))

        // Build sessions without day assignment, then assign to selected days
        var pool: [(Int) -> TrainingSession] = []

        switch phase {
        case .recovery:
            let recMins = max(30, Int(round(totalMins * 0.55 / Double(n))))
            for i in 0..<n {
                if i == 0 {
                    pool.append { day in buildActiveRecovery(dayOfWeek: day, ftp: ftp) }
                } else {
                    pool.append { day in buildZ2(dayOfWeek: day, ftp: ftp, duration: recMins,
                        why: "Recovery week — lighter load allows physiological adaptation.") }
                }
            }
            return (assignSessions(pool, to: trainingDayIndices), "Recovery")

        case .taper:
            let taperMins = Int(round(totalMins * 0.5 / Double(n)))
            for i in 0..<n {
                if i == n - 1 {
                    pool.append { day in buildZ2(dayOfWeek: day, ftp: ftp, duration: max(45, taperMins),
                        why: "Taper — reduce volume to shed fatigue.") }
                } else {
                    pool.append { day in buildZ2(dayOfWeek: day, ftp: ftp, duration: max(40, Int(round(Double(taperMins) * 0.8))),
                        why: "Taper — reduce volume to shed fatigue.") }
                }
            }
            return (assignSessions(pool, to: trainingDayIndices), "Taper")

        case .base:
            let progression = weekInPhase
            let longMins = min(240, longRideMins + (progression - 1) * 15)

            if n >= 1 { pool.append { day in buildLongRide(dayOfWeek: day, ftp: ftp, duration: longMins,
                why: "Long aerobic ride builds the fat-burning engine and endurance.") } }
            if n >= 2 { pool.append { day in buildZ2(dayOfWeek: day, ftp: ftp, duration: medRideMins,
                why: "Zone 2 volume is the foundation — develops mitochondrial density.") } }
            if n >= 3 { pool.append { day in buildCadenceDrills(dayOfWeek: day, ftp: ftp,
                why: "Cadence drills improve pedalling efficiency early in the plan.") } }
            if n >= 4 {
                if progression >= 2 {
                    pool.append { day in buildSweetSpot(dayOfWeek: day, ftp: ftp, sets: 2, setMins: 10 + (progression - 1) * 3,
                        why: "Introductory sweet spot primes the threshold system.") }
                } else {
                    pool.append { day in buildZ2(dayOfWeek: day, ftp: ftp, duration: medRideMins,
                        why: "Additional aerobic base — no quality work in week 1.") }
                }
            }
            if n >= 5 { pool.append { day in buildActiveRecovery(dayOfWeek: day, ftp: ftp) } }
            if n >= 6 { pool.append { day in buildTempo(dayOfWeek: day, ftp: ftp, duration: Int(round(Double(medRideMins) * 0.9)),
                why: "Tempo maintains aerobic capacity while volume builds.") } }

            while pool.count < n {
                pool.append { day in buildZ2(dayOfWeek: day, ftp: ftp, duration: max(45, medRideMins - 10),
                    why: "Additional aerobic base volume.") }
            }
            return (assignSessions(pool, to: trainingDayIndices), "Base \(progression)")

        case .build:
            let progression = weekInPhase
            let longMins = min(240, longRideMins + (progression - 1) * 10)

            // Vary threshold sessions
            let thresholdBuilders: [(Int) -> TrainingSession] = [
                { day in buildThreshold(dayOfWeek: day, ftp: ftp, sets: 2, setMins: 20, restMins: 5,
                    why: "2x20min is the classic FTP builder — maximum time at threshold.") },
                { day in buildThreshold(dayOfWeek: day, ftp: ftp, sets: 3, setMins: 15, restMins: 4,
                    why: "3x15min — slightly shorter efforts, less mental burden.") },
                { day in buildOverUnders(dayOfWeek: day, ftp: ftp, sets: 3,
                    why: "Over-unders train lactate clearance at threshold.") },
                { day in buildThreshold(dayOfWeek: day, ftp: ftp, sets: 4, setMins: 10, restMins: 3,
                    why: "4x10min — shorter sets, higher density for repeatability.") },
                { day in buildSweetSpot(dayOfWeek: day, ftp: ftp, sets: 3, setMins: 20,
                    why: "Extended sweet spot — high-volume threshold stimulus.") },
            ]

            let vo2Builders: [(Int) -> TrainingSession] = [
                { day in buildVO2(dayOfWeek: day, ftp: ftp, sets: 5, setMins: 3,
                    why: "5x3min VO2 Max — classic aerobic ceiling work.") },
                { day in buildVO2(dayOfWeek: day, ftp: ftp, sets: 4, setMins: 4,
                    why: "4x4min VO2 — longer efforts push aerobic ceiling higher.") },
                { day in buildVO2(dayOfWeek: day, ftp: ftp, sets: 6, setMins: 3,
                    why: "6x3min — increased VO2 volume as fitness improves.") },
            ]

            let threshIdx = (progression - 1) % thresholdBuilders.count
            let vo2Idx = (progression - 1) % vo2Builders.count

            if n >= 1 { pool.append(thresholdBuilders[threshIdx]) }
            if n >= 2 { pool.append { day in buildLongRide(dayOfWeek: day, ftp: ftp, duration: longMins,
                why: "Long ride maintains aerobic base through the build phase.") } }
            if n >= 3 {
                if progression % 2 == 0 { pool.append(vo2Builders[vo2Idx]) }
                else { pool.append { day in buildZ2(dayOfWeek: day, ftp: ftp, duration: medRideMins,
                    why: "Aerobic base between quality sessions — 80% should be easy.") } }
            }
            if n >= 4 { pool.append { day in buildZ2(dayOfWeek: day, ftp: ftp, duration: medRideMins,
                why: "Zone 2 keeps volume up without adding recovery cost.") } }
            if n >= 5 { pool.append { day in buildActiveRecovery(dayOfWeek: day, ftp: ftp) } }
            if n >= 6 { pool.append(vo2Builders[vo2Idx]) }

            while pool.count < n {
                pool.append { day in buildZ2(dayOfWeek: day, ftp: ftp, duration: max(45, medRideMins - 10),
                    why: "Aerobic base volume.") }
            }
            return (assignSessions(pool, to: trainingDayIndices), "Build \(progression)")

        case .peak:
            if n >= 1 { pool.append { day in buildRaceSim(dayOfWeek: day, ftp: ftp,
                why: "Race simulation tests your ability to handle varying intensities.") } }
            if n >= 2 { pool.append { day in buildLongRide(dayOfWeek: day, ftp: ftp, duration: longRideMins,
                why: "Final long rides maintain aerobic endurance.") } }
            if n >= 3 { pool.append { day in buildVO2(dayOfWeek: day, ftp: ftp, sets: 5, setMins: 3,
                why: "VO2 work sharpens top-end power for race demands.") } }
            if n >= 4 { pool.append { day in buildThreshold(dayOfWeek: day, ftp: ftp, sets: 2, setMins: 15, restMins: 5,
                why: "Maintained threshold — keep the engine tuned.") } }
            if n >= 5 { pool.append { day in buildActiveRecovery(dayOfWeek: day, ftp: ftp) } }

            while pool.count < n {
                pool.append { day in buildZ2(dayOfWeek: day, ftp: ftp, duration: max(45, medRideMins - 10),
                    why: "Aerobic maintenance in peak phase.") }
            }
            return (assignSessions(pool, to: trainingDayIndices), "Peak \(weekInPhase)")
        }
    }

    // Assign session builders to the user's selected training day indices
    static func assignSessions(_ builders: [(Int) -> TrainingSession], to dayIndices: [Int]) -> [TrainingSession] {
        var sessions: [TrainingSession] = []
        for (i, dayIndex) in dayIndices.enumerated() {
            if i < builders.count {
                sessions.append(builders[i](dayIndex))
            }
        }
        return sessions
    }

    // MARK: - Main generator

    static func generatePlan(
        currentFTP: Int,
        targetFTP: Int,
        weight: Double,
        durationWeeks: Int,
        trainingDayIndices: [Int],  // 0=Sun, 1=Mon, ..., 6=Sat
        weeklyHours: Double? = nil
    ) -> TrainingPlan {

        let ftp = currentFTP
        let numWeeks = max(2, min(52, durationWeeks))
        let hours = weeklyHours ?? Double(trainingDayIndices.count) * 1.5
        let phasePlan = buildPhasePlan(numWeeks: numWeeks, hasEvent: false)

        let weeks: [TrainingWeek] = phasePlan.enumerated().map { (idx, wp) in
            let scaledHours = hours * wp.loadFactor
            let mappedPhase: TrainingPhase
            switch wp.phase {
            case .base: mappedPhase = .base
            case .build: mappedPhase = .build
            case .peak: mappedPhase = .peak
            case .taper, .recovery: mappedPhase = .recovery
            }

            let (sessions, _) = buildPhaseWeek(
                phase: wp.phase, weekInPhase: wp.weekInPhase,
                trainingDayIndices: trainingDayIndices, ftp: ftp,
                weeklyHours: scaledHours
            )

            let totalTSS = sessions.reduce(0.0) { $0 + $1.targetTSS }
            return TrainingWeek(weekNumber: idx + 1, phase: mappedPhase, totalTSS: totalTSS, sessions: sessions)
        }

        let projectedGain = min(25, numWeeks * 2)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let startDate = nextMonday()

        return TrainingPlan(
            id: UUID().uuidString,
            createdAt: formatter.string(from: Date()),
            startDate: formatter.string(from: startDate),
            durationWeeks: numWeeks,
            goal: "Raise FTP from \(currentFTP)W to \(targetFTP)W (+\(projectedGain)W projected over \(numWeeks) weeks)",
            weeks: weeks
        )
    }

    private static func nextMonday() -> Date {
        let calendar = Calendar.current
        let today = Date()
        let weekday = calendar.component(.weekday, from: today)
        let daysUntilMonday = (9 - weekday) % 7
        let add = daysUntilMonday == 0 ? 7 : daysUntilMonday
        return calendar.date(byAdding: .day, value: add, to: today) ?? today
    }
}
