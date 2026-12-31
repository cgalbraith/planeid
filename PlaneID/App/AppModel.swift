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
    private let aircraftEnricher: AircraftEnriching
    private let routeEnricher: RouteEnriching
    private var enrichmentTask: Task<Void, Never>?
    private var enrichmentGeneration = 0
    private var lastEnrichmentKey: String?
    private var inFlightIcao24: String?
    private var enrichmentRequestID = 0
    private var detailedAircraft: [String: Aircraft] = [:]

    private var pollTask: Task<Void, Never>?
    private var lastLookDirection: SIMD3<Double> = SIMD3(0, 0, -1)
    private var lockedIcao24: String?

    private let flightProvider: FlightDataProviding

    init(
        flightProvider: FlightDataProviding? = nil,
        aircraftEnricher: AircraftEnriching? = nil,
        routeEnricher: RouteEnriching? = nil
    ) {
        if let flightProvider {
            self.flightProvider = flightProvider
        } else {
            #if targetEnvironment(simulator)
            self.flightProvider = MockFlightDataProvider()
            #else
            self.flightProvider = OpenSkyClient()
            #endif
        }
        self.aircraftEnricher = aircraftEnricher ?? AircraftRegistry.shared
        self.routeEnricher = routeEnricher ?? RouteEnricher.shared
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
        cancelEnrichment()
        locationManager.stop()
    }

    func updateLookDirection(_ direction: SIMD3<Double>) {
        lastLookDirection = direction
        performMatch()
        scheduleEnrichmentForCurrentLock()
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

            enrichmentGeneration += 1
            nearbyAircraft = raw.map(applyingCachedDetails)

            if nearbyAircraft.isEmpty {
                cancelEnrichment()
                status = .noTraffic
                currentMatch = nil
                lockedAircraft = nil
                lockedIcao24 = nil
            } else {
                status = .searching
                performMatch()
                scheduleEnrichmentForCurrentLock()
            }
        } catch {
            status = .error(error.localizedDescription)
        }
    }

    private func scheduleEnrichmentForCurrentLock() {
        guard let icao24 = lockedIcao24, let aircraft = lockedAircraft else {
            cancelEnrichment()
            return
        }

        let key = "\(enrichmentGeneration):\(icao24)"
        guard key != lastEnrichmentKey else { return }
        lastEnrichmentKey = key

        // A newer poll must not restart a lookup already running for this lock,
        // or one slower than the poll interval would never finish.
        guard inFlightIcao24 != icao24 else { return }

        enrichmentTask?.cancel()
        inFlightIcao24 = icao24
        enrichmentRequestID += 1
        let requestID = enrichmentRequestID

        enrichmentTask = Task { [weak self] in
            guard let self else { return }
            defer {
                // A replaced task must not clear its successor's tracking.
                if self.enrichmentRequestID == requestID {
                    self.enrichmentTask = nil
                    self.inFlightIcao24 = nil
                }
            }
            let withTail = await self.aircraftEnricher.enrich(aircraft)
            guard !Task.isCancelled else { return }
            let detailed = await self.routeEnricher.enrich(withTail)
            guard !Task.isCancelled, self.lockedIcao24 == icao24 else { return }

            self.detailedAircraft[icao24] = detailed
            // Merge details into the latest raw snapshot. The `aircraft` captured
            // for enrichment may be a dead-reckoned match projection, so never
            // copy its position back into the published lock.
            if let index = self.nearbyAircraft.firstIndex(where: { $0.icao24 == icao24 }) {
                let refreshed = self.applyingCachedDetails(to: self.nearbyAircraft[index])
                self.nearbyAircraft[index] = refreshed
                if self.lockedIcao24 == icao24 {
                    self.lockedAircraft = refreshed
                }
            }
        }
    }

    private func cancelEnrichment() {
        enrichmentTask?.cancel()
        enrichmentTask = nil
        inFlightIcao24 = nil
        lastEnrichmentKey = nil
    }

    private func applyingCachedDetails(to aircraft: Aircraft) -> Aircraft {
        guard let detailed = detailedAircraft[aircraft.icao24] else { return aircraft }
        var copy = aircraft
        copy.tailNumber = detailed.tailNumber

        // Routes are callsign-specific; do not carry one over if the same
        // airframe reappears with a different flight.
        let freshCallsign = aircraft.callsign?.trimmingCharacters(in: .whitespaces).uppercased()
        let cachedCallsign = detailed.callsign?.trimmingCharacters(in: .whitespaces).uppercased()
        if freshCallsign == cachedCallsign {
            copy.origin = detailed.origin
            copy.destination = detailed.destination
        }
        return copy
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
