import SwiftUI

enum Route: Hashable {
    case levels
    case game(Int)
    case store
    case settings
}

struct HomeView: View {
    @EnvironmentObject private var progress: PlayerProgress
    @State private var path: [Route] = []

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                Theme.background.ignoresSafeArea()
                OrbitBackdrop().ignoresSafeArea()
                VStack(spacing: 28) {
                    Spacer()
                    VStack(spacing: 6) {
                        Text("PULLSTAR")
                            .font(.system(size: 52, weight: .black, design: .rounded))
                            .tracking(4)
                            .foregroundStyle(LinearGradient(colors: [Theme.accent, Theme.attract], startPoint: .leading, endPoint: .trailing))
                        Text("Bend gravity. Guide the orb home.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    VStack(spacing: 14) {
                        Button { path.append(.game(nextLevelID)) } label: {
                            Label(progress.totalStars == 0 ? "Play" : "Continue", systemImage: "play.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GlowButton(color: Theme.accent))
                        Button { path.append(.levels) } label: {
                            Label("Levels", systemImage: "square.grid.3x3.fill").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GlowButton(color: Theme.attract))
                        HStack(spacing: 14) {
                            Button { path.append(.store) } label: {
                                Label("Shop", systemImage: "bag.fill").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(GlowButton(color: Theme.spark))
                            Button { path.append(.settings) } label: {
                                Label("Settings", systemImage: "gearshape.fill").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(GlowButton(color: .gray))
                        }
                    }
                    .padding(.horizontal, 32)
                    HStack(spacing: 6) {
                        Image(systemName: "star.fill").foregroundStyle(Theme.spark)
                        Text("\(progress.totalStars) / \(LevelLibrary.all.count * 3)")
                            .font(.headline.monospacedDigit())
                    }
                    .padding(.bottom, 24)
                }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .levels: LevelSelectView(path: $path)
                case .game(let id): GameView(levelID: id, path: $path)
                case .store: StoreView()
                case .settings: SettingsView()
                }
            }
        }
        .tint(Theme.accent)
    }

    private var nextLevelID: Int {
        let unlocked = LevelLibrary.all.filter { progress.isUnlocked($0) }
        return unlocked.first { progress.best($0.id) == 0 }?.id ?? unlocked.last?.id ?? 1
    }
}

struct GlowButton: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding(.vertical, 15)
            .padding(.horizontal, 18)
            .foregroundStyle(.white)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(color.opacity(configuration.isPressed ? 0.45 : 0.28))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(color.opacity(0.9), lineWidth: 1.5)
            )
            .shadow(color: color.opacity(0.45), radius: configuration.isPressed ? 4 : 12)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

/// Animated orbs circling a well, drawn behind the menu.
struct OrbitBackdrop: View {
    var body: some View {
        TimelineView(.animation) { context in
            Canvas { ctx, size in
                let t = context.date.timeIntervalSinceReferenceDate
                let c = CGPoint(x: size.width / 2, y: size.height * 0.42)
                for r in stride(from: 40.0, through: 220.0, by: 45.0) {
                    let rect = CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)
                    ctx.stroke(Path(ellipseIn: rect), with: .color(Theme.attract.opacity(0.08)), lineWidth: 1)
                }
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 16, y: c.y - 16, width: 32, height: 32)), with: .color(Theme.attract.opacity(0.6)))
                for i in 0..<5 {
                    let r = 70.0 + Double(i) * 34
                    let a = t * (1.2 - Double(i) * 0.17) + Double(i) * 1.3
                    let p = CGPoint(x: Double(c.x) + cos(a) * r, y: Double(c.y) + sin(a) * r * 0.55)
                    let s = 5.0 + Double(i % 2) * 3
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - s, y: p.y - s, width: s * 2, height: s * 2)),
                             with: .color(i == 0 ? .white : Theme.accent.opacity(0.7)))
                }
            }
        }
        .opacity(0.9)
    }
}
