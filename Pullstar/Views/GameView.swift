import SpriteKit
import SwiftUI

@MainActor
final class GameSession: ObservableObject {
    let model: GameModel
    let scene: GameScene

    init(levelID: Int) {
        let level = LevelLibrary.level(levelID) ?? LevelLibrary.all[0]
        model = GameModel(level: level)
        scene = GameScene(model: model)
    }
}

struct GameView: View {
    @StateObject private var session: GameSession
    @Binding var path: [Route]

    init(levelID: Int, path: Binding<[Route]>) {
        _session = StateObject(wrappedValue: GameSession(levelID: levelID))
        _path = path
    }

    var body: some View {
        GameHUD(model: session.model, scene: session.scene, path: $path)
            .navigationBarBackButtonHidden(true)
            .toolbar(.hidden, for: .navigationBar)
    }
}

private struct GameHUD: View {
    @ObservedObject var model: GameModel
    let scene: GameScene
    @Binding var path: [Route]
    @EnvironmentObject private var progress: PlayerProgress
    @State private var showOutOfHints = false
    @State private var tipDismissed = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                SpriteView(scene: scene, preferredFramesPerSecond: 120, options: [.ignoresSiblingOrder])
                    .ignoresSafeArea()
                    .onAppear { updateInsets(geo) }
                    .onChange(of: geo.size) { _, _ in updateInsets(geo) }

                VStack(spacing: 8) {
                    topBar
                    if !model.level.tip.isEmpty && !tipDismissed && model.attempts == 0 && model.phase == .placing {
                        tipBanner
                    }
                    if case .failed(let msg) = model.phase {
                        Text(msg)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Capsule().fill(Theme.repel.opacity(0.3)))
                            .transition(.opacity)
                    }
                    Spacer()
                    bottomBar
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 8)

                if case .won(let stars) = model.phase {
                    winCard(stars)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.spring(duration: 0.3), value: model.phase)
        }
        .background(Theme.background)
        .alert("Out of hints", isPresented: $showOutOfHints) {
            Button("Shop") { path.append(.store) }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("Get more hints in the shop. Each hint shows where the wells go for one level, forever.")
        }
    }

    private func updateInsets(_ geo: GeometryProxy) {
        scene.topInset = geo.safeAreaInsets.top + 70
        scene.bottomInset = geo.safeAreaInsets.bottom + 120
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button { if !path.isEmpty { path.removeLast() } } label: {
                Image(systemName: "chevron.left").font(.headline).frame(width: 40, height: 40)
                    .background(Circle().fill(Theme.card))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(model.level.id). \(model.level.name)").font(.headline)
                HStack(spacing: 8) {
                    StarRow(count: progress.best(model.level.id), size: 10)
                    if model.phase == .running {
                        Text("✦ \(model.sparksGot)/\(model.level.sparks.count)")
                            .font(.caption.monospacedDigit()).foregroundStyle(Theme.spark)
                    }
                }
            }
            Spacer()
            Button(action: hintTapped) {
                HStack(spacing: 4) {
                    Image(systemName: model.showHint ? "lightbulb.fill" : "lightbulb")
                    Text(model.showHint ? "Use" : (progress.unlimitedHints ? "∞" : "\(progress.hints)"))
                        .font(.subheadline.monospacedDigit())
                }
                .padding(.horizontal, 12).frame(height: 40)
                .background(Capsule().fill(Theme.spark.opacity(0.22)))
                .overlay(Capsule().stroke(Theme.spark.opacity(0.7)))
            }
            .foregroundStyle(Theme.spark)
            .disabled(model.phase == .running)
        }
        .foregroundStyle(.white)
        .padding(.top, 4)
    }

    private var tipBanner: some View {
        HStack(alignment: .top) {
            Text(model.level.tip).font(.subheadline)
            Spacer(minLength: 8)
            Button { tipDismissed = true } label: { Image(systemName: "xmark").font(.caption.bold()) }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card.opacity(0.92)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.accent.opacity(0.4)))
    }

    private var bottomBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                if model.level.attract > 0 {
                    wellChip(s: 1, title: "Pull", color: Theme.attract)
                }
                if model.level.repel > 0 {
                    wellChip(s: -1, title: "Push", color: Theme.repel)
                }
                Spacer()
                Button { model.clearWells() } label: {
                    Image(systemName: "arrow.counterclockwise").font(.headline).frame(width: 44, height: 44)
                        .background(Circle().fill(Theme.card))
                }
                .disabled(!model.canEdit || model.wells.isEmpty)
            }
            Button {
                if model.phase == .running { model.stop() } else { model.launch() }
            } label: {
                Label(model.phase == .running ? "Stop" : "Launch", systemImage: model.phase == .running ? "stop.fill" : "paperplane.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(GlowButton(color: model.phase == .running ? Theme.repel : Theme.accent))
            Text(model.canEdit ? "Tap the board to place a well · drag to move · tap a well to remove" : " ")
                .font(.caption2).foregroundStyle(.white.opacity(0.5))
        }
    }

    private func wellChip(s: Double, title: String, color: Color) -> some View {
        let left = model.remaining(s)
        let on = model.selected == s
        return Button { model.selected = s } label: {
            HStack(spacing: 6) {
                Image(systemName: s > 0 ? "plus.circle.fill" : "minus.circle.fill")
                Text("\(title) ×\(left)").font(.subheadline.weight(.semibold).monospacedDigit())
            }
            .padding(.horizontal, 12).frame(height: 44)
            .background(Capsule().fill(color.opacity(on ? 0.45 : 0.15)))
            .overlay(Capsule().stroke(color.opacity(on ? 1 : 0.4), lineWidth: on ? 2 : 1))
            .opacity(left > 0 ? 1 : 0.5)
        }
        .foregroundStyle(.white)
    }

    private func hintTapped() {
        if model.showHint {
            model.applyHint()
        } else if !model.useHint() {
            showOutOfHints = true
        }
    }

    private func winCard(_ stars: Int) -> some View {
        let next = model.nextLevel
        let nextOpen = next.map { progress.isUnlocked($0) } ?? false
        return VStack(spacing: 18) {
            Text(stars == 3 ? "Perfect!" : "Orb home!").font(.largeTitle.bold())
            StarRow(count: stars, size: 34)
            Text(stars == 3 ? "Every spark collected." : "Collect every spark for 3 stars.")
                .font(.subheadline).foregroundStyle(.white.opacity(0.7))
            VStack(spacing: 10) {
                if let next, nextOpen {
                    Button { model.load(next) } label: {
                        Label("Next level", systemImage: "arrow.right").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GlowButton(color: Theme.accent))
                } else if next != nil {
                    Button { path.append(.store) } label: {
                        Label("Unlock Deep Field", systemImage: "lock.open.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GlowButton(color: Theme.attract))
                }
                HStack(spacing: 10) {
                    Button { model.retry() } label: {
                        Label("Replay", systemImage: "arrow.counterclockwise").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GlowButton(color: .gray))
                    Button { if !path.isEmpty { path.removeLast() } } label: {
                        Label("Levels", systemImage: "square.grid.3x3").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GlowButton(color: .gray))
                }
            }
        }
        .padding(24)
        .frame(maxWidth: 340)
        .background(RoundedRectangle(cornerRadius: 24).fill(Theme.card.opacity(0.96)))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.accent.opacity(0.5)))
        .foregroundStyle(.white)
    }
}
