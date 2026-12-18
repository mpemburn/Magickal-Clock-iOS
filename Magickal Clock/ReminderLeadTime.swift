enum ReminderLeadTime {
    static let storageKey = "planetaryReminderLeadTimeMinutes"
    static let defaultMinutes = 15
    static let options = [0, 5, 10, 15, 30, 60]

    static func label(for minutes: Int) -> String {
        switch minutes {
        case 0: return "At start time"
        case 60: return "1 hour before"
        default: return "\(minutes) minutes before"
        }
    }
}