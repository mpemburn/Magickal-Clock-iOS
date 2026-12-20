import MapKit
import SwiftUI

struct MapOverlayView: View {
    @Binding var selectedLocation: ClockLocation
    @Binding var isPresented: Bool
    @ObservedObject var savedStore: SavedItemsStore
    let currentCoordinate: CLLocationCoordinate2D?
    let resolvePlaceName: (CLLocationCoordinate2D) async -> String

    @State private var cameraPosition: MapCameraPosition
    @State private var currentRegion: MKCoordinateRegion
    @State private var pinnedCoordinate: CLLocationCoordinate2D
    @State private var previewName: String
    @State private var previewTimeZone: TimeZone
    @State private var isResolvingName = false

    @State private var searchText = ""
    @State private var searchResults: [MKMapItem] = []
    @State private var isSearching = false
    @State private var draftLocation: ClockLocation?
    @State private var showSavedBanner = false
    @State private var showRemoveConfirmation = false

    private var isCurrentLocationSaved: Bool {
        savedStore.isLocationSaved(selectedLocation)
    }

    private var previewLocation: ClockLocation {
        ClockLocation(
            name: previewName,
            coordinate: pinnedCoordinate,
            timeZone: previewTimeZone
        )
    }

    init(
        selectedLocation: Binding<ClockLocation>,
        isPresented: Binding<Bool>,
        currentCoordinate: CLLocationCoordinate2D? = nil,
        savedStore: SavedItemsStore,
        resolvePlaceName: @escaping (CLLocationCoordinate2D) async -> String
    ) {
        self._selectedLocation = selectedLocation
        self._isPresented = isPresented
        self.currentCoordinate = currentCoordinate
        self._savedStore = ObservedObject(wrappedValue: savedStore)
        self.resolvePlaceName = resolvePlaceName

        let initialCoord = selectedLocation.wrappedValue.coordinate
        let initialRegion = MKCoordinateRegion(
            center: initialCoord,
            span: MKCoordinateSpan(latitudeDelta: 0.25, longitudeDelta: 0.25)
        )
        self._pinnedCoordinate = State(initialValue: initialCoord)
        self._previewName = State(
            initialValue: selectedLocation.wrappedValue.name
        )
        self._previewTimeZone = State(
            initialValue: selectedLocation.wrappedValue.timeZone
        )
        self._currentRegion = State(initialValue: initialRegion)
        self._cameraPosition = State(initialValue: .region(initialRegion))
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
                searchBar
                searchResultsList

                ZStack(alignment: .bottomTrailing) {
                    MapReader { proxy in
                        Map(position: $cameraPosition) {
                            Marker(previewName, coordinate: pinnedCoordinate)
                                .tint(.red)
                        }
                        .mapControls {
                            MapCompass()
                            MapScaleView()
                            //MapUserLocationButton()
                            MapPitchToggle()
                        }
                        .onMapCameraChange(frequency: .onEnd) { context in
                            currentRegion = context.region
                        }
                        .onTapGesture { screenPoint in
                            if let coord = proxy.convert(
                                screenPoint,
                                from: .local
                            ) {
                                updatePin(
                                    to: coord,
                                    customName: nil,
                                    timeZone: .current
                                )
                            }
                        }
                    }
                    VStack(spacing: 10) {
                        Button {
                            goToCurrentLocation()
                        } label: {
                            Image(systemName: "location.fill")
                                .font(.headline)
                                .frame(width: 36, height: 36)
                        }
                        //.disabled(currentCoordinate == nil)
                        .foregroundStyle(
                            currentCoordinate == nil ? .secondary : .primary
                        )
                        .background(.regularMaterial)
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 10,
                                style: .continuous
                            )
                        )
                        .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
                        .accessibilityLabel("Use Current Location")

                        zoomControls
                    }
                    .padding(.trailing, 12)
                    .padding(.bottom, 12)
                }

                footerBar
            }
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 16, y: 8)
            .padding(.horizontal, 20)
            .padding(.vertical, 48)
        }
    }

    private var zoomControls: some View {
        VStack(spacing: 0) {
            Button {
                zoom(by: 0.5)
            } label: {
                Image(systemName: "plus")
                    .font(.headline)
                    .frame(width: 36, height: 36)
            }

            Divider()
                .frame(width: 28)

            Button {
                zoom(by: 2.0)
            } label: {
                Image(systemName: "minus")
                    .font(.headline)
                    .frame(width: 36, height: 36)
            }
        }
        .foregroundStyle(.primary)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
    }

    private var headerBar: some View {
        HStack(spacing: 12) {
            Text("Choose Location")
                .font(.headline)

            Spacer()

            Button {
                if savedStore.isLocationSaved(previewLocation) {
                    showRemoveConfirmation = true
                } else {
                    savedStore.toggleLocation(previewLocation)
                    showSavedBanner = true
                }
            } label: {
                let isSaved = savedStore.isLocationSaved(previewLocation)
                Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                    .font(.title3)
            }
            .padding(.trailing, 0)
            .confirmationDialog(
                "Remove Saved Location?",
                isPresented: $showRemoveConfirmation,
                titleVisibility: .visible
            ) {
                Button("Remove Location", role: .destructive) {
                    savedStore.toggleLocation(previewLocation)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(
                    "Remove \(previewLocation.name) from your saved locations?"
                )
            }
            .overlay(alignment: .top) {
                if showSavedBanner {
                    Label("Saved", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .fixedSize()
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.88), in: Capsule())
                        .padding(.top, -5)
                        .padding(.trailing, 130)
                        .zIndex(100)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                        .task {
                            try? await Task.sleep(for: .milliseconds(1500))
                            withAnimation(.easeOut(duration: 0.2)) {
                                showSavedBanner = false
                            }
                        }
                }
            }
            .animation(.easeInOut(duration: 0.2), value: showSavedBanner)

            Button("Done") {
                selectedLocation = previewLocation
                isPresented = false
                dismiss()
            }
            .font(.headline)
            .disabled(isResolvingName)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }
    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            TextField("Search city, address, or place", text: $searchText)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit {
                    performSearch()
                }

            if isSearching {
                ProgressView()
                    .controlSize(.small)
            } else if !searchText.isEmpty {
                Button {
                    searchText = ""
                    searchResults = []
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }

    @ViewBuilder
    private var searchResultsList: some View {
        if !searchResults.isEmpty {
            VStack(spacing: 0) {
                ForEach(searchResults.prefix(5), id: \.self) { item in
                    Button {
                        selectSearchResult(item)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name ?? "Selected Place")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)

                            if let subtitle = item.addressRepresentations?
                                .fullAddress(
                                    includingRegion: true,
                                    singleLine: true
                                )
                            {
                                Text(subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                    }
                    Divider()
                }
            }
            .background(.background)
        }
    }

    private var footerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(isResolvingName ? "Looking up place..." : previewName)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)

                Text(formatCoordinates(pinnedCoordinate))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("Tap map to drop pin")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private func zoom(by factor: Double) {
        let newLatDelta = min(
            max(currentRegion.span.latitudeDelta * factor, 0.002),
            120.0
        )
        let newLonDelta = min(
            max(currentRegion.span.longitudeDelta * factor, 0.002),
            120.0
        )
        let updatedRegion = MKCoordinateRegion(
            center: currentRegion.center,
            span: MKCoordinateSpan(
                latitudeDelta: newLatDelta,
                longitudeDelta: newLonDelta
            )
        )
        withAnimation(.easeInOut(duration: 0.2)) {
            currentRegion = updatedRegion
            cameraPosition = .region(updatedRegion)
        }
    }

    private func performSearch() {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }

        isSearching = true
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.region = currentRegion

        Task {
            do {
                let search = MKLocalSearch(request: request)
                let response = try await search.start()
                searchResults = response.mapItems
            } catch {
                searchResults = []
            }
            isSearching = false
        }
    }

    private func selectSearchResult(_ item: MKMapItem) {
        let coord = item.location.coordinate
        let newRegion = MKCoordinateRegion(
            center: coord,
            span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
        )

        let resolvedTZ: TimeZone
        if let tz = item.timeZone {
            resolvedTZ = tz
        } else if item.addressRepresentations?.regionName == "Spain" {
            resolvedTZ = TimeZone(identifier: "Europe/Madrid") ?? .current
        } else {
            resolvedTZ = .current
        }

        currentRegion = newRegion
        cameraPosition = .region(newRegion)
        pinnedCoordinate = coord
        previewName = item.name ?? "Selected Place"
        previewTimeZone = resolvedTZ
        searchResults = []
    }

    private func goToCurrentLocation() {
        guard let coord = currentCoordinate else { return }

        let newRegion = MKCoordinateRegion(
            center: coord,
            span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
        )
        currentRegion = newRegion
        withAnimation(.easeInOut(duration: 0.25)) {
            cameraPosition = .region(newRegion)
        }
        updatePin(to: coord, customName: nil, timeZone: .current)
    }

    private func updatePin(
        to coordinate: CLLocationCoordinate2D,
        customName: String?,
        timeZone: TimeZone
    ) {
        pinnedCoordinate = coordinate
        previewTimeZone = timeZone
        if let customName {
            previewName = customName
            return
        }

        isResolvingName = true
        Task {
            let name = await resolvePlaceName(coordinate)
            previewName = name
            isResolvingName = false
        }
    }

    private func formatCoordinates(_ coord: CLLocationCoordinate2D) -> String {
        let latDir = coord.latitude >= 0 ? "N" : "S"
        let lonDir = coord.longitude >= 0 ? "E" : "W"
        return String(
            format: "%.4f° %@, %.4f° %@",
            abs(coord.latitude),
            latDir,
            abs(coord.longitude),
            lonDir
        )
    }

    private func useCurrentLocation(_ location: ClockLocation) {
        let region = MKCoordinateRegion(
            center: location.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
        )
        currentRegion = region
        cameraPosition = .region(region)
        pinnedCoordinate = location.coordinate
        previewName = location.name
        previewTimeZone = location.timeZone
    }

    private func dismiss() {
        withAnimation(.easeInOut(duration: 0.25)) {
            isPresented = false
        }
    }
}
