import Foundation

struct PlanetaryAttributes: Identifiable, Sendable {
    let id: UUID
    let date: Date
    let startTime: Date
    let endTime: Date
    let moonPhase: SimpleMoonPhase
    let glyph: String
    let planetName: String
    let overview: String
    let natureAndQualities: String
    let correspondences: String

    init(
        id: UUID = UUID(),
        date: Date,
        startTime: Date,
        endTime: Date,
        moonPhase: SimpleMoonPhase,
        glyph: String,
        planetName: String,
        overview: String,
        natureAndQualities: String,
        correspondences: String
    ) {
        self.id = id
        self.date = date
        self.startTime = startTime
        self.endTime = endTime
        self.moonPhase = moonPhase
        self.glyph = glyph
        self.planetName = planetName
        self.overview = overview
        self.natureAndQualities = natureAndQualities
        self.correspondences = correspondences
    }

    static func fallback(
        date: Date = .now,
        startTime: Date = .now,
        endTime: Date = .now,
        moonPhase: SimpleMoonPhase? = nil,
        glyph: String = Planet.saturn.fallbackSymbol,
        planetName: String = Planet.saturn.rawValue
    ) -> PlanetaryAttributes {
        let resolvedPhase: SimpleMoonPhase
        if let moonPhase {
            resolvedPhase = moonPhase
        } else {
            let comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
            resolvedPhase = SimpleMoonPhase.phase(
                year: comps.year ?? 2026,
                month: comps.month ?? 12,
                day: comps.day ?? 16
            )
        }

        return PlanetaryAttributes(
            date: date,
            startTime: startTime,
            endTime: endTime,
            moonPhase: resolvedPhase,
            glyph: glyph,
            planetName: planetName,
            overview: "Planetary details are currently unavailable.",
            natureAndQualities: "Nature and qualities details are not yet available.",
            correspondences: "Correspondences are not yet available."
        )
    }
}
