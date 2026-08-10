import SwiftUI

struct ReticleView: View {
    let isLocked: Bool

    private let mint = Color(red: 0.4, green: 0.95, blue: 0.75)

    var body: some View {
        ZStack {
            Circle()
                .stroke(isLocked ? mint : Color.white.opacity(0.5), lineWidth: 2)
                .frame(width: 56, height: 56)

            Circle()
                .fill(isLocked ? mint : Color.white.opacity(0.8))
                .frame(width: 6, height: 6)

            if isLocked {
                Circle()
                    .stroke(mint.opacity(0.35), lineWidth: 8)
                    .frame(width: 72, height: 72)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isLocked)
    }
}
