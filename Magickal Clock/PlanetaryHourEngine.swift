import Foundation
import CoreLocation

// MARK: - Domain Models

enum Planet: String, CaseIterable, Identifiable, Codable {
    case sun = "Sun"
    case venus = "Venus"
    case mercury = "Mercury"
    case moon = "Moon"
    case saturn = "Saturn"
    case jupiter = "Jupiter"
    case mars = "Mars"

    var id: String { rawValue }

    static let chaldeanOrder: [Planet] = [
        .sun, .venus, .mercury, .moon, .saturn, .jupiter, .mars
    ]

    var next: Planet {
        guard let index = Self.chaldeanOrder.firstIndex(of: self) else { return .sun }
        return Self.chaldeanOrder[(index + 1) % Self.chaldeanOrder.count]
    }


    var assetName: String {
        switch self {
        case .saturn:  "saturn"
        case .jupiter: "jupiter"
        case .mars:    "mars"
        case .sun:     "sun"
        case .venus:   "venus"
        case .mercury: "mercury"
        case .moon:    "moon"
        }
    }
    
    var fallbackSymbol: String {
        switch self {
        case .sun:     return "☉"
        case .venus:   return "♀"
        case .mercury: return "☿"
        case .moon:    return "☽"
        case .saturn:  return "♄"
        case .jupiter: return "♃"
        case .mars:    return "♂"
        }
    }
    
    var svgAssetName: String { assetName }

}

enum PlanetaryDay: Int {
    case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday

    var rulingPlanet: Planet {
        switch self {
        case .sunday:    return .sun
        case .monday:    return .moon
        case .tuesday:   return .mars
        case .wednesday: return .mercury
        case .thursday:  return .jupiter
        case .friday:    return .venus
        case .saturday:  return .saturn
        }
    }
}

struct PlanetaryHour: Identifiable, Equatable {
    let id: Int
    let planet: Planet
    let startTime: Date
    let endTime: Date
    let isDaytime: Bool

    func isCurrent(at date: Date) -> Bool {
        date >= startTime && date < endTime
    }
}

struct PlanetarySchedule: Equatable {
    let sunrise: Date
    let sunset: Date
    let dayHourMinutes: Int
    let rulingPlanet: Planet
    let planetaryDay: PlanetaryDay
    let hours: [PlanetaryHour]
}


struct ClockLocation: Equatable {
    var name: String
    var coordinate: CLLocationCoordinate2D
    var timeZone: TimeZone = .current

    static func == (lhs: ClockLocation, rhs: ClockLocation) -> Bool {
        lhs.name == rhs.name &&
        lhs.coordinate.latitude == rhs.coordinate.latitude &&
        lhs.coordinate.longitude == rhs.coordinate.longitude &&
        lhs.timeZone.identifier == rhs.timeZone.identifier
    }

    var formattedCoordinates: String {
        let latDir = coordinate.latitude >= 0 ? "N" : "S"
        let lonDir = coordinate.longitude >= 0 ? "E" : "W"
        return String(
            format: "%.4f° %@, %.4f° %@",
            abs(coordinate.latitude),
            latDir,
            coordinate.longitude,
            lonDir
        )
    }
}

// MARK: - Calculation Engine

struct PlanetaryHourCalculator {
    func generateSchedule(
        for date: Date,
        coordinate: CLLocationCoordinate2D,
        timeZone: TimeZone = .current
    ) -> PlanetarySchedule {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone

        let startOfDay = cal.startOfDay(for: date)
        let nextDay = cal.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay

        let todaySun = solarTimes(for: startOfDay, coordinate: coordinate, calendar: cal)
        let tomorrowSun = solarTimes(for: nextDay, coordinate: coordinate, calendar: cal)

        let isBeforeSunrise = date < todaySun.sunrise
        let effectiveDate = isBeforeSunrise
            ? (cal.date(byAdding: .day, value: -1, to: startOfDay) ?? startOfDay)
            : startOfDay

        let weekday = cal.component(.weekday, from: effectiveDate)
        let planetaryDay = PlanetaryDay(rawValue: weekday) ?? .sunday
        let ruler = planetaryDay.rulingPlanet

        let activeSun = isBeforeSunrise
            ? solarTimes(for: effectiveDate, coordinate: coordinate, calendar: cal)
            : todaySun
        let followingSunrise = isBeforeSunrise
            ? todaySun.sunrise
            : tomorrowSun.sunrise

        let dayInterval = activeSun.sunset.timeIntervalSince(activeSun.sunrise)
        let daySegment = dayInterval / 12.0
        let dayMinutes = Int(round(daySegment / 60.0))

        let nightInterval = followingSunrise.timeIntervalSince(activeSun.sunset)
        let nightSegment = nightInterval / 12.0

        var hours: [PlanetaryHour] = []
        hours.reserveCapacity(24)

        var currentPlanet = ruler

        for i in 0..<12 {
            let start = activeSun.sunrise.addingTimeInterval(Double(i) * daySegment)
            let end = activeSun.sunrise.addingTimeInterval(Double(i + 1) * daySegment)
            hours.append(PlanetaryHour(
                id: i,
                planet: currentPlanet,
                startTime: start,
                endTime: end,
                isDaytime: true
            ))
            currentPlanet = currentPlanet.next
        }

        for i in 0..<12 {
            let start = activeSun.sunset.addingTimeInterval(Double(i) * nightSegment)
            let end = activeSun.sunset.addingTimeInterval(Double(i + 1) * nightSegment)
            hours.append(PlanetaryHour(
                id: i + 12,
                planet: currentPlanet,
                startTime: start,
                endTime: end,
                isDaytime: false
            ))
            currentPlanet = currentPlanet.next
        }

        return PlanetarySchedule(
            sunrise: activeSun.sunrise,
            sunset: activeSun.sunset,
            dayHourMinutes: dayMinutes,
            rulingPlanet: ruler,
            planetaryDay: planetaryDay,
            hours: hours
        )
    }

