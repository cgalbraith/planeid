import XCTest
@testable import PlaneID

final class OpenSkyClientTests: XCTestCase {
    func testParseStatesFiltersOnGround() {
        let states: [[OpenSkyValue]] = [
            [
                .string("abc123"), .string("UAL123 "), .string("USA"),
                .double(0), .double(0), .double(-122.0), .double(37.0),
                .double(3000), .boolValue(true), .double(200), .double(90), .double(0),
                .double(0), .double(0), .double(0), .double(0), .double(0)
            ],
            [
                .string("a12b34"), .string("DAL456 "), .string("USA"),
                .double(0), .double(0), .double(-122.1), .double(37.1),
                .double(2500), .boolValue(false), .double(180), .double(45), .double(1),
                .double(0), .double(0), .double(0), .double(0), .double(0)
            ]
        ]

        let aircraft = OpenSkyClient.parseStates(states)
        XCTAssertEqual(aircraft.count, 1)
        XCTAssertEqual(aircraft[0].icao24, "a12b34")
        XCTAssertEqual(aircraft[0].callsign, "DAL456")
        XCTAssertEqual(aircraft[0].latitude, 37.1)
        XCTAssertEqual(aircraft[0].longitude, -122.1)
    }

    func testOpenSkyValueHeterogeneousDecoding() throws {
        let json = """
        {"time":1,"states":[["abc","CS1","US",0,0,-122,37,1000,false,200,90,0,0,0,0,0,0]]}
        """
        let decoded = try JSONDecoder().decode(OpenSkyStateResponse.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.time, 1)
        XCTAssertEqual(decoded.states?.count, 1)
        XCTAssertEqual(decoded.states?[0][0].stringValue, "abc")
        XCTAssertEqual(decoded.states?[0][7].doubleValue, 1000)
        XCTAssertEqual(decoded.states?[0][8].boolValue, false)
    }

    func testOpenSkyValueDecodesJSONBooleans() throws {
        let values = try JSONDecoder().decode([OpenSkyValue].self, from: Data("[true,false]".utf8))
        XCTAssertEqual(values[0].boolValue, true)
        XCTAssertEqual(values[1].boolValue, false)
    }

    func testParseStatesFiltersGroundedAircraftDecodedFromJSON() throws {
        let json = """
        {"time":1,"states":[
            ["abc123","UAL123","US",0,0,-122.0,37.0,3000,true,200,90,0,0,0,0,0,0],
            ["a12b34","DAL456","US",0,0,-122.1,37.1,2500,false,180,45,1,0,0,0,0,0]
        ]}
        """
        let decoded = try JSONDecoder().decode(OpenSkyStateResponse.self, from: Data(json.utf8))
        let aircraft = OpenSkyClient.parseStates(decoded.states ?? [])
        XCTAssertEqual(aircraft.map(\.icao24), ["a12b34"])
    }

    func testParseStatesUsesLastContactAsObservationTime() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)

        let aircraft = OpenSkyClient.parseStates([state(lastContact: .double(1_799_999_990))], now: now)

        XCTAssertEqual(aircraft.first?.lastUpdated, Date(timeIntervalSince1970: 1_799_999_990))
    }

    func testParseStatesFallsBackToParseTimeWithoutLastContact() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)

        for lastContact in [OpenSkyValue.double(0), .null] {
            let aircraft = OpenSkyClient.parseStates([state(lastContact: lastContact)], now: now)
            XCTAssertEqual(aircraft.first?.lastUpdated, now)
        }
    }

    private func state(lastContact: OpenSkyValue) -> [OpenSkyValue] {
        [
            .string("a12b34"), .string("DAL456 "), .string("USA"),
            .double(0), lastContact, .double(-122.1), .double(37.1),
            .double(2500), .boolValue(false), .double(180), .double(45), .double(1),
            .double(0), .double(0), .double(0), .double(0), .double(0)
        ]
    }

    func testOpenSkyValueNullHandling() {
        let value = OpenSkyValue.null
        XCTAssertNil(value.doubleValue)
        XCTAssertNil(value.stringValue)
        XCTAssertNil(value.boolValue)
    }
}

// Helper for constructing OpenSkyValue.bool in tests
private extension OpenSkyValue {
    static func boolValue(_ flag: Bool) -> OpenSkyValue {
        .double(flag ? 1 : 0)
    }
}
