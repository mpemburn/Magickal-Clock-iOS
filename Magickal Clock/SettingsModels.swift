enum DayNightRowStyle: String, CaseIterable, Identifiable, Codable {
    case fullShading = "Full Shading"
    case subtleTint = "Subtle Tint"
    case highContrastFlat = "High Contrast"
    case activeHourOnly = "Active Hour Only"

    var id: String { rawValue }
}

enum AppLanguage: String, CaseIterable, Identifiable, Codable {
    case english = "en"
    case spanish = "es"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english: return "English"
        case .spanish: return "Español"
        }
    }
}

struct ClockSettings: Equatable, Codable {
    var use24HourTime: Bool = false
    var rangeSeparator: String = "to"
    var dayNightRowStyle: DayNightRowStyle = .fullShading
    var language: AppLanguage = .english

    static let separatorOptions = ["to", "–", "-", "→"]
}