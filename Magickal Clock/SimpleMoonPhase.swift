import Foundation

struct SimpleMoonPhase: Sendable, Equatable {
    let index: Int
    let name: String
    /// Cycle position in `0.0..<1.0` (`0.0` = New Moon, `0.5` = Full Moon).
    let cycleProgress: Double

    static let phaseNames = [
        "new-moon",
        "waxing-crescent-moon",
        "first-quarter-moon",
        "waxing-gibbous-moon",
        "full-moon",
        "waning-gibbous-moon",
        "last-quarter-moon",
        "waning-crescent-moon"
    ]

    static let displayTitles = [
        "New Moon",
        "Waxing Crescent",
        "First Quarter",
        "Waxing Gibbous",
        "Full Moon",
        "Waning Gibbous",
        "Last Quarter",
        "Waning Crescent"
    ]

    static let emojis = [
        "🌑",
        "🌒",
        "🌓",
        "🌔",
        "🌕",
        "🌖",
        "🌗",
        "🌘"
    ]

    /// Human-readable label for UI display (for example, `"First Quarter"`).
    var displayTitle: String {
        Self.displayTitles[index]
    }

    var emoji: String {
        Self.emojis[index]
    }

    /// `true` for Waxing Crescent, First Quarter, and Waxing Gibbous.
    var isWaxing: Bool {
        (1...3).contains(index)
    }

    /// `true` for Waning Gibbous, Last Quarter, and Waning Crescent.
    var isWaning: Bool {
        (5...7).contains(index)
    }
    
    private var normalizedCycleProgress: Double {
            let p = cycleProgress.truncatingRemainder(dividingBy: 1.0)
            return p < 0 ? p + 1.0 : p
        }

    var daysUntilFullMoon: Int {
        let synodicMonthDays = 29.5305882
        let halfDayInCycles = 0.5 / synodicMonthDays
        let current = normalizedCycleProgress

        // If we're at Full Moon or just barely past it (within ~12 hours), it's 0 days away
        if abs(current - 0.5) <= halfDayInCycles {
            return 0
        }

        let cyclesRemaining = current < 0.5
            ? (0.5 - current)
            : (1.0 - current) + 0.5

        return max(0, Int((cyclesRemaining * synodicMonthDays).rounded()))
    }

    static let principalHalfWindow = 0.017

    static func phase(
        year: Int,
        month: Int,
        day: Int,
        principalHalfWindow: Double = Self.principalHalfWindow
    ) -> SimpleMoonPhase {
        var adjustedYear = Double(year)
        var adjustedMonth = Double(month)

        if month < 3 {
            adjustedYear -= 1
            adjustedMonth += 12
        }

        adjustedMonth += 1

        let c = 365.25 * adjustedYear
        let e = 30.6 * adjustedMonth
        let rawCyclePosition = (c + e + Double(day) - 694039.09) / 29.5305882

        let wholeCycles = floor(rawCyclePosition)
        let progress = rawCyclePosition - wholeCycles
        let index = phaseIndex(forCycleProgress: progress, halfWindow: principalHalfWindow)

        return SimpleMoonPhase(
            index: index,
            name: phaseNames[index],
            cycleProgress: progress
        )
    }

    static func phaseIndex(
        forCycleProgress progress: Double,
        halfWindow: Double = principalHalfWindow
    ) -> Int {
        let p = progress.truncatingRemainder(dividingBy: 1.0)
            let normalized = p < 0 ? p + 1.0 : p
            let bucket = Int((normalized * 8.0).rounded())
            return bucket % 8
    }
}
