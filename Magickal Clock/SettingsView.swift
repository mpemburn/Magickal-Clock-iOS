import SwiftUI

struct SettingsView: View {
    @Binding var settings: ClockSettings
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
    }

    private var appBuild: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
    }
    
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
                
                Section("About") {
                    Link(destination: URL(string: "https://mpemburn.github.io/Magickal-Clock-iOS/")!) {
                        HStack {
                            Label("Support Page", systemImage: "safari")
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                                .foregroundStyle(.secondary)
                                .font(.footnote)
                        }
                    }
                }
                // Once we're out of Beta, remove the hard coded label and uncomment:
//                LabeledContent("Version", value: "\(appVersion).\(appBuild)")
//                        .foregroundStyle(.secondary)
                LabeledContent("Version", value: "β 1.4.0")
                        .foregroundStyle(.secondary)
            }
            .navigationTitle("Settings")
        }
    }
}
