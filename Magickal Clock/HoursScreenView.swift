import Combine
import CoreLocation
import SwiftUI

// MARK: - View-Layer Color Mapping

extension PlanetaryDay {
    fileprivate var headerBackgroundColor: Color {
        switch self {
        case .sunday: return Color(red: 0.98, green: 0.84, blue: 0.15)
        case .monday: return Color(red: 0.48, green: 0.22, blue: 0.68)
        case .tuesday: return Color(red: 0.82, green: 0.14, blue: 0.16)
        case .wednesday: return Color(red: 0.93, green: 0.48, blue: 0.12)
        case .thursday: return Color(red: 0.12, green: 0.38, blue: 0.78)
        case .friday: return Color(red: 0.14, green: 0.62, blue: 0.32)
        case .saturday: return Color.black
        }
    }

    fileprivate var headerForegroundColor: Color {
        switch self {
        case .sunday, .wednesday:
            return .black
        case .monday, .tuesday, .thursday, .friday, .saturday:
            return .white
        }
    }
}

// MARK: - Hours Screen View

struct HoursScreenView: View {
    @Binding var location: ClockLocation
    @Binding var settings: ClockSettings
    @Binding var selectedDate: Date
    @ObservedObject var savedStore: SavedItemsStore
    @State private var showingUnsaveConfirmation = false
    @State private var showSavedToast = false
    @State private var currentHourID: Int?
    @State private var selectedHourDetail: SelectedHourDetail?
    var calculator: PlanetaryHourCalculator = PlanetaryHourCalculator()
    var onOpenMapScreen: () -> Void
    var onOpenDateScreen: () -> Void

    @State private var now = Date()
    @Environment(\.scenePhase) private var scenePhase
    private let timer = Timer.publish(every: 15, on: .main, in: .common)
        .autoconnect()

