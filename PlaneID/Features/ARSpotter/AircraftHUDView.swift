import SwiftUI

struct AircraftHUDView: View {
    let aircraft: Aircraft
    let match: AircraftMatch?

    private let mint = Color(red: 0.4, green: 0.95, blue: 0.75)

    var body: some View {
        VStack(spacing: 6) {
            if let tail = aircraft.tailNumber, !tail.isEmpty {
                Text(tail)
                    .font(.custom("Avenir Next", size: 22).weight(.bold))
                    .foregroundStyle(.white)
            }

            Text(aircraft.displayCallsign)
                .font(.custom("Avenir Next", size: 18).weight(.semibold))
                .foregroundStyle(mint)

            if let route = aircraft.routeDisplay {
                Text(route)
                    .font(.custom("Avenir Next", size: 15))
                    .foregroundStyle(.white.opacity(0.85))
            }

            if let alt = aircraft.altitudeMeters {
                Text("ALT \(Int(alt)) m")
                    .font(.custom("Avenir Next", size: 13))
                    .foregroundStyle(.white.opacity(0.6))
            }

            if let match {
                Text(String(format: "%.1f°", match.angularDistanceDegrees))
                    .font(.custom("Avenir Next", size: 11))
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 20)
        .background(Color.black.opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
