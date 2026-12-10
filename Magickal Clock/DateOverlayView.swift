import SwiftUI

struct DateOverlayView: View {
    @Binding var selectedDate: Date
    @Binding var isPresented: Bool
    let timeZone: TimeZone
    let coordinate: CLLocationCoordinate2D
    var calculator: PlanetaryHourCalculator = PlanetaryHourCalculator()

    @State private var draftDate: Date

    init(
        selectedDate: Binding<Date>,
        isPresented: Binding<Bool>,
        timeZone: TimeZone,
        coordinate: CLLocationCoordinate2D
    ) {
        self._selectedDate = selectedDate
        self._isPresented = isPresented
        self.timeZone = timeZone
        self.coordinate = coordinate
        self._draftDate = State(initialValue: selectedDate.wrappedValue)
    }

    private var previewSchedule: PlanetarySchedule {
        calculator.generateSchedule(
            for: previewMoment,
            coordinate: coordinate,
            timeZone: timeZone
        )
    }

    /// Evaluates mid-day on the chosen calendar date in the target location's time zone
    /// so the preview reflects that date's daytime planetary ruler rather than pre-sunrise hours.
    private var previewMoment: Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let start = cal.startOfDay(for: draftDate)
        return cal.date(byAdding: .hour, value: 12, to: start) ?? draftDate
    }

    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.timeZone = timeZone
        formatter.dateFormat = "EEEE, MMM d, yyyy"
        return formatter
    }

    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.timeZone = timeZone
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }

    var body: some View {
        ZStack {
            Color.gray.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture {
                    dismiss()
                }

            VStack(spacing: 0) {
                headerBar

                DatePicker(
                    "Select Date",
                    selection: $draftDate,
                    displayedComponents: [.date]
                )
                .datePickerStyle(.graphical)
                .environment(\.timeZone, timeZone)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)

                previewStrip
                footerBar
            }
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 16, y: 8)
            .padding(.horizontal, 20)
        }
    }

    private var headerBar: some View {
        HStack {
            Button("Cancel") {
                dismiss()
            }
            .foregroundStyle(.secondary)

            Spacer()

            Text("Choose Date")
                .font(.headline)

            Spacer()

            Button("Done") {
                selectedDate = previewMoment
                dismiss()
            }
            .font(.headline)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    private var previewStrip: some View {
        HStack {
            Label("Sunrise: \(timeFormatter.string(from: previewSchedule.sunrise))", systemImage: "sunrise.fill")
            Spacer()
            Text("Ruler: \(previewSchedule.rulingPlanet.rawValue)")
                .fontWeight(.semibold)
        }
        .font(.subheadline)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.05))
    }

    private var footerBar: some View {
        HStack {
            Text(dateFormatter.string(from: draftDate))
                .font(.subheadline.weight(.medium))
                .lineLimit(1)

            Spacer()

            Button("Today") {
                withAnimation(.easeInOut(duration: 0.2)) {
                    draftDate = Date()
                }
            }
            .font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    private func dismiss() {
        withAnimation(.easeInOut(duration: 0.25)) {
            isPresented = false
        }
    }
}