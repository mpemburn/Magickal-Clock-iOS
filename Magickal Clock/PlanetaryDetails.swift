import SwiftUI

struct PlanetaryDetailsView: View {
    let hourTitle: String
    let planetName: String
    let startDate: Date
    let endDate: Date

    @AppStorage(ReminderLeadTime.storageKey) private var reminderMinutes = ReminderLeadTime.defaultMinutes
    @State private var calendarService = PlanetaryCalendarService()
    @State private var showSaveConfirmation = false
    @State private var resultMessage: String?
    @State private var isSaving = false

    var body: some View {
        Form {
            Section("Planetary Hour") {
                LabeledContent("Ruler", value: planetName)
                LabeledContent("Starts", value: startDate.formatted(date: .abbreviated, time: .shortened))
                LabeledContent("Ends", value: endDate.formatted(date: .abbreviated, time: .shortened));                LabeledContent("Reminder", value: ReminderLeadTime.label(for: reminderMinutes))
            }

            Section {
                Button {
                    showSaveConfirmation = true
                } label: {
                    Label(isSaving ? "Saving…" : "Save to iCal", systemImage: "calendar.badge.plus")
                }
                .disabled(isSaving)
            }

            if let resultMessage {
                Section {
                    Text(resultMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(hourTitle)
        .confirmationDialog(
            "Save Planetary Hour to iCal?",
            isPresented: $showSaveConfirmation,
            titleVisibility: .visible
        ) {
            Button("Save (\(ReminderLeadTime.label(for: reminderMinutes)))") {
                Task {
                    isSaving = true
                    defer { isSaving = false }
                    do {
                        try await calendarService.savePlanetaryHourEvent(
                            title: "\(hourTitle) — \(planetName)",
                            planetName: planetName,
                            startDate: startDate,
                            endDate: endDate,
                            reminderMinutesBefore: TimeInterval(reminderMinutes)
                        )
                        resultMessage = "Saved with reminder: \(ReminderLeadTime.label(for: reminderMinutes))."
                    } catch {
                        resultMessage = error.localizedDescription
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Reminder will be set for \(ReminderLeadTime.label(for: reminderMinutes)).")
        }
    }
}
