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

    func testRegistryCachesLookupMiss() async {
        StubURLProtocol.reset(statusCode: 500, body: "")
        let session = stubbedSession()
        defer { session.invalidateAndCancel() }
        let registry = AircraftRegistry(session: session, missTTL: 300)

        let first = await registry.tailNumber(for: "ffffff")
        let second = await registry.tailNumber(for: "ffffff")

        XCTAssertNil(first)
        XCTAssertNil(second)
        XCTAssertEqual(StubURLProtocol.requestCount, 1)
    }

    func testRouteEnricherCachesLookupMiss() async {
        StubURLProtocol.reset(statusCode: 200, body: #"{"ac":[]}"#)
        let session = stubbedSession()
        defer { session.invalidateAndCancel() }
        let enricher = RouteEnricher(session: session, missTTL: 300)
        let aircraft = Aircraft(
            id: "ffffff",
            icao24: "ffffff",
            callsign: "ZZZ999",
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

        let first = await enricher.enrich(aircraft)
        let second = await enricher.enrich(aircraft)

        XCTAssertNil(first.routeDisplay)
        XCTAssertNil(second.routeDisplay)
        XCTAssertEqual(StubURLProtocol.requestCount, 1)
    }

    private func stubbedSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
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

/// Answers every request locally and counts them, so no test touches the network.
private final class StubURLProtocol: URLProtocol {
    private static let lock = NSLock()
    private static var count = 0
    private static var statusCode = 200
    private static var body = Data()

    static var requestCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }

    static func reset(statusCode: Int, body: String) {
        lock.lock()
        defer { lock.unlock() }
        count = 0
        self.statusCode = statusCode
        self.body = Data(body.utf8)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lock.lock()
        Self.count += 1
        let status = Self.statusCode
        let data = Self.body
        Self.lock.unlock()

        let response = HTTPURLResponse(
            url: request.url!,
            statusCode: status,
            httpVersion: nil,
            headerFields: nil
        )!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
