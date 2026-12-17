import Foundation
import SwiftUI

struct PlacedWell: Identifiable, Equatable {
    let id = UUID()
    var x: Double
    var y: Double
    var s: Double

    var well: Well { Well(x: x, y: y, s: s) }
}

enum Phase: Equatable {
    case placing
    case running
    case won(Int)
    case failed(String)
}

/// Shared state between the SwiftUI HUD and the SpriteKit scene.
@MainActor
final class GameModel: ObservableObject {
    @Published private(set) var level: Level
    @Published var wells: [PlacedWell] = [] { didSet { onWellsChanged?() } }
    @Published var selected: Double = 1
    @Published var phase: Phase = .placing { didSet { onPhaseChanged?() } }
    @Published var showHint = false { didSet { onWellsChanged?() } }
    @Published var sparksGot = 0
    @Published var attempts = 0

    var onWellsChanged: (() -> Void)?
    var onPhaseChanged: (() -> Void)?
    var onLevelChanged: (() -> Void)?

    init(level: Level) {
        self.level = level
        showHint = PlayerProgress.shared.revealed.contains(level.id)
        selected = level.attract > 0 ? 1 : -1
    }

    var attractLeft: Int { level.attract - wells.filter { $0.s > 0 }.count }
    var repelLeft: Int { level.repel - wells.filter { $0.s < 0 }.count }

    func remaining(_ s: Double) -> Int { s > 0 ? attractLeft : repelLeft }

    var hintWells: [Well] { level.hint.map { Well(x: $0[0], y: $0[1], s: $0[2]) } }

    var nextLevel: Level? { LevelLibrary.level(level.id + 1) }

    func canPlace(_ x: Double, _ y: Double, ignoring id: UUID? = nil) -> Bool {
        Placement.isValid(x, y, level: level, others: wells.filter { $0.id != id }.map(\.well))
    }

    func place(_ x: Double, _ y: Double) -> Bool {
        guard phase == .placing || isFailed else { return false }
        var type = selected
        if remaining(type) <= 0 {
            type = -type
            guard remaining(type) > 0 else { return false }
        }
        guard canPlace(x, y) else { return false }
        if isFailed { phase = .placing }
        wells.append(PlacedWell(x: x, y: y, s: type))
        if remaining(selected) <= 0 && remaining(-selected) > 0 { selected = -selected }
        return true
    }

    func remove(_ id: UUID) {
        wells.removeAll { $0.id == id }
        if isFailed { phase = .placing }
    }

    func move(_ id: UUID, to x: Double, _ y: Double) {
        guard let i = wells.firstIndex(where: { $0.id == id }) else { return }
        wells[i].x = x
        wells[i].y = y
    }

    var isFailed: Bool {
        if case .failed = phase { return true }
        return false
    }

    var canEdit: Bool { phase == .placing || isFailed }

    func launch() {
        guard canEdit else { return }
        attempts += 1
        sparksGot = 0
        phase = .running
    }

    func stop() {
        phase = .placing
    }

    func clearWells() {
        guard canEdit else { return }
        wells = []
        phase = .placing
    }

    func finish(_ state: SimState, stars: Int) {
        switch state {
        case .won:
            PlayerProgress.shared.record(level.id, stars: stars)
            phase = .won(stars)
        case .died:
            phase = .failed("Spiked! Adjust your wells.")
        case .lost:
            phase = .failed("The orb fell out. Try again.")
        case .timeout:
            phase = .failed("The orb got stuck. Try again.")
        case .running:
            break
        }
    }

    func useHint() -> Bool {
        guard PlayerProgress.shared.revealHint(level.id) else { return false }
        showHint = true
        return true
    }

    /// Places the hint wells for the player (only once the hint is revealed).
    func applyHint() {
        guard showHint else { return }
        wells = hintWells.map { PlacedWell(x: $0.x, y: $0.y, s: $0.s) }
        phase = .placing
    }

    func load(_ newLevel: Level) {
        level = newLevel
        wells = []
        attempts = 0
        sparksGot = 0
        selected = newLevel.attract > 0 ? 1 : -1
        showHint = PlayerProgress.shared.revealed.contains(newLevel.id)
        phase = .placing
        onLevelChanged?()
    }

    func retry() {
        phase = .placing
    }
}
