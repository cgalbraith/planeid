import Foundation

/// Protocol for fetching nearby aircraft state vectors.
protocol FlightDataProviding: Sendable {
    func fetchAircraft(
        latitude: Double,
        longitude: Double,
        radiusKm: Double
    ) async throws -> [Aircraft]
}
