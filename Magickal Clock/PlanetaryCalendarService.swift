import EventKit

@MainActor
final class PlanetaryCalendarService {
    private let eventStore = EKEventStore()

    func savePlanetaryHourEvent(
        title: String,
        planetName: String,
        startDate: Date,
        endDate: Date,
        reminderMinutesBefore: TimeInterval = 15,
        notes: String? = nil
    ) async throws {
        let status = EKEventStore.authorizationStatus(for: .event)

        if status == .notDetermined {
            let granted = try await eventStore.requestWriteOnlyAccessToEvents()
            guard granted else {
                throw CalendarSaveError.accessDenied
            }
        } else if status != .writeOnly && status != .fullAccess {
            throw CalendarSaveError.accessDenied
        }

        let event = EKEvent(eventStore: eventStore)
        event.title = title
        event.startDate = startDate
        event.endDate = endDate
        event.notes = notes ?? "Planetary Hour of \(planetName)"
        event.calendar = eventStore.defaultCalendarForNewEvents

        // Reminder alarm before the planetary hour starts
        let alarm = EKAlarm(relativeOffset: -reminderMinutesBefore * 60)
        event.addAlarm(alarm)

        try eventStore.save(event, span: .thisEvent, commit: true)
    }

    enum CalendarSaveError: LocalizedError {
        case accessDenied

        var errorDescription: String? {
            "Calendar permission is turned off. Enable it in Settings > Privacy & Security > Calendars."
        }
    }
}