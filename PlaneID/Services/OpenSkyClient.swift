import Foundation

/// Live ADS-B traffic from the OpenSky Network REST API.
final class OpenSkyClient: FlightDataProviding, Sendable {
    static let defaultRadiusKm: Double = 60.0
    static let defaultPollIntervalSeconds: TimeInterval = 7.0

    private let session: URLSession
    private let baseURL: URL

    init(session: URLSession = .shared, baseURL: URL = URL(string: "https://opensky-network.org/api/states/all")!) {
        self.session = session
        self.baseURL = baseURL
    }

    func fetchAircraft(
        latitude: Double,
        longitude: Double,
        radiusKm: Double = OpenSkyClient.defaultRadiusKm
    ) async throws -> [Aircraft] {
        let bbox = boundingBox(
            centerLat: latitude,
            centerLon: longitude,
            radiusKm: radiusKm
        )

        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "lamin", value: String(bbox.minLat)),
            URLQueryItem(name: "lomin", value: String(bbox.minLon)),
            URLQueryItem(name: "lamax", value: String(bbox.maxLat)),
            URLQueryItem(name: "lomax", value: String(bbox.maxLon))
        ]

        let url = components.url!
        let (data, response) = try await session.data(from: url)

        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw OpenSkyError.badResponse
        }

        let decoded = try JSONDecoder().decode(OpenSkyStateResponse.self, from: data)
        return Self.parseStates(decoded.states ?? [])
    }

    static func parseStates(
        _ states: [[OpenSkyValue]],
        now: Date = Date()
    ) -> [Aircraft] {
        var aircraft: [Aircraft] = []

        for state in states {
            guard state.count >= 17 else { continue }

            let icao24 = state[0].stringValue?.lowercased() ?? ""
            guard !icao24.isEmpty else { continue }

            // Filter aircraft on ground.
            if let onGround = state[8].boolValue, onGround {
                continue
            }

            guard let lat = state[6].doubleValue, let lon = state[5].doubleValue else {
                continue
            }

            let callsign = state[1].stringValue
            let altitude = state[7].doubleValue
            let velocity = state[9].doubleValue
            let heading = state[10].doubleValue
            let verticalRate = state[11].doubleValue

            let observedAt: Date
            if let lastContact = state[4].doubleValue, lastContact > 0 {
                observedAt = Date(timeIntervalSince1970: lastContact)
            } else {
                observedAt = now
            }

            let item = Aircraft(
                id: icao24,
                icao24: icao24,
                callsign: callsign,
                tailNumber: nil,
                latitude: lat,
                longitude: lon,
                altitudeMeters: altitude,
                velocityMps: velocity,
                headingDegrees: heading,
                verticalRateMps: verticalRate,
                origin: nil,
                destination: nil,
                lastUpdated: observedAt
            )
            aircraft.append(item)
        }

        return aircraft
    }

    private func boundingBox(centerLat: Double, centerLon: Double, radiusKm: Double) -> (minLat: Double, minLon: Double, maxLat: Double, maxLon: Double) {
        let latDelta = radiusKm / 111.0
        let lonDelta = radiusKm / (111.0 * cos(centerLat * .pi / 180.0))

        return (
            minLat: centerLat - latDelta,
            minLon: centerLon - lonDelta,
            maxLat: centerLat + latDelta,
            maxLon: centerLon + lonDelta
        )
    }

    enum OpenSkyError: Error {
        case badResponse
    }
}
