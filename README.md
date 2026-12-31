# PlaneID

Native iOS SwiftUI + ARKit app that identifies nearby aircraft by combining GPS location, ARKit camera heading, and OpenSky ADS-B traffic. Point your phone at an aircraft in the sky to lock onto it and see tail number, callsign, and route.

## Requirements

- Xcode 15+ (iOS 16 deployment target)
- Physical iPhone with ARKit for outdoor spotting (simulator uses mock traffic)
- Location and camera permissions

## Open & Run

1. Clone the repository and open `PlaneID.xcodeproj` in Xcode.
2. Select the **PlaneID** scheme and an iPhone simulator or device.
3. Build and run (⌘R).

### Simulator

The simulator uses `MockFlightDataProvider` with embedded `mock_aircraft.json`. A fixed look direction (`SIMD3(0.66, 0.37, -0.66)`) is used so NE-offset mock traffic locks without a real camera.

### Device

On a physical device, `OpenSkyClient` polls OpenSky Network every ~7 seconds within a ~60 km bounding box. ARKit `worldAlignment = .gravityAndHeading` aligns the look-ray with real-world heading.

## Architecture

| Layer | Responsibility |
|-------|----------------|
| `AppModel` | Polling, matching, enrichment orchestration |
| `FlightDataProviding` | Protocol for live/mock traffic |
| `OpenSkyClient` | OpenSky REST API (~60 km bbox, ~7 s poll) |
| `MockFlightDataProvider` | Simulator-only mock traffic |
| `AircraftMatcher` | ECEF→ENU ray match, 5° lock / 8° hold, dead-reckoning |
| `AircraftRegistry` | ICAO24 → tail (HexDB + embedded) |
| `RouteEnricher` | Callsign → route (adsb.lol + embedded) |
| `ARSpotterView` | Reticle, HUD, status banners |

ENU coordinates map to ARKit as **(east, up, -north)**.

## API Notes

| Service | Endpoint | Usage |
|---------|----------|-------|
| OpenSky Network | `https://opensky-network.org/api/states/all` | Nearby ADS-B state vectors (bbox query) |
| HexDB | `https://hexdb.io/api/v1/aircraft/{icao24}` | ICAO24 → registration |
| adsb.lol | `https://api.adsb.lol/v2/callsign/{callsign}` | Callsign → origin/destination |

OpenSky responses use heterogeneous JSON types; `OpenSkyValue` handles numbers, strings, Booleans, and null. Aircraft with `onGround == true` are filtered out.

Embedded fallbacks (no network required):

- `a12b34` → N123UA, UAL123 SFO→JFK
- `c0ffee` → N456DL, DAL456 ATL→LAX
- `abc123` → N789WN, SWA789 OAK→SAN

## Outdoor Checklist

- [ ] Clear sky visibility toward traffic
- [ ] Location permission granted
- [ ] Camera permission granted
- [ ] Stand still briefly for ARKit heading alignment
- [ ] Point reticle toward aircraft; wait for **Locked** status
- [ ] Network available for live OpenSky / enrichment (embedded data works offline for mock IDs)

## Tests

Run unit tests from the command line (or with ⌘U in Xcode):

```sh
make test
```

An available iPhone simulator is selected automatically. Override it with `make test SIMULATOR_ID=<udid>`.

- `AircraftMatcherTests` — angular lock/hold, dead-reckoning, ENU→ARKit
- `OpenSkyClientTests` — heterogeneous JSON parsing, on-ground filter
- `GeodesyTests` — haversine, ECEF/ENU, angular distance
- `EnrichmentTests` — embedded registry and route data

## Bundle ID

`app.planeid.PlaneID`

## License

MIT
