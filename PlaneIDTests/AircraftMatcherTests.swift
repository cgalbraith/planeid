import CoreLocation
import XCTest
import simd
@testable import PlaneID

final class AircraftMatcherTests: XCTestCase {
    private let matcher = AircraftMatcher()

    func testMatchWithinLockThreshold() {
        let observerLat = 37.6213
        let observerLon = -122.3790
        let look = SIMD3<Double>(0.4284687860, 0.7252836081, -0.5388675044)

        let aircraft = Aircraft(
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
            lastUpdated: Date()
        )

        let match = matcher.match(
            lookDirectionARKit: look,
            observerLat: observerLat,
            observerLon: observerLon,
            observerAltitudeMeters: 10,
            aircraft: [aircraft],
            previousLock: nil
        )

        XCTAssertNotNil(match)
        XCTAssertTrue(match!.isLocked)
        XCTAssertLessThanOrEqual(match!.angularDistanceDegrees, AircraftMatcher.lockThresholdDegrees)
    }

    func testHoldThresholdWiderThanLock() {
        let observerLat = 37.6213
        let observerLon = -122.3790
        let target = SIMD3<Double>(0.4284687860, 0.7252836081, -0.5388675044)
        let side = simd_normalize(simd_cross(target, SIMD3<Double>(0, 1, 0)))
        let angle = 6.0 * .pi / 180.0
        let look = simd_normalize(target * cos(angle) + side * sin(angle))

        let aircraft = Aircraft(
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
            lastUpdated: Date()
        )

        let first = matcher.match(
            lookDirectionARKit: look,
            observerLat: observerLat,
            observerLon: observerLon,
            observerAltitudeMeters: 10,
            aircraft: [aircraft],
            previousLock: nil
        )
        XCTAssertFalse(first!.isLocked)

        let hold = matcher.match(
            lookDirectionARKit: look,
            observerLat: observerLat,
            observerLon: observerLon,
            observerAltitudeMeters: 10,
            aircraft: [aircraft],
            previousLock: aircraft
        )
        XCTAssertNotNil(hold)
        XCTAssertTrue(hold!.isLocked)
    }

    func testDeadReckonMovesPosition() {
        let aircraft = Aircraft(
            id: "test",
            icao24: "test",
            callsign: "TST001",
            tailNumber: nil,
            latitude: 37.0,
            longitude: -122.0,
            altitudeMeters: 1000,
            velocityMps: 100,
            headingDegrees: 90,
            verticalRateMps: 5,
            origin: nil,
            destination: nil,
            lastUpdated: Date()
        )

        let updated = matcher.deadReckon(aircraft: aircraft, elapsedSeconds: 10)
        XCTAssertGreaterThan(updated.longitude, aircraft.longitude)
        XCTAssertGreaterThan(updated.altitudeMeters!, aircraft.altitudeMeters!)
    }

    func testDeadReckonAtObservationTimeDoesNotMove() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let aircraft = movingAircraft(lastUpdated: now)

        let projected = matcher.deadReckon(aircraft: aircraft, at: now)

