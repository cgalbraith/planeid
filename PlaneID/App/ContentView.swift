import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        ARSpotterView()
            .environmentObject(appModel)
            .onAppear {
                appModel.start()
            }
            .onDisappear {
                appModel.stop()
            }
    }
}
