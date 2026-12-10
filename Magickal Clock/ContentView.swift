import SwiftUI
import CoreLocation

enum AppTab: Hashable {
    case hours, saved, guide, settings
}

struct ContentView: View {
    @StateObject private var locationManager = LocationManager()
    @State private var settings = ClockSettings(use24HourTime: false, rangeSeparator: "to")
    @State private var selectedTab: AppTab = .hours
    @State private var selectedDate: Date = Date()
    @State private var isShowingMapScreen = false

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                HoursScreenView(
                    location: $locationManager.currentLocation,
                    settings: $settings,
                    selectedDate: $selectedDate,
                    onOpenMapScreen: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            isShowingMapScreen = true
                        }
                    }
                )
                .tabItem {
                    Label("Hours", systemImage: "clock.fill")
                }
                .tag(AppTab.hours)

                Text("Saved Stub")
                    .tabItem {
                        Label("Saved", systemImage: "bookmark.fill")
                    }
                    .tag(AppTab.saved)

                Text("Guide Stub - v β.06")
                    .tabItem {
                        Label("Guide", systemImage: "book.closed.fill")
                    }
                    .tag(AppTab.guide)

                Text("Settings Stub")
                    .tabItem {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
                    .tag(AppTab.settings)
            }
            .tint(.black)

            if isShowingMapScreen {
                MapOverlayView(
                    selectedLocation: $locationManager.currentLocation,
                    isPresented: $isShowingMapScreen,
                    currentCoordinate: locationManager.deviceCoordinate,
                    resolvePlaceName: { coord in
                        let clLocation = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
                        return await locationManager.resolvePlaceName(for: clLocation) ?? "Selected Location"
                    }
                )
                .transition(.scale(scale: 0.95).combined(with: .opacity))
            }
        }
        .task {
            locationManager.requestInitialLocation()
        }
    }
}
