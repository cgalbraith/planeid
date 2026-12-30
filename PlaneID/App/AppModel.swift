import Combine
import CoreLocation
import Foundation
import simd

enum SpotterStatus: Equatable {
    case starting
    case locationDenied
    case searching
    case noTraffic
    case locked
    case error(String)
}

@MainActor
final class AppModel: ObservableObject {
    @Published var status: SpotterStatus = .starting
    @Published var nearbyAircraft: [Aircraft] = []
    @Published var currentMatch: AircraftMatch?
    @Published var lockedAircraft: Aircraft?

    let locationManager = LocationManager()
    private let matcher = AircraftMatcher()
    private let registry = AircraftRegistry.shared
    private let routeEnricher = RouteEnricher.shared

    private var pollTask: Task<Void, Never>?
    private var lastLookDirection: SIMD3<Double> = SIMD3(0, 0, -1)
    private var lockedIcao24: String?

    private let flightProvider: FlightDataProviding

    init(flightProvider: FlightDataProviding? = nil) {
        if let flightProvider {
            self.flightProvider = flightProvider
        } else {
            #if targetEnvironment(simulator)
            self.flightProvider = MockFlightDataProvider()
            #else
            self.flightProvider = OpenSkyClient()
            #endif
        }
    }

    func start() {
        locationManager.requestAuthorization()
        locationManager.start()
        status = .starting
        startPolling()
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
        locationManager.stop()
    }

    func updateLookDirection(_ direction: SIMD3<Double>) {
        lastLookDirection = direction
        performMatch()
    }

    private func startPolling() {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.pollTraffic()
                try? await Task.sleep(nanoseconds: UInt64(OpenSkyClient.defaultPollIntervalSeconds * 1_000_000_000))
            }
        }
    }

    func pollTraffic() async {
        if locationManager.isDenied {
            status = .locationDenied
            return
        }

        guard let location = locationManager.location else {
            status = .starting
            return
        }

        do {
            let raw = try await flightProvider.fetchAircraft(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                radiusKm: OpenSkyClient.defaultRadiusKm
            )

            let withTails = await registry.enrichAll(raw)
            let enriched = await routeEnricher.enrichAll(withTails)

            nearbyAircraft = enriched

            if nearbyAircraft.isEmpty {
                status = .noTraffic
                currentMatch = nil
                lockedAircraft = nil
                lockedIcao24 = nil
            } else {
                status = .searching
                performMatch()
            }
        } catch {
            status = .error(error.localizedDescription)
        }
    }

    private func performMatch() {
        guard let location = locationManager.location, !nearbyAircraft.isEmpty else { return }

        let previousLock = lockedAircraft
        let now = Date()
        let projectedAircraft = nearbyAircraft.map {
            matcher.deadReckon(aircraft: $0, at: now)
        }
        let match = matcher.match(
            lookDirectionARKit: lastLookDirection,
            observerLat: location.coordinate.latitude,
            observerLon: location.coordinate.longitude,
            observerAltitudeMeters: location.altitude,
            aircraft: projectedAircraft,
            previousLock: previousLock
        )

        currentMatch = match

        if let match, match.isLocked {
            lockedAircraft = match.aircraft
            lockedIcao24 = match.aircraft.icao24
            status = .locked
        } else if lockedIcao24 != nil {
            // Lost lock — revert to searching.
            lockedAircraft = nil
            lockedIcao24 = nil
            status = .searching
        } else {
            status = .searching
        }
    }
}
