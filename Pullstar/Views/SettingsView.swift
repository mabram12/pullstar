import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var progress: PlayerProgress
    @State private var versionTaps = 0
    @State private var showTester = false
    @State private var confirmReset = false

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        Form {
            Section("Feel") {
                Toggle("Haptics", isOn: $progress.haptics)
            }
            Section("How to play") {
                Label("Tap the board to drop a gravity well.", systemImage: "hand.tap")
                Label("Purple wells pull. Pink wells push.", systemImage: "plus.circle")
                Label("Launch, and steer the orb into the ring.", systemImage: "paperplane")
                Label("Collect both sparks for 3 stars.", systemImage: "star")
            }
            Section("Progress") {
                Button("Reset level progress", role: .destructive) { confirmReset = true }
            }
            #if SIDELOAD_BUILD
            if showTester || progress.testerUnlock {
                Section {
                    Toggle("Tester unlock", isOn: $progress.testerUnlock)
                } header: {
                    Text("Tester")
                } footer: {
                    Text("Unlocks Deep Field, every level and unlimited hints. Only in sideloaded builds.")
                }
            }
            #endif
            Section {
                HStack {
                    Text("Version")
                    Spacer()
                    Text(version).foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    versionTaps += 1
                    if versionTaps >= 7 { showTester = true }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Reset all stars and revealed hints?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset", role: .destructive) { progress.resetProgress() }
        }
    }
}
