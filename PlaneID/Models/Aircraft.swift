import Foundation

/// A nearby aircraft with position, identity, and optional route enrichment.
struct Aircraft: Identifiable, Equatable, Sendable {
    let id: String
    let icao24: String
    var callsign: String?
    var tailNumber: String?
    var latitude: Double
    var longitude: Double
    var altitudeMeters: Double?
    var velocityMps: Double?
    var headingDegrees: Double?
    var verticalRateMps: Double?
    var origin: String?
    var destination: String?
    var lastUpdated: Date

    var displayCallsign: String {
        if let callsign = callsign?.trimmingCharacters(in: .whitespaces), !callsign.isEmpty {
            return callsign
        }
        if let tail = tailNumber?.trimmingCharacters(in: .whitespaces), !tail.isEmpty {
            return tail
        }
        return icao24.uppercased()
    }

    var routeDisplay: String? {
        guard let origin, let destination else { return nil }
        let o = origin.trimmingCharacters(in: .whitespaces)
        let d = destination.trimmingCharacters(in: .whitespaces)
        guard !o.isEmpty, !d.isEmpty else { return nil }
        return "\(o) → \(d)"
    }
}

/// Match result from angular ray matching against nearby traffic.
struct AircraftMatch: Equatable, Sendable {
    let aircraft: Aircraft
    let angularDistanceDegrees: Double
    let isLocked: Bool
}
