import XCTest
@testable import PlaneID

final class GeodesyTests: XCTestCase {
    func testHaversineDistance() {
        let distance = Geodesy.haversineDistanceMeters(
            lat1: 37.6213, lon1: -122.3790,
            lat2: 37.6213, lon2: -122.3790
        )
        XCTAssertEqual(distance, 0, accuracy: 0.1)
    }

    func testHaversineNonZeroDistance() {
        let distance = Geodesy.haversineDistanceMeters(
            lat1: 37.0, lon1: -122.0,
            lat2: 38.0, lon2: -122.0
        )
        XCTAssertGreaterThan(distance, 100_000)
        XCTAssertLessThan(distance, 120_000)
    }

    func testEcefAndEnuConsistency() {
        let lat = 37.6213
        let lon = -122.3790
        let alt = 100.0

        let observerEcef = Geodesy.ecefFromGeodetic(latitude: lat, longitude: lon, altitudeMeters: alt)
        let targetEcef = Geodesy.ecefFromGeodetic(latitude: lat + 0.01, longitude: lon + 0.01, altitudeMeters: alt + 500)
        let delta = targetEcef - observerEcef
        let enu = Geodesy.enuFromEcefDelta(deltaEcef: delta, observerLat: lat, observerLon: lon)

        XCTAssertGreaterThan(enu.x, 0)
        XCTAssertGreaterThan(enu.y, 0)
        XCTAssertGreaterThan(enu.z, 0)
    }

    func testAngularDistanceSameVector() {
        let v = SIMD3<Double>(1, 0, 0)
        let angle = Geodesy.angularDistanceDegrees(from: v, to: v)
        XCTAssertEqual(angle, 0, accuracy: 0.001)
    }

    func testAngularDistanceOrthogonal() {
        let a = SIMD3<Double>(1, 0, 0)
        let b = SIMD3<Double>(0, 1, 0)
        let angle = Geodesy.angularDistanceDegrees(from: a, to: b)
        XCTAssertEqual(angle, 90, accuracy: 0.001)
    }
}
