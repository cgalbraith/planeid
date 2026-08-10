import Foundation

#if targetEnvironment(simulator)
/// Simulator-only provider that loads embedded mock traffic from bundle JSON.
final class MockFlightDataProvider: FlightDataProviding, Sendable {
    func fetchAircraft(
        latitude: Double,
        longitude: Double,
        radiusKm: Double
    ) async throws -> [Aircraft] {
        guard let url = Bundle.main.url(forResource: "mock_aircraft", withExtension: "json") else {
            return Self.embeddedFallback(observerLat: latitude, observerLon: longitude)
        }

        let data = try Data(contentsOf: url)
        let decoded = try JSONDecoder().decode(MockAircraftFile.self, from: data)
        let now = Date()

        return decoded.aircraft.map { entry in
            let lat = latitude + entry.latOffset
            let lon = longitude + entry.lonOffset
            return Aircraft(
                id: entry.icao24.lowercased(),
                icao24: entry.icao24.lowercased(),
                callsign: entry.callsign,
                tailNumber: nil,
                latitude: lat,
                longitude: lon,
                altitudeMeters: entry.altitudeMeters,
                velocityMps: entry.velocityMps,
                headingDegrees: entry.headingDegrees,
                verticalRateMps: entry.verticalRateMps,
                origin: nil,
                destination: nil,
                lastUpdated: now
            )
        }
    }

    private static func embeddedFallback(observerLat: Double, observerLon: Double) -> [Aircraft] {
        let now = Date()
        return [
            Aircraft(
                id: "a12b34",
                icao24: "a12b34",
                callsign: "UAL123",
                tailNumber: nil,
                latitude: observerLat + 0.02,
                longitude: observerLon + 0.02,
                altitudeMeters: 3000,
                velocityMps: 220,
                headingDegrees: 45,
                verticalRateMps: 0,
                origin: nil,
                destination: nil,
                lastUpdated: now
            )
        ]
    }

    private struct MockAircraftFile: Decodable {
        let aircraft: [MockEntry]
    }

    private struct MockEntry: Decodable {
        let icao24: String
        let callsign: String
        let latOffset: Double
        let lonOffset: Double
        let altitudeMeters: Double
        let velocityMps: Double
        let headingDegrees: Double
        let verticalRateMps: Double
    }
}
#endif
