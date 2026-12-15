import SwiftUI

struct SettingsView: View {
    @Binding var settings: ClockSettings

    var body: some View {
        NavigationStack {
            Form {
                Section("Time & Display") {
                    Toggle("24-Hour Time", isOn: $settings.use24HourTime)

                    Picker("Range Separator", selection: $settings.rangeSeparator) {
                        ForEach(ClockSettings.separatorOptions, id: \.self) { sep in
                            Text(sep).tag(sep)
                        }
                    }

                    Picker("Day / Night Row Style", selection: $settings.dayNightRowStyle) {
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

                Section {
                    Button("Reset to Defaults", role: .destructive) {
                        settings = ClockSettings()
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}