    private var locationCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = location.timeZone
        return cal
    }

    private var isCurrentDaySaved: Bool {
        savedStore.isDaySaved(date: selectedDate, timeZone: location.timeZone)
    }

    private var isViewingToday: Bool {
        locationCalendar.isDate(selectedDate, inSameDayAs: now)
    }

    private var schedule: PlanetarySchedule {
        let targetDate = isViewingToday ? now : selectedDate
        return calculator.generateSchedule(
            for: targetDate,
            coordinate: location.coordinate,
            timeZone: location.timeZone
        )
    }

    private var topBarDateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.timeZone = location.timeZone
        formatter.dateFormat = "EEEE, MMM d, yyyy"
        return formatter
    }

    private var appHeaderView: some View {
        HStack(spacing: 16) {
            Spacer()

            Text(topBarDateFormatter.string(from: selectedDate))
                .font(.headline)
                .lineLimit(1)

            Button {
                if isCurrentDaySaved {
                    showingUnsaveConfirmation = true
                } else {
                    savedStore.toggleDay(
                        date: selectedDate,
                        rulingPlanet: schedule.rulingPlanet,
                        timeZone: location.timeZone
                    )
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showSavedToast = true
                    }
                    Task {
                        try? await Task.sleep(for: .milliseconds(1500))
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showSavedToast = false
                        }
                    }
                }
            } label: {
                Image(
                    systemName: isCurrentDaySaved ? "bookmark.fill" : "bookmark"
                )
                .font(.title3)
                .foregroundStyle(isCurrentDaySaved ? .blue : .primary)
            }
            .accessibilityLabel(
                isCurrentDaySaved ? "Remove Saved Day" : "Save Day"
            )
            .popover(
                isPresented: $showingUnsaveConfirmation,
                arrowEdge: .top
            ) {
                VStack(spacing: 12) {
                    Text("Remove Saved Day?")
                        .font(.headline)

                    Text(
                        "Remove \(topBarDateFormatter.string(from: selectedDate)) from Saved Days?"
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                    Button("Remove", role: .destructive) {
                        savedStore.toggleDay(
                            date: selectedDate,
                            rulingPlanet: schedule.rulingPlanet,
                            timeZone: location.timeZone
                        )
                        showingUnsaveConfirmation = false
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red.opacity(0.15))
                    .foregroundStyle(.red)
                }
                .padding()
                .frame(width: 240)
                .presentationCompactAdaptation(.popover)
            }

            Button(action: onOpenDateScreen) {
                Image(systemName: "calendar")
                    .font(.title3)
            }
            .accessibilityLabel("Select Date")
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(white: 0.95))
    }

    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.timeZone = location.timeZone
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        formatter.locale = Locale(
            identifier: settings.use24HourTime ? "en_GB" : "en_US"
        )
        return formatter
    }

    var body: some View {
        VStack(spacing: 0) {
            appHeaderView
            headerView
            hoursListView
            footerView
        }
        .sheet(item: $selectedHourDetail) { detail in
            let comps = Calendar.current.dateComponents([.year, .month, .day], from: detail.date)
            let moonPhase = SimpleMoonPhase.phase(
                year: comps.year ?? 2026,
                month: comps.month ?? 12,
                day: comps.day ?? 16
            )

            PlanetDetailSheet(
                planet: detail.hour.planet,
                date: detail.date,
                startTime: detail.hour.startTime,
                endTime: detail.hour.endTime,
                moonPhase: moonPhase
            )
        }
        .onReceive(timer) { tick in
            now = tick
            let activeID = schedule.hours.first(where: {
                $0.isCurrent(at: tick)
            })?.id
            if activeID != currentHourID {
                currentHourID = activeID
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                let current = Date()
                now = current
                var locationCal = Calendar(identifier: .gregorian)
                locationCal.timeZone = location.timeZone
                if !locationCal.isDate(selectedDate, inSameDayAs: current) {
                    selectedDate = current
                }
                currentHourID =
                    schedule.hours.first(where: { $0.isCurrent(at: current) })?
                    .id
            }
        }
        .overlay(alignment: .top) {
            if showSavedToast {
                Label("Saved", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.black.opacity(0.82), in: Capsule())
                    .padding(.top, 99)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
    }

    private var headerView: some View {
        HStack {
            Text("Sunrise: \(timeFormatter.string(from: schedule.sunrise))")
                .frame(maxWidth: .infinity, alignment: .leading)

            Text("Ruler: \(schedule.rulingPlanet.rawValue)")
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity, alignment: .center)

            Text("(\(schedule.dayHourMinutes) min/hr)")
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .font(.subheadline)
        .foregroundColor(schedule.planetaryDay.headerForegroundColor)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(schedule.planetaryDay.headerBackgroundColor)
    }

    private var hoursListView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 1) {
                    ForEach(schedule.hours) { hour in
                        PlanetaryHourRow(
                            hour: hour,
                            isCurrent: isViewingToday
                                && hour.isCurrent(at: now),
                            timeFormatter: timeFormatter,
                            separator: settings.rangeSeparator,
                            rowStyle: settings.dayNightRowStyle
                        )
                        .id(hour.id)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedHourDetail = SelectedHourDetail(
                                id: hour.id,
                                hour: hour,
                                date: selectedDate
                            )
                        }
                    }
                }
            }
            .background(Color(white: 0.92))
            .onAppear {
                let activeID = schedule.hours.first(where: {
                    $0.isCurrent(at: now)
                })?.id
                currentHourID = activeID
                scrollToActiveHour(id: activeID, using: proxy, animated: false)
            }
            .onChange(of: currentHourID) { _, newID in
                scrollToActiveHour(id: newID, using: proxy, animated: true)
            }
            .onChange(of: location) { _, _ in
                let activeID = schedule.hours.first(where: {
                    $0.isCurrent(at: now)
                })?.id
                currentHourID = activeID
                scrollToActiveHour(id: activeID, using: proxy, animated: true)
            }
            .onChange(of: selectedDate) { _, _ in
                let activeID = schedule.hours.first(where: {
                    $0.isCurrent(at: now)
                })?.id
                currentHourID = activeID
                scrollToActiveHour(id: activeID, using: proxy, animated: true)
            }
        }
    }

    private func scrollToActiveHour(
        id: Int?,
        using proxy: ScrollViewProxy,
        animated: Bool
    ) {
        guard let targetID = id else { return }
        if animated {
            withAnimation(.easeInOut(duration: 0.35)) {
                proxy.scrollTo(targetID, anchor: .center)
            }
        } else {
            proxy.scrollTo(targetID, anchor: .center)
        }
    }

    private var footerView: some View {
        HStack(spacing: 10) {
            Text(location.name)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(location.formattedCoordinates)
                .font(.caption.monospacedDigit())
                .foregroundColor(.secondary)
                .lineLimit(1)

            Button(action: onOpenMapScreen) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.title3)
                    .foregroundColor(.accentColor)
                    .padding(6)
                    .background(Color.accentColor.opacity(0.12))
                    .clipShape(Circle())
            }
            .accessibilityLabel("Open Map Screen")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .overlay(Divider(), alignment: .top)
    }
}

// MARK: - Subviews

private struct SelectedHourDetail: Identifiable {
    let id: Int
    let hour: PlanetaryHour
    let date: Date
}

private struct PlanetaryHourRow: View {
    let hour: PlanetaryHour
    let isCurrent: Bool
    let timeFormatter: DateFormatter
    let separator: String
    let rowStyle: DayNightRowStyle

    private var foregroundColor: Color {
        if isCurrent { return .white }
        switch rowStyle {
        case .activeHourOnly:
            return .primary
        case .fullShading, .subtleTint, .highContrastFlat:
            return hour.isDaytime ? .black : .white
        }
    }

