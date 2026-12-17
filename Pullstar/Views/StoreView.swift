import StoreKit
import SwiftUI

struct StoreView: View {
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var progress: PlayerProgress

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    item(
                        id: StoreManager.deepFieldID,
                        icon: "sparkles",
                        color: Theme.attract,
                        title: "Deep Field",
                        detail: "Unlock 12 expert levels (13–24), including Orbit, Gauntlet and the final box.",
                        owned: progress.hasDeepField
                    )
                    item(
                        id: StoreManager.hints10ID,
                        icon: "lightbulb.fill",
                        color: Theme.spark,
                        title: "10 Hints",
                        detail: "Reveal where the wells go on any level.",
                        owned: false
                    )
                    item(
                        id: StoreManager.hints30ID,
                        icon: "lightbulb.max.fill",
                        color: Theme.spark,
                        title: "30 Hints",
                        detail: "Best value for completing every level with 3 stars.",
                        owned: false
                    )
                    HStack {
                        Image(systemName: "lightbulb").foregroundStyle(Theme.spark)
                        Text(progress.unlimitedHints ? "Hints: unlimited (tester)" : "Hints left: \(progress.hints)")
                            .font(.subheadline.monospacedDigit())
                    }
                    .padding(.top, 4)
                    Button("Restore purchases") { Task { await store.restore() } }
                        .font(.subheadline)
                    if let msg = store.message {
                        Text(msg).font(.footnote).foregroundStyle(.white.opacity(0.7))
                    }
                    #if SIDELOAD_BUILD
                    Text("Sideloaded build: App Store purchases are unavailable. Turn on Tester unlock in Settings to try Deep Field and unlimited hints.")
                        .font(.caption).foregroundStyle(.white.opacity(0.5)).multilineTextAlignment(.center)
                    #endif
                }
                .padding()
            }
        }
        .navigationTitle("Shop")
        .navigationBarTitleDisplayMode(.inline)
        .task { if store.products.isEmpty { await store.load() } }
    }

    private func item(id: String, icon: String, color: Color, title: String, detail: String, owned: Bool) -> some View {
        let product = store.product(id)
        return HStack(spacing: 14) {
            Image(systemName: icon).font(.title2).foregroundStyle(color).frame(width: 44, height: 44)
                .background(Circle().fill(color.opacity(0.2)))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.caption).foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
            if owned {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.accent).font(.title2)
            } else {
                Button {
                    if let product { Task { await store.buy(product) } }
                } label: {
                    Text(product?.displayPrice ?? (store.loading ? "…" : "—"))
                        .font(.subheadline.bold())
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(Capsule().fill(color.opacity(0.3)))
                        .overlay(Capsule().stroke(color))
                }
                .disabled(product == nil)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
    }
}
