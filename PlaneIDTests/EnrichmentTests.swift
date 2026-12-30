import XCTest
@testable import PlaneID

final class EnrichmentTests: XCTestCase {
    func testEmbeddedTailRegistry() async {
        let registry = AircraftRegistry.shared
        let tail = await registry.tailNumber(for: "a12b34")
        XCTAssertEqual(tail, "N123UA")
    }

    func testEmbeddedTailRegistryAllMappings() async {
        let registry = AircraftRegistry.shared
        let coffeTail = await registry.tailNumber(for: "c0ffee")
        XCTAssertEqual(coffeTail, "N456DL")
        let abcTail = await registry.tailNumber(for: "abc123")
        XCTAssertEqual(abcTail, "N789WN")
    }

    func testEmbeddedRouteEnrichment() async {
        let enricher = RouteEnricher.shared
        let aircraft = Aircraft(
            id: "a12b34",
            icao24: "a12b34",
            callsign: "UAL123",
            tailNumber: nil,
            latitude: 37.0,
            longitude: -122.0,
            altitudeMeters: 3000,
            velocityMps: 200,
            headingDegrees: 90,
            verticalRateMps: 0,
            origin: nil,
            destination: nil,
            lastUpdated: Date()
        )

        let enriched = await enricher.enrich(aircraft)
        XCTAssertEqual(enriched.origin, "SFO")
        XCTAssertEqual(enriched.destination, "JFK")
        XCTAssertEqual(enriched.routeDisplay, "SFO → JFK")
    }

    func testEmbeddedRouteEnrichmentDAL456() async {
        let enricher = RouteEnricher.shared
        let aircraft = Aircraft(
            id: "c0ffee",
            icao24: "c0ffee",
            callsign: "DAL456",
            tailNumber: nil,
            latitude: 33.0,
            longitude: -84.0,
            altitudeMeters: 2500,
            velocityMps: 180,
            headingDegrees: 270,
            verticalRateMps: 0,
            origin: nil,
            destination: nil,
            lastUpdated: Date()
        )

        let enriched = await enricher.enrich(aircraft)
        XCTAssertEqual(enriched.origin, "ATL")
        XCTAssertEqual(enriched.destination, "LAX")
    }

    func testEmbeddedRouteEnrichmentSWA789() async {
        let enricher = RouteEnricher.shared
        let aircraft = Aircraft(
            id: "abc123",
            icao24: "abc123",
            callsign: "SWA789",
            tailNumber: nil,
            latitude: 37.0,
            longitude: -122.0,
            altitudeMeters: 2800,
            velocityMps: 200,
            headingDegrees: 180,
            verticalRateMps: 0,
            origin: nil,
            destination: nil,
            lastUpdated: Date()
        )

        let enriched = await enricher.enrich(aircraft)
        XCTAssertEqual(enriched.origin, "OAK")
        XCTAssertEqual(enriched.destination, "SAN")
    }

    func testRegistryEnrichAircraft() async {
        let registry = AircraftRegistry.shared
        let aircraft = Aircraft(
            id: "a12b34",
            icao24: "a12b34",
            callsign: "UAL123",
            tailNumber: nil,
            latitude: 37.0,
            longitude: -122.0,
            altitudeMeters: 3000,
            velocityMps: 200,
            headingDegrees: 90,
            verticalRateMps: 0,
            origin: nil,
            destination: nil,
            lastUpdated: Date()
        )

        let enriched = await registry.enrich(aircraft)
        XCTAssertEqual(enriched.tailNumber, "N123UA")
    }
}
