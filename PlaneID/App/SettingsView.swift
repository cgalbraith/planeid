import SwiftUI

enum AppStorageKey {
    static let macroCameraEnabled = "macroCameraEnabled"
}

struct SettingsView: View {
    @AppStorage(AppStorageKey.macroCameraEnabled) private var isMacroCameraEnabled = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle(isOn: $isMacroCameraEnabled) {
                        Label("Macro Camera", systemImage: "camera.macro")
                            .font(.custom("Avenir Next", size: 16).weight(.semibold))
                    }
                    .tint(Color(red: 0.4, green: 0.95, blue: 0.75))
                } footer: {
                    Text("The macro lens focuses on nearby surfaces. Through a window it often locks onto the glass instead of aircraft outside. Leave this off for indoor spotting.")
                        .font(.custom("Avenir Next", size: 13))
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .font(.custom("Avenir Next", size: 16).weight(.semibold))
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
