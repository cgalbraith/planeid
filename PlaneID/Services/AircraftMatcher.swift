import Foundation
import simd

/// Matches a camera look-ray against nearby aircraft using ECEF→ENU geometry.
struct AircraftMatcher: Sendable {
    static let lockThresholdDegrees: Double = 5.0
    static let holdThresholdDegrees: Double = 8.0
    static let maxDeadReckoningSeconds: TimeInterval = 30.0

    /// Find the best angular match for a world-space look direction.
    func match(
        lookDirectionARKit: SIMD3<Double>,
        observerLat: Double,
        observerLon: Double,
        observerAltitudeMeters: Double,
        aircraft: [Aircraft],
        previousLock: Aircraft?
    ) -> AircraftMatch? {
        guard !aircraft.isEmpty else { return nil }

        let observerEcef = Geodesy.ecefFromGeodetic(
            latitude: observerLat,
            longitude: observerLon,
            altitudeMeters: observerAltitudeMeters
        )

        var best: (aircraft: Aircraft, angle: Double)?

        for plane in aircraft {
            let alt = plane.altitudeMeters ?? observerAltitudeMeters
            let targetEcef = Geodesy.ecefFromGeodetic(
                latitude: plane.latitude,
                longitude: plane.longitude,
                altitudeMeters: alt
            )
            let delta = targetEcef - observerEcef
            let enu = Geodesy.enuFromEcefDelta(
                deltaEcef: delta,
                observerLat: observerLat,
                observerLon: observerLon
            )
            let targetARKit = Geodesy.enuToARKit(enu)

            guard simd_length(targetARKit) > 1.0 else { continue }

            let angle = Geodesy.angularDistanceDegrees(
                from: lookDirectionARKit,
                to: targetARKit
            )

            if best == nil || angle < best!.angle {
                best = (plane, angle)
            }
        }

        guard let best else { return nil }

        let threshold: Double
        if let previousLock, previousLock.icao24 == best.aircraft.icao24 {
            threshold = Self.holdThresholdDegrees
        } else {
            threshold = Self.lockThresholdDegrees
        }

        let isLocked = best.angle <= threshold
        return AircraftMatch(
            aircraft: best.aircraft,
            angularDistanceDegrees: best.angle,
            isLocked: isLocked
        )
    }

    /// Dead-reckon an aircraft position forward in time using velocity and heading.
    func deadReckon(aircraft: Aircraft, elapsedSeconds: TimeInterval) -> Aircraft {
        guard elapsedSeconds > 0,
              let velocity = aircraft.velocityMps,
              let heading = aircraft.headingDegrees else {
            return aircraft
        }

        let distance = velocity * elapsedSeconds
        let headingRad = heading * .pi / 180.0
        let dNorth = distance * cos(headingRad)
        let dEast = distance * sin(headingRad)

        let latRad = aircraft.latitude * .pi / 180.0
        let dLat = dNorth / 111_320.0
        let dLon = dEast / (111_320.0 * cos(latRad))

        var updated = aircraft
        updated.latitude += dLat
        updated.longitude += dLon

        if let alt = aircraft.altitudeMeters, let vRate = aircraft.verticalRateMps {
            updated.altitudeMeters = alt + vRate * elapsedSeconds
        }

        updated.lastUpdated = Date()
        return updated
    }

    /// Project an aircraft from its observation time to `date`, capped at `maxDeadReckoningSeconds`.
    func deadReckon(aircraft: Aircraft, at date: Date) -> Aircraft {
        let age = date.timeIntervalSince(aircraft.lastUpdated)
        let elapsed = min(max(age, 0), Self.maxDeadReckoningSeconds)
        let projected = deadReckon(aircraft: aircraft, elapsedSeconds: elapsed)

        // The legacy method stamps movement with Date(). Replace that wall-clock
        // value with the caller's reference time; leave unprojectable aircraft's
        // observation timestamps untouched.
        guard elapsed > 0,
              aircraft.velocityMps != nil,
              aircraft.headingDegrees != nil else {
            return aircraft
        }
        var result = projected
        result.lastUpdated = date
        return result
    }
}
