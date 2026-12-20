import EventKit
import UIKit
import SwiftUI

struct CalendarOption: Identifiable, Hashable {
    let id: String
    let title: String
    let sourceTitle: String
}

struct SettingsView: View {
    @AppStorage(ReminderLeadTime.storageKey) private var reminderMinutes =
        ReminderLeadTime.defaultMinutes
    @AppStorage("planetaryCalendarIdentifier") private var selectedCalendarID =
        ""

    @State private var calendars: [CalendarOption] = []
    @State private var permissionDenied = false
    @Binding var settings: ClockSettings

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
            ?? "—"
    }

    private var appBuild: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Time & Display") {
                    Toggle("24-Hour Time", isOn: $settings.use24HourTime)

                    Picker(
                        "Range Separator",
                        selection: $settings.rangeSeparator
                    ) {
                        ForEach(ClockSettings.separatorOptions, id: \.self) {
                            sep in
                            Text(sep).tag(sep)
                        }
                    }

                    Picker(
                        "Day / Night Row Style",
                        selection: $settings.dayNightRowStyle
                    ) {
                        ForEach(DayNightRowStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }
                }

                Section("Language") {
                    Picker("App Language", selection: $settings.language) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }
                }

                Section("Calendar Reminders") {
                    Picker("Default Reminder", selection: $reminderMinutes) {
                        ForEach(ReminderLeadTime.options, id: \.self) {
                            minutes in
                            Text(ReminderLeadTime.label(for: minutes)).tag(
                                minutes
                            )
                        }
                    }

                    Picker(
                        "Target Calendar",
                        selection: $selectedCalendarID
                    ) {
                        Text("System Default").tag("")
                        ForEach(calendars) { cal in
                            Text("\(cal.title) (\(cal.sourceTitle))").tag(
                                cal.id
                            )
                        }
                    }
                }

                if permissionDenied {
                    Section {
                        VStack(spacing: 14) {
                            (
                                Text(permissionMessage)
                            )
                            .font(.body)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.primary)

                            Divider()

                            Button("Open App Privacy Settings") {
                                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                                UIApplication.shared.open(url)
                            }
                            .font(.title3)
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(.white))
                            .overlay(Capsule().stroke(.black, lineWidth: 1.5))
                            .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                    }
                }
                Section {
                    Button("Reset to Defaults", role: .destructive) {
                        settings = ClockSettings()
                    }
                }

                Section("About") {
                    Link(
                        destination: URL(
                            string:
                                "https://mpemburn.github.io/Magickal-Clock-iOS/"
                        )!
                    ) {
                        HStack {
                            Label("Support Page", systemImage: "safari")
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                                .foregroundStyle(.secondary)
                                .font(.footnote)
                        }
                    }

                    // Once we're out of Beta, remove the hard coded label and uncomment:
                    // LabeledContent("Version", value: "\(appVersion).\(appBuild)")
                    //     .foregroundStyle(.secondary)
                    LabeledContent("Version", value: "β 1.6.0")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .task {
                await loadCalendars()
            }.navigationTitle("Settings")
        }
    }

    private var permissionMessage: AttributedString {
        var message = AttributedString("You need to enable full Calendar access in ")
        var path = AttributedString("Settings > Privacy & Security > Calendars")
        path.inlinePresentationIntent = .stronglyEmphasized
        message.append(path)
        message.append(AttributedString(" to list all calendars."))
        return message
    }
    
    private func loadCalendars() async {
        let store = EKEventStore()
        var status = EKEventStore.authorizationStatus(for: .event)

        if status == .notDetermined {
            _ = try? await store.requestFullAccessToEvents()
            status = EKEventStore.authorizationStatus(for: .event)
        }

        guard status == .fullAccess else {
            permissionDenied = true
            return
        }

        permissionDenied = false
        calendars = store.calendars(for: .event)
            .filter(\.allowsContentModifications)
            .map {
                CalendarOption(
                    id: $0.calendarIdentifier,
                    title: $0.title,
                    sourceTitle: $0.source.title
                )
            }
            .sorted {
                $0.title.localizedCaseInsensitiveCompare($1.title)
                    == .orderedAscending
            }
    }
}
