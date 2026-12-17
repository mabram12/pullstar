import SwiftUI

@main
struct PullstarApp: App {
    @StateObject private var progress = PlayerProgress.shared
    @StateObject private var store = StoreManager.shared

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(progress)
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .task { await store.load() }
        }
    }
}

enum Theme {
    static let background = Color(red: 0.04, green: 0.05, blue: 0.11)
    static let card = Color(red: 0.09, green: 0.10, blue: 0.20)
    static let accent = Color(red: 0.30, green: 0.92, blue: 1.0)
    static let attract = Color(red: 0.58, green: 0.42, blue: 1.0)
    static let repel = Color(red: 1.0, green: 0.35, blue: 0.55)
    static let spark = Color(red: 1.0, green: 0.86, blue: 0.35)
}

struct StarRow: View {
    let count: Int
    var size: CGFloat = 12

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < count ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(i < count ? Theme.spark : Color.white.opacity(0.25))
            }
        }
    }
}