        XCTAssertEqual(projected.latitude, aircraft.latitude)
        XCTAssertEqual(projected.longitude, aircraft.longitude)
    }

    func testDeadReckonUsesObservationAge() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let aircraft = movingAircraft(lastUpdated: now.addingTimeInterval(-7))

        let projected = matcher.deadReckon(aircraft: aircraft, at: now)

        let expectedDelta = 700 / (111_320 * cos(aircraft.latitude * .pi / 180))
        XCTAssertEqual(projected.longitude - aircraft.longitude, expectedDelta, accuracy: 1e-9)
        XCTAssertEqual(projected.lastUpdated, now)
    }

    func testDeadReckonCapsStaleProjectionAge() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let stale = matcher.deadReckon(
            aircraft: movingAircraft(lastUpdated: now.addingTimeInterval(-3_600)),
            at: now
        )
        let capped = matcher.deadReckon(
            aircraft: movingAircraft(lastUpdated: now.addingTimeInterval(-30)),
            at: now
        )

        XCTAssertEqual(stale.latitude, capped.latitude)
        XCTAssertEqual(stale.longitude, capped.longitude)
        XCTAssertEqual(stale.altitudeMeters, capped.altitudeMeters)
    }

    @MainActor
    func testFreshPollDoesNotUsePreviousPollInterval() async throws {
        let aircraft = movingAircraft(lastUpdated: Date())
        let model = AppModel(flightProvider: StubFlightDataProvider(aircraft: [aircraft]))
        model.locationManager.location = CLLocation(latitude: 37, longitude: -122)

        await model.pollTraffic()
        try await Task.sleep(nanoseconds: 1_100_000_000)
        await model.pollTraffic()

        XCTAssertEqual(model.nearbyAircraft.count, 1)
        XCTAssertEqual(model.nearbyAircraft.first?.latitude, aircraft.latitude)
        XCTAssertEqual(model.nearbyAircraft.first?.longitude, aircraft.longitude)
    }

    @MainActor
    func testPollPublishesRawTrafficWithoutWaitingForEnrichment() async {
        let model = AppModel(
            flightProvider: StubFlightDataProvider(aircraft: [northboundAircraft()]),
            aircraftEnricher: SlowAircraftEnricher(),
            routeEnricher: SlowRouteEnricher()
        )
        defer { model.stop() }
        model.locationManager.location = CLLocation(latitude: 37, longitude: -122)

        let started = Date()
        await model.pollTraffic()

        XCTAssertLessThan(Date().timeIntervalSince(started), 1.0)
        XCTAssertEqual(model.nearbyAircraft.map(\.icao24), ["a12b34"])
        XCTAssertNil(model.nearbyAircraft.first?.tailNumber)
    }

    @MainActor
    func testLockedAircraftReceivesEnrichedDetails() async throws {
        let routeRequested = expectation(description: "route enrichment requested once")
        routeRequested.assertForOverFulfill = true
        let model = AppModel(
            flightProvider: StubFlightDataProvider(aircraft: [northboundAircraft()]),
            aircraftEnricher: ImmediateAircraftEnricher(),
            routeEnricher: ImmediateRouteEnricher(requested: routeRequested)
        )
        defer { model.stop() }
        model.locationManager.location = CLLocation(latitude: 37, longitude: -122)

        await model.pollTraffic()
        model.updateLookDirection(SIMD3<Double>(0, 0, -1))
        model.updateLookDirection(SIMD3<Double>(0, 0, -1))
        await fulfillment(of: [routeRequested], timeout: 2)

        // The model applies the result just after the route double returns.
        let deadline = Date().addingTimeInterval(2)
        while model.lockedAircraft?.tailNumber == nil, Date() < deadline {
            try await Task.sleep(nanoseconds: 10_000_000)
        }

        XCTAssertEqual(model.lockedAircraft?.icao24, "a12b34")
        XCTAssertEqual(model.lockedAircraft?.tailNumber, "N123UA")
        XCTAssertEqual(model.lockedAircraft?.routeDisplay, "SFO → JFK")
    }

    @MainActor
    func testNextPollDoesNotCancelOrDuplicateInFlightEnrichmentForSameLock() async throws {
        let enricher = GatedAircraftEnricher()
        let model = AppModel(
            flightProvider: StubFlightDataProvider(aircraft: [northboundAircraft()]),
            aircraftEnricher: enricher,
            routeEnricher: ImmediateRouteEnricher()
        )
        model.locationManager.location = CLLocation(latitude: 37, longitude: -122)

        await model.pollTraffic()
        try await waitUntil { await enricher.callCount == 1 }

        await model.pollTraffic()
        // Give an erroneous replacement task time to reach the enricher.
        try await Task.sleep(nanoseconds: 100_000_000)
        var calls = await enricher.callCount
        XCTAssertEqual(calls, 1)

        // Only the original request is released, so only it can populate the lock.
        await enricher.releaseFirst()
        try await waitUntil { model.lockedAircraft?.tailNumber != nil }
        let cancellations = await enricher.cancellations
        XCTAssertEqual(cancellations, [false])
        XCTAssertEqual(model.lockedAircraft?.tailNumber, "N123UA")
        XCTAssertEqual(model.lockedAircraft?.routeDisplay, "SFO → JFK")

        // Once the original has finished, a later poll may try again.
        await enricher.open()
        await model.pollTraffic()
        try await waitUntil { await enricher.callCount == 2 }
        calls = await enricher.callCount
        XCTAssertEqual(calls, 2)

        model.stop()
    }

    /// Polls `condition` for up to two seconds; the caller's assertions report a timeout.
    @MainActor
    private func waitUntil(_ condition: () async -> Bool) async throws {
        let deadline = Date().addingTimeInterval(2)
        while Date() < deadline {
            if await condition() { return }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
    }

    func testENUToARKitMapping() {
        let enu = SIMD3<Double>(100, 200, 50)
        let arkit = Geodesy.enuToARKit(enu)
        XCTAssertEqual(arkit.x, 100)
        XCTAssertEqual(arkit.y, 50)
        XCTAssertEqual(arkit.z, -200)
    }

    // Stationary, level, and due north of an observer at (37, -122).
    private func northboundAircraft() -> Aircraft {
        var aircraft = movingAircraft(lastUpdated: Date())
        aircraft.latitude += 0.02
        aircraft.altitudeMeters = 0
        aircraft.velocityMps = nil
        aircraft.verticalRateMps = nil
        return aircraft
    }

    // Embedded ICAO24 and nil callsign keep enrichment off the network.
    private func movingAircraft(lastUpdated: Date) -> Aircraft {
        Aircraft(
            id: "a12b34",
            icao24: "a12b34",
            callsign: nil,
            tailNumber: nil,
            latitude: 37.0,
            longitude: -122.0,
            altitudeMeters: 1000,
            velocityMps: 100,
            headingDegrees: 90,
            verticalRateMps: 5,
            origin: nil,
            destination: nil,
            lastUpdated: lastUpdated
        )
    }
}

