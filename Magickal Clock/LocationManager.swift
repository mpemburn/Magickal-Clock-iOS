import Foundation
import CoreLocation
import Combine
import MapKit

@MainActor
final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var currentLocation: ClockLocation
    @Published var authorizationStatus: CLAuthorizationStatus
    @Published var deviceCoordinate: CLLocationCoordinate2D?

    private let manager = CLLocationManager()
    private var hasSetInitialGPSLocation = false

    init(
        // TODO: Create a prompt on first use: "Use this as your default location? Can be changed in Settings later."
        defaultLocation: ClockLocation = ClockLocation(
            name: "Locating...",
            coordinate: CLLocationCoordinate2D(latitude: 39.6396, longitude: -76.1986),
            timeZone: .current
        )
    ) {
        self.currentLocation = defaultLocation
        self.authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func requestInitialLocation() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            if currentLocation.name == "Locating..." {
                currentLocation.name = String(
                    format: "%.2f°, %.2f°",
                    currentLocation.coordinate.latitude,
                    currentLocation.coordinate.longitude
                )
            }
        }
    }

    /// Reverse-geocodes any coordinate (used both for initial GPS and Map picks)
    func resolvePlaceName(for location: CLLocation) async -> String? {
        guard let request = MKReverseGeocodingRequest(location: location) else {
            return nil
        }

        do {
            let mapItems = try await request.mapItems
            guard let item = mapItems.first else { return nil }
            return item.addressRepresentations?.cityWithContext ?? item.name
        } catch {
            return nil
        }
    }
    
    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorizationStatus = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        Task { @MainActor in
            let coord = latest.coordinate
            self.deviceCoordinate = coord

            guard !self.hasSetInitialGPSLocation else { return }
            self.hasSetInitialGPSLocation = true

            let name = await self.resolvePlaceName(for: latest)
            self.currentLocation = ClockLocation(
                name: name ?? "Current Location",
                coordinate: coord,
                timeZone: .current
            )
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            if self.currentLocation.name == "Locating..." {
                self.currentLocation.name = String(
                    format: "%.2f°, %.2f°",
                    self.currentLocation.coordinate.latitude,
                    self.currentLocation.coordinate.longitude
                )
            }
        }
    }
}
