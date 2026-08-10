import Foundation
import simd

/// WGS84 ellipsoid constants.
enum Geodesy {
    static let earthRadiusMeters: Double = 6_371_000.0
    static let wgs84A: Double = 6_378_137.0
    static let wgs84B: Double = 6_356_752.314245
    static let wgs84E2: Double = 1.0 - (wgs84B * wgs84B) / (wgs84A * wgs84A)

    /// Convert geodetic coordinates to ECEF (Earth-Centered, Earth-Fixed) meters.
    static func ecefFromGeodetic(latitude: Double, longitude: Double, altitudeMeters: Double) -> SIMD3<Double> {
        let latRad = latitude * .pi / 180.0
        let lonRad = longitude * .pi / 180.0
        let sinLat = sin(latRad)
        let cosLat = cos(latRad)
        let sinLon = sin(lonRad)
        let cosLon = cos(lonRad)

        let n = wgs84A / sqrt(1.0 - wgs84E2 * sinLat * sinLat)
        let x = (n + altitudeMeters) * cosLat * cosLon
        let y = (n + altitudeMeters) * cosLat * sinLon
        let z = (n * (1.0 - wgs84E2) + altitudeMeters) * sinLat
        return SIMD3(x, y, z)
    }

    /// Build ENU (east, north, up) basis vectors at an observer geodetic position.
    static func enuBasis(observerLat: Double, observerLon: Double) -> (east: SIMD3<Double>, north: SIMD3<Double>, up: SIMD3<Double>) {
        let latRad = observerLat * .pi / 180.0
        let lonRad = observerLon * .pi / 180.0
        let sinLat = sin(latRad)
        let cosLat = cos(latRad)
        let sinLon = sin(lonRad)
        let cosLon = cos(lonRad)

        let east = SIMD3(-sinLon, cosLon, 0.0)
        let north = SIMD3(-sinLat * cosLon, -sinLat * sinLon, cosLat)
        let up = SIMD3(cosLat * cosLon, cosLat * sinLon, sinLat)
        return (east, north, up)
    }

    /// Convert an ECEF position difference into local ENU meters relative to observer.
    static func enuFromEcefDelta(
        deltaEcef: SIMD3<Double>,
        observerLat: Double,
        observerLon: Double
    ) -> SIMD3<Double> {
        let basis = enuBasis(observerLat: observerLat, observerLon: observerLon)
        let east = simd_dot(deltaEcef, basis.east)
        let north = simd_dot(deltaEcef, basis.north)
        let up = simd_dot(deltaEcef, basis.up)
        return SIMD3(east, north, up)
    }

    /// Angular distance between two unit direction vectors in degrees.
    static func angularDistanceDegrees(from: SIMD3<Double>, to: SIMD3<Double>) -> Double {
        let a = simd_normalize(from)
        let b = simd_normalize(to)
        let dot = simd_clamp(simd_dot(a, b), -1.0, 1.0)
        return acos(dot) * 180.0 / .pi
    }

    /// Map local ENU (east, north, up) to ARKit world coordinates (east, up, -north).
    static func enuToARKit(_ enu: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3(enu.x, enu.z, -enu.y)
    }

    /// Haversine distance between two geodetic points in meters.
    static func haversineDistanceMeters(
        lat1: Double, lon1: Double,
        lat2: Double, lon2: Double
    ) -> Double {
        let dLat = (lat2 - lat1) * .pi / 180.0
        let dLon = (lon2 - lon1) * .pi / 180.0
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1 * .pi / 180.0) * cos(lat2 * .pi / 180.0)
            * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        return earthRadiusMeters * c
    }
}
