import Foundation
import CoreLocation
import Combine
import SwiftUI

struct SavedDay: Identifiable, Codable, Equatable {
    let id: UUID
    let date: Date
    let rulingPlanet: Planet
    let timeZoneIdentifier: String

    init(id: UUID = UUID(), date: Date, rulingPlanet: Planet, timeZoneIdentifier: String) {
        self.id = id
        self.date = date
        self.rulingPlanet = rulingPlanet
        self.timeZoneIdentifier = timeZoneIdentifier
    }
}

struct SavedLocation: Identifiable, Codable, Equatable {
    let id: UUID
    let name: String
    let latitude: Double
    let longitude: Double
    let timeZoneIdentifier: String

    init(
        id: UUID = UUID(),
        name: String,
        latitude: Double,
        longitude: Double,
        timeZoneIdentifier: String = TimeZone.current.identifier
    ) {
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.timeZoneIdentifier = timeZoneIdentifier
    }

    init(clockLocation: ClockLocation) {
        self.id = UUID()
        self.name = clockLocation.name
        self.latitude = clockLocation.coordinate.latitude
        self.longitude = clockLocation.coordinate.longitude
        self.timeZoneIdentifier = clockLocation.timeZone.identifier
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? .current
    }

    // Matches `savedLocation.asClockLocation` in ContentView
    var asClockLocation: ClockLocation {
        ClockLocation(
            name: name,
            coordinate: coordinate,
            timeZone: timeZone
        )
    }
    
    var formattedCoordinates: String {
        let latDirection = latitude >= 0 ? "N" : "S"
        let lonDirection = longitude >= 0 ? "E" : "W"
        return String(
            format: "%.4f° %@, %.4f° %@",
            abs(latitude),
            latDirection,
            abs(longitude),
            lonDirection
        )
    }
}

@MainActor
final class SavedItemsStore: ObservableObject {
    @Published var savedDays: [SavedDay] = [] {
        didSet { save(savedDays, key: daysKey) }
    }

    @Published var savedLocations: [SavedLocation] = [] {
        didSet { save(savedLocations, key: locationsKey) }
    }

    private let daysKey = "MagickalClock.SavedDays.v1"
    private let locationsKey = "MagickalClock.SavedLocations.v1"

    init() {
        self.savedDays = load([SavedDay].self, key: daysKey) ?? []
        self.savedLocations = load([SavedLocation].self, key: locationsKey) ?? []
    }
    

    func toggleDay(date: Date, rulingPlanet: Planet, timeZone: TimeZone) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone

        if let index = savedDays.firstIndex(where: {
            cal.isDate($0.date, inSameDayAs: date) && $0.timeZoneIdentifier == timeZone.identifier
        }) {
            savedDays.remove(at: index)
        } else {
            savedDays.insert(
                SavedDay(date: date, rulingPlanet: rulingPlanet, timeZoneIdentifier: timeZone.identifier),
                at: 0
            )
        }
    }

    func isDaySaved(date: Date, timeZone: TimeZone) -> Bool {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return savedDays.contains {
            cal.isDate($0.date, inSameDayAs: date) && $0.timeZoneIdentifier == timeZone.identifier
        }
    }

    func toggleLocation(_ location: ClockLocation) {
        if let index = savedLocations.firstIndex(where: {
            $0.name == location.name &&
            abs($0.latitude - location.coordinate.latitude) < 0.0001 &&
            abs($0.longitude - location.coordinate.longitude) < 0.0001
        }) {
            savedLocations.remove(at: index)
        } else {
            savedLocations.insert(SavedLocation(clockLocation: location), at: 0)
        }
    }

    func isLocationSaved(_ location: ClockLocation) -> Bool {
        savedLocations.contains {
            $0.name == location.name &&
            abs($0.latitude - location.coordinate.latitude) < 0.00001 &&
            abs($0.longitude - location.coordinate.longitude) < 0.00001
        }
    }
    
    func deleteDays(at offsets: IndexSet) {
        savedDays.remove(atOffsets: offsets)
    }

    func deleteLocations(at offsets: IndexSet) {
        savedLocations.remove(atOffsets: offsets)
    }
    
    private func save<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
