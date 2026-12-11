import SwiftUI

private enum SavedSection: String, CaseIterable {
    case days = "Days"
    case locations = "Locations"
}

struct SavedScreenView: View {
    @ObservedObject var store: SavedItemsStore
    var onSelectDay: (SavedDay) -> Void
    var onSelectLocation: (SavedLocation) -> Void

    @State private var selectedSection: SavedSection = .days

    var body: some View {
        VStack(spacing: 0) {
            sectionSwitcher
            Divider()

            switch selectedSection {
            case .days:
                daysList
            case .locations:
                locationsList
            }
        }
    }

    private var sectionSwitcher: some View {
        HStack(spacing: 0) {
            ForEach(SavedSection.allCases, id: \.self) { section in
                let isSelected = selectedSection == section
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedSection = section
                    }
                } label: {
                    VStack(spacing: 8) {
                        Text(section.rawValue)
                            .font(.headline.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? .primary : .secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 12)

                        Rectangle()
                            .fill(isSelected ? Color.primary : Color.clear)
                            .frame(height: 2)
                    }
                }
            }
        }
        .background(.background)
    }

    private var daysList: some View {
        List {
            ForEach(store.savedDays) { item in
                Button {
                    onSelectDay(item)
                } label: {
                    HStack {
                        Text(formattedDay(item))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(item.rulingPlanet.rawValue)
                            .frame(width: 110, alignment: .center)
                    }
                    .font(.body)
                    .foregroundStyle(.primary)
                }
            }
            .onDelete(perform: store.deleteDays)
        }
        .listStyle(.plain)
        .overlay {
            if store.savedDays.isEmpty {
                ContentUnavailableView(
                    "No Saved Days",
                    systemImage: "calendar.badge.plus",
                    description: Text("Tap the bookmark button on the Hours screen to save a day.")
                )
            }
        }
    }

    private var locationsList: some View {
        List {
            ForEach(store.savedLocations) { item in
                Button {
                    onSelectLocation(item)
                } label: {
                    HStack {
                        Text(item.name)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(item.formattedCoordinates)
                            .font(.subheadline.monospacedDigit())
                            .lineLimit(1)
                    }
                    .foregroundStyle(.primary)
                }
            }
            .onDelete(perform: store.deleteLocations)
        }
        .listStyle(.plain)
        .overlay {
            if store.savedLocations.isEmpty {
                ContentUnavailableView(
                    "No Saved Locations",
                    systemImage: "mappin.slash",
                    description: Text("Save a location to jump back to it anytime.")
                )
            }
        }
    }

    private func formattedDay(_ item: SavedDay) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = TimeZone(identifier: item.timeZoneIdentifier) ?? .current
        formatter.dateFormat = "EEEE MMMM d, yyyy"
        return formatter.string(from: item.date)
    }
}