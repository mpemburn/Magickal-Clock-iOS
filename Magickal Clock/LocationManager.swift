import Foundation
import CoreLocation
import Combine

@MainActor
final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var currentLocation: ClockLocation
    @Published var authorizationStatus: CLAuthorizationStatus

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var hasSetInitialGPSLocation = false

    init(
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
    func resolvePlaceName(for coordinate: CLLocationCoordinate2D) async -> String {
        let clLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(clLocation)
            if let place = placemarks.first {
                let parts = [place.locality ?? place.subAdministrativeArea, place.administrativeArea ?? place.country]
                    .compactMap { $0 }
                if !parts.isEmpty {
                    return parts.joined(separator: ", ")
                }
                if let name = place.name {
                    return name
                }
            }
        } catch {
            // Fall back to formatted coordinates
        }
        return String(format: "%.2f°, %.2f°", coordinate.latitude, coordinate.longitude)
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
            guard !self.hasSetInitialGPSLocation else { return }
            self.hasSetInitialGPSLocation = true

            let coord = latest.coordinate
            let name = await self.resolvePlaceName(for: coord)
            self.currentLocation = ClockLocation(
                name: name,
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