private struct StubFlightDataProvider: FlightDataProviding {
    let aircraft: [Aircraft]

    func fetchAircraft(
        latitude: Double,
        longitude: Double,
        radiusKm: Double
    ) async throws -> [Aircraft] {
        aircraft
    }
}

private struct SlowAircraftEnricher: AircraftEnriching {
    func enrich(_ aircraft: Aircraft) async -> Aircraft {
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        return aircraft
    }
}

private struct SlowRouteEnricher: RouteEnriching {
    func enrich(_ aircraft: Aircraft) async -> Aircraft {
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        return aircraft
    }
}

private struct ImmediateAircraftEnricher: AircraftEnriching {
    func enrich(_ aircraft: Aircraft) async -> Aircraft {
        var copy = aircraft
        copy.tailNumber = "N123UA"
        return copy
    }
}

private struct ImmediateRouteEnricher: RouteEnriching {
    var requested: XCTestExpectation? = nil

    func enrich(_ aircraft: Aircraft) async -> Aircraft {
        var copy = aircraft
        copy.origin = "SFO"
        copy.destination = "JFK"
        requested?.fulfill()
        return copy
    }
}

/// Holds each request until released, and records whether it was cancelled meanwhile.
private actor GatedAircraftEnricher: AircraftEnriching {
    private(set) var callCount = 0
    private(set) var cancellations: [Bool] = []
    private var waiting: [CheckedContinuation<Void, Never>] = []
    private var isOpen = false

    func enrich(_ aircraft: Aircraft) async -> Aircraft {
        callCount += 1
        if !isOpen {
            await withCheckedContinuation { waiting.append($0) }
        }
        cancellations.append(Task.isCancelled)
        var copy = aircraft
        copy.tailNumber = "N123UA"
        return copy
    }

    func releaseFirst() {
        guard !waiting.isEmpty else { return }
        waiting.removeFirst().resume()
    }

    func open() {
        isOpen = true
        waiting.forEach { $0.resume() }
        waiting.removeAll()
    }
}