    @ViewBuilder
    private var rowBackground: some View {
        if isCurrent {
            Color.blue
        } else {
            switch rowStyle {
            case .fullShading:
                if hour.isDaytime {
                    LinearGradient(
                        colors: [Color(white: 0.88), Color.white],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                } else {
                    Color.black
                }
            case .subtleTint:
                if hour.isDaytime {
                    Color(red: 0.99, green: 0.98, blue: 0.94)
                } else {
                    Color(white: 0.14)
                }
            case .highContrastFlat:
                hour.isDaytime ? Color.white : Color.black
            case .activeHourOnly:
                Color(white: 0.96)
            }
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Text(hour.planet.rawValue)
                .font(.title2.weight(isCurrent ? .bold : .medium))
                .lineLimit(1)
                .frame(width: 98, alignment: .leading)

            HStack(spacing: 4) {
                Text(timeFormatter.string(from: hour.startTime))
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(separator)
                    .frame(width: 26, alignment: .center)

                Text(timeFormatter.string(from: hour.endTime))
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.body.monospacedDigit())
            .lineLimit(1)
            .padding(.trailing, 8)

            PlanetGlyphView(planet: hour.planet, tint: foregroundColor)
                .frame(width: 32, height: 32)
        }
        .foregroundColor(foregroundColor)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(rowBackground)
    }
}

private struct PlanetGlyphView: View {
    let planet: Planet
    let tint: Color

    var body: some View {
        Image(planet.svgAssetName)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundColor(tint)
    }
}

private struct PlanetDetailSheet: View {
    let planet: Planet
    let date: Date
    let startTime: Date
    let endTime: Date
    let moonPhase: SimpleMoonPhase

    @Environment(\.dismiss) private var dismiss
    @AppStorage(ReminderLeadTime.storageKey) private var reminderMinutes = ReminderLeadTime.defaultMinutes
    @AppStorage("planetaryCalendarIdentifier") private var selectedCalendarID = ""
    @State private var calendarService = PlanetaryCalendarService()
    @State private var showSaveConfirmation = false
    @State private var resultMessage: String?
    @State private var isSaving = false

    var body: some View {
        let info = planet.attributes(
            for: date,
            startTime: startTime,
            endTime: endTime,
            moonPhase: moonPhase
        )

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(info.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day().year()))
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .center)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text("Start:").fontWeight(.semibold)
                            Text(info.startTime.formatted(date: .omitted, time: .shortened))
                        }
                        HStack(spacing: 6) {
                            Text("End:").fontWeight(.semibold)
                            Text(info.endTime.formatted(date: .omitted, time: .shortened))
                        }
                        HStack(spacing: 8) {
                            Text("Moon:").fontWeight(.semibold)
                            Text(info.moonPhase.displayTitle)
                            Text(info.moonPhase.emoji)
                        }
                        HStack(spacing: 6) {
                            Text("Days until Full Moon:").fontWeight(.semibold)
                            Text("\(info.moonPhase.daysUntilFullMoon)")
                        }
                    }
                    .font(.subheadline)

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
                    
                    HStack(spacing: 12) {
                        PlanetGlyphView(planet: planet, tint: .primary)
                            .frame(width: 34, height: 34)
                        Text(planet.rawValue)
                            .font(.largeTitle.bold())
                    }

                    detailSection(title: "Overview", text: info.overview)
                    detailSection(title: "Planetary Nature and Qualities", text: info.natureAndQualities)
                    detailSection(title: "Correspondences", text: info.correspondences)
                }
                .padding()
            }
            .navigationTitle("Planetary Hour")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog(
                "Save Planetary Hour to Calendar?",
                isPresented: $showSaveConfirmation,
                titleVisibility: .visible
            ) {
                Button("Save (\(ReminderLeadTime.label(for: reminderMinutes)))") {
                    saveToCalendar(info: info)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Reminder will be set for \(ReminderLeadTime.label(for: reminderMinutes)).")
            }
        }
    }

    private func saveToCalendar(info: PlanetaryAttributes) {
        Task {
            isSaving = true
            defer { isSaving = false }
            do {
                let dateLabel = info.date.formatted(date: .abbreviated, time: .omitted)
                try await calendarService.savePlanetaryHourEvent(
                    title: "\(planet.rawValue) Hour — \(dateLabel)",
                    planetName: planet.rawValue,
                    startDate: info.startTime,
                    endDate: info.endTime,
                    reminderMinutesBefore: TimeInterval(reminderMinutes),
                    calendarIdentifier: selectedCalendarID.isEmpty ? nil : selectedCalendarID
                )
                resultMessage = "Saved with reminder: \(ReminderLeadTime.label(for: reminderMinutes))."
            } catch {
                resultMessage = error.localizedDescription
            }
        }
    }

    private func detailSection(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            Text(text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
