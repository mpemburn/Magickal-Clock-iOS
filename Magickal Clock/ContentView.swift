import SwiftUI
import CoreLocation

enum AppTab: Hashable {
    case hours, saved, guide, settings
}

struct ContentView: View {
    @StateObject private var locationManager = LocationManager()
    @StateObject private var savedStore = SavedItemsStore()
//    @State private var settings = ClockSettings(use24HourTime: false, rangeSeparator: "to")
    @State private var selectedTab: AppTab = .hours
    @State private var selectedDate: Date = Date()
    @State private var isShowingMapScreen = false
    @State private var isShowingDateScreen = false
    @State private var settings = ClockSettings()
    @State private var showingSettings = false
    
    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                HoursScreenView(
                    location: $locationManager.currentLocation,
                    settings: $settings,
                    selectedDate: $selectedDate,
                    savedStore: savedStore,
                    onOpenMapScreen: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            isShowingMapScreen = true
                        }
                    },
                    onOpenDateScreen: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            isShowingDateScreen = true
                        }
                    }
                )
                .tabItem {
                    Label("Hours", systemImage: "clock.fill")
                }
                .tag(AppTab.hours)

                SavedScreenView(
                    store: savedStore,
                    onSelectDay: { savedDay in
                        selectedDate = savedDay.date
                        selectedTab = .hours
                    },
                    onSelectLocation: { savedLocation in
                        locationManager.currentLocation = savedLocation.asClockLocation
                        selectedTab = .hours
                    }
                )
                .tabItem {
                    Label("Saved", systemImage: "bookmark.fill")
                }
                .tag(AppTab.saved)
                
                GuideView()
                    .tabItem {
                        Label("Guide", systemImage: "book.closed.fill")
                    }
                    .tag(AppTab.guide)
                
                SettingsView(settings: $settings)
                    .tabItem {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .tag(AppTab.settings)
            }
            .tint(.black)

            if isShowingMapScreen {
                MapOverlayView(
                    selectedLocation: $locationManager.currentLocation,
                    isPresented: $isShowingMapScreen,
                    currentCoordinate: locationManager.deviceCoordinate,
                    savedStore: savedStore,
                    resolvePlaceName: { coord in
                        let clLocation = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
                        return await locationManager.resolvePlaceName(for: clLocation) ?? "Selected Location"
                    }
                )
                .transition(.scale(scale: 0.95).combined(with: .opacity))
            }
            if isShowingDateScreen {
                DateOverlayView(
                    selectedDate: $selectedDate,
                    isPresented: $isShowingDateScreen,
                    timeZone: locationManager.currentLocation.timeZone,
                    coordinate: locationManager.currentLocation.coordinate
                )
                .transition(.scale(scale: 0.95).combined(with: .opacity))
            }
        }
        .task {
            locationManager.requestInitialLocation()
        }
    }
}
