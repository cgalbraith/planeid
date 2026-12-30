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

    func testENUToARKitMapping() {
        let enu = SIMD3<Double>(100, 200, 50)
        let arkit = Geodesy.enuToARKit(enu)
        XCTAssertEqual(arkit.x, 100)
        XCTAssertEqual(arkit.y, 50)
        XCTAssertEqual(arkit.z, -200)
    }
}
