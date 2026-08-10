import SwiftUI

struct ARSpotterView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        ZStack {
            CameraARView(onLookDirectionUpdate: { direction in
                appModel.updateLookDirection(direction)
            })
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                Spacer()
                ReticleView(isLocked: appModel.status == .locked)
                Spacer()
                bottomPanel
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .preferredColorScheme(.dark)
    }

    private var topBar: some View {
        HStack {
            Text("PLANEID")
                .font(.custom("Avenir Next", size: 28).weight(.heavy))
                .foregroundStyle(.white)
            Spacer()
            statusBanner
        }
    }

    @ViewBuilder
    private var statusBanner: some View {
        switch appModel.status {
        case .starting:
            bannerLabel("Starting…", color: .white.opacity(0.7))
        case .locationDenied:
            bannerLabel("Location denied", color: .orange)
        case .searching:
            bannerLabel("Searching", color: .white.opacity(0.7))
        case .noTraffic:
            bannerLabel("No traffic", color: .white.opacity(0.7))
        case .locked:
            bannerLabel("Locked", color: Color(red: 0.4, green: 0.95, blue: 0.75))
        case .error(let message):
            bannerLabel(message, color: .red)
        }
    }

    private func bannerLabel(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.custom("Avenir Next", size: 13).weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.45))
            .clipShape(Capsule())
    }

    private var bottomPanel: some View {
        VStack(spacing: 12) {
            if let aircraft = appModel.lockedAircraft {
                AircraftHUDView(aircraft: aircraft, match: appModel.currentMatch)
            } else if appModel.status == .noTraffic {
                Text("No aircraft in range")
                    .font(.custom("Avenir Next", size: 15))
                    .foregroundStyle(.white.opacity(0.6))
            } else {
                Text("Point at an aircraft")
                    .font(.custom("Avenir Next", size: 15))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity)
    }
}
