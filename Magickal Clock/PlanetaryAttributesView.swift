import SwiftUI

struct PlanetaryAttributesView: View {
    let attributes: PlanetaryAttributes
    let onDone: () -> Void

    @AppStorage(ReminderLeadTime.storageKey) private var reminderMinutes = ReminderLeadTime.defaultMinutes
    @State private var calendarService = PlanetaryCalendarService()
    @State private var showSaveConfirmation = false
    @State private var resultMessage: String?
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(attributes.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day().year()))
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 4)

                    VStack(alignment: .leading, spacing: 6) {
                        labeledTimeRow(label: "Start:", time: attributes.startTime)
                        labeledTimeRow(label: "End:", time: attributes.endTime)

                        HStack(spacing: 8) {
                            Text("Moon:")
                                .fontWeight(.semibold)
                            Text(attributes.moonPhase.displayTitle)
                            Text(attributes.moonPhase.emoji)
                        }
                        .font(.subheadline)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(attributes.glyph)
                            .font(.title2)
                        Text(attributes.planetName)
                            .font(.title.bold())
                    }
                    .padding(.top, 2)

                    Button {
                        showSaveConfirmation = true
                    } label: {
                        Label(
                            isSaving ? "Saving…" : "Save to iCal",
                            systemImage: "calendar.badge.plus"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isSaving)

                    if let resultMessage {
                        Text(resultMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    sectionBlock(title: "Overview", bodyText: attributes.overview)
                    sectionBlock(
                        title: "Planetary Nature and Qualities",
                        bodyText: attributes.natureAndQualities
                    )
                    sectionBlock(title: "Correspondences", bodyText: attributes.correspondences)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
            .navigationTitle("Planetary Hour")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onDone)
                        .fontWeight(.semibold)
                }
            }
            .confirmationDialog(
                "Save Planetary Hour to iCal?",
                isPresented: $showSaveConfirmation,
                titleVisibility: .visible
            ) {
                Button("Save (\(ReminderLeadTime.label(for: reminderMinutes)))") {
                    saveToCalendar()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Reminder will be set for \(ReminderLeadTime.label(for: reminderMinutes)).")
            }
        }
    }

    private func saveToCalendar() {
        Task {
            isSaving = true
            defer { isSaving = false }
            do {
                let dateLabel = attributes.date.formatted(date: .abbreviated, time: .omitted)
                try await calendarService.savePlanetaryHourEvent(
                    title: "\(attributes.planetName) Hour — \(dateLabel)",
                    planetName: attributes.planetName,
                    startDate: attributes.startTime,
                    endDate: attributes.endTime,
                    reminderMinutesBefore: TimeInterval(reminderMinutes)
                )
                resultMessage = "Saved with reminder: \(ReminderLeadTime.label(for: reminderMinutes))."
            } catch {
                resultMessage = error.localizedDescription
            }
        }
    }

    private func labeledTimeRow(label: String, time: Date) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .fontWeight(.semibold)
            Text(time.formatted(date: .omitted, time: .shortened))
        }
        .font(.subheadline)
    }

    private func sectionBlock(title: String, bodyText: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            Text(bodyText)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