    private func solarTimes(
        for dayStart: Date,
        coordinate: CLLocationCoordinate2D,
        calendar: Calendar
    ) -> (sunrise: Date, sunset: Date) {
        let dayOfYear = Double(calendar.ordinality(of: .day, in: .year, for: dayStart) ?? 1)
        let rad = Double.pi / 180.0
        let deg = 180.0 / Double.pi
        let lngHour = coordinate.longitude / 15.0

        func calcTime(isSunrise: Bool) -> Date {
            let t = dayOfYear + ((isSunrise ? 6.0 : 18.0) - lngHour) / 24.0
            let m = (0.9856 * t) - 3.289

            var l = m + (1.916 * sin(m * rad)) + (0.020 * sin(2 * m * rad)) + 282.634
            l = l.truncatingRemainder(dividingBy: 360.0)
            if l < 0 { l += 360.0 }

            var ra = deg * atan(0.91764 * tan(l * rad))
            ra = ra.truncatingRemainder(dividingBy: 360.0)
            if ra < 0 { ra += 360.0 }

            let lQuadrant = floor(l / 90.0) * 90.0
            let raQuadrant = floor(ra / 90.0) * 90.0
            ra = (ra + (lQuadrant - raQuadrant)) / 15.0

            let sinDec = 0.39782 * sin(l * rad)
            let cosDec = cos(asin(sinDec))
            let cosH = (cos(90.833 * rad) - (sinDec * sin(coordinate.latitude * rad))) /
                       (cosDec * cos(coordinate.latitude * rad))

            let clampedCosH = min(max(cosH, -1.0), 1.0)
            var h = isSunrise ? (360.0 - deg * acos(clampedCosH)) : (deg * acos(clampedCosH))
            h /= 15.0

            let localMeanTime = h + ra - (0.06571 * t) - 6.622
            var utcHours = (localMeanTime - lngHour).truncatingRemainder(dividingBy: 24.0)
            if utcHours < 0 { utcHours += 24.0 }

            var utcCal = Calendar(identifier: .gregorian)
            utcCal.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
            let components = utcCal.dateComponents([.year, .month, .day], from: dayStart)
            let utcMidnight = utcCal.date(from: components) ?? dayStart
            let candidate = utcMidnight.addingTimeInterval(utcHours * 3600.0)

            // If the UTC solar event falls before the start of the target local day (common for
            // locations east of Greenwich like Spain), advance by 24h to match the local day.
            if candidate < dayStart {
                return candidate.addingTimeInterval(24.0 * 3600.0)
            }
            return candidate
        }

        return (calcTime(isSunrise: true), calcTime(isSunrise: false))
    }
}

extension Planet {
    func attributes(
        for date: Date,
        startTime: Date,
        endTime: Date,
        moonPhase: SimpleMoonPhase
    ) -> PlanetaryAttributes {
        let fallback = PlanetaryAttributes.fallback(
            date: date,
            startTime: startTime,
            endTime: endTime,
            moonPhase: moonPhase,
            glyph: fallbackSymbol,
            planetName: rawValue
        )

        guard let url = Bundle.main.url(forResource: rawValue.lowercased(), withExtension: "txt"),
              let rawText = try? String(contentsOf: url, encoding: .utf8) else {
            return fallback
        }

        return Self.parseAttributes(
            from: rawText,
            date: date,
            startTime: startTime,
            endTime: endTime,
            moonPhase: moonPhase,
            glyph: fallbackSymbol,
            planetName: rawValue,
            fallback: fallback
        )
    }

    private static func parseAttributes(
        from text: String,
        date: Date,
        startTime: Date,
        endTime: Date,
        moonPhase: SimpleMoonPhase,
        glyph: String,
        planetName: String,
        fallback: PlanetaryAttributes
    ) -> PlanetaryAttributes {
        enum Section {
            case none, overview, nature, correspondences
        }

        var currentSection: Section = .none
        var overviewLines: [String] = []
        var natureLines: [String] = []
        var correspondencesLines: [String] = []

        for line in text.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            switch trimmed {
            case "Overview":
                currentSection = .overview
                continue
            case "Nature":
                currentSection = .nature
                continue
            case "Correspondences":
                currentSection = .correspondences
                continue
            default:
                break
            }

            switch currentSection {
            case .none:
                break
            case .overview:
                overviewLines.append(line)
            case .nature:
                natureLines.append(line)
            case .correspondences:
                correspondencesLines.append(line)
            }
        }

        let overview = overviewLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        let natureAndQualities = natureLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        let correspondences = correspondencesLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)

        return PlanetaryAttributes(
            date: date,
            startTime: startTime,
            endTime: endTime,
            moonPhase: moonPhase,
            glyph: glyph,
            planetName: planetName,
            overview: overview.isEmpty ? fallback.overview : overview,
            natureAndQualities: natureAndQualities.isEmpty ? fallback.natureAndQualities : natureAndQualities,
            correspondences: correspondences.isEmpty ? fallback.correspondences : correspondences
        )
    }
}
