import Foundation
import SwiftUI

/// Saved player progress: best stars per level, hint wallet, revealed hints and unlocks.
@MainActor
final class PlayerProgress: ObservableObject {
    static let shared = PlayerProgress()

    static let freeHints = 3

    @Published private(set) var stars: [Int: Int] = [:]
    @Published private(set) var hints: Int
    @Published private(set) var revealed: Set<Int> = []
    @Published var deepFieldOwned: Bool { didSet { defaults.set(deepFieldOwned, forKey: Keys.deepField) } }
    @Published var testerUnlock: Bool { didSet { defaults.set(testerUnlock, forKey: Keys.tester) } }
    @Published var haptics: Bool { didSet { defaults.set(haptics, forKey: Keys.haptics) } }

    private let defaults: UserDefaults

    private enum Keys {
        static let stars = "stars"
        static let hints = "hints"
        static let revealed = "revealed"
        static let deepField = "deepFieldOwned"
        static let tester = "testerUnlock"
        static let haptics = "haptics"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let raw = defaults.dictionary(forKey: Keys.stars) as? [String: Int] {
            var s: [Int: Int] = [:]
            for (k, v) in raw { if let id = Int(k) { s[id] = v } }
            stars = s
        }
        hints = defaults.object(forKey: Keys.hints) as? Int ?? PlayerProgress.freeHints
        revealed = Set(defaults.array(forKey: Keys.revealed) as? [Int] ?? [])
        deepFieldOwned = defaults.bool(forKey: Keys.deepField)
        #if SIDELOAD_BUILD
        testerUnlock = defaults.bool(forKey: Keys.tester)
        #else
        testerUnlock = false
        #endif
        haptics = defaults.object(forKey: Keys.haptics) as? Bool ?? true
    }

    var hasDeepField: Bool { deepFieldOwned || testerUnlock }
    var unlimitedHints: Bool { testerUnlock }
    var totalStars: Int { stars.values.reduce(0, +) }

    func best(_ id: Int) -> Int { stars[id] ?? 0 }

    func isUnlocked(_ level: Level) -> Bool {
        if testerUnlock { return true }
        if level.pack == LevelPack.deepField.rawValue && !hasDeepField { return false }
        if level.id == 1 { return true }
        let first = LevelLibrary.levels(in: LevelPack(rawValue: level.pack) ?? .firstLight).first?.id
        if level.id == first { return true }
        return best(level.id - 1) > 0
    }

    func record(_ id: Int, stars count: Int) {
        guard count > best(id) else { return }
        stars[id] = count
        defaults.set(Dictionary(uniqueKeysWithValues: stars.map { (String($0.key), $0.value) }), forKey: Keys.stars)
    }

    /// Reveals the hint for a level, spending one hint if it was not already shown.
    func revealHint(_ id: Int) -> Bool {
        if revealed.contains(id) { return true }
        if !unlimitedHints {
            guard hints > 0 else { return false }
            hints -= 1
            defaults.set(hints, forKey: Keys.hints)
        }
        revealed.insert(id)
        defaults.set(Array(revealed), forKey: Keys.revealed)
        return true
    }

    func addHints(_ n: Int) {
        hints += n
        defaults.set(hints, forKey: Keys.hints)
    }

    func resetProgress() {
        stars = [:]
        revealed = []
        defaults.removeObject(forKey: Keys.stars)
        defaults.removeObject(forKey: Keys.revealed)
    }
}
