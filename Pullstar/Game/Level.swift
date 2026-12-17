import Foundation

struct Level: Codable, Identifiable, Hashable {
    let id: Int
    let name: String
    let pack: Int
    let spawn: [Double]
    let vel: [Double]
    let goal: [Double]
    let sparks: [[Double]]
    let attract: Int
    let repel: Int
    let walls: [[Double]]
    let spikes: [[Double]]
    let pads: [[Double]]
    let bumpers: [[Double]]
    let fixed: [[Double]]
    let noplace: [[Double]]
    let tip: String
    let hint: [[Double]]
}

enum LevelPack: Int, CaseIterable, Identifiable {
    case firstLight = 0
    case deepField = 1

    var id: Int { rawValue }
    var title: String {
        switch self {
        case .firstLight: return "First Light"
        case .deepField: return "Deep Field"
        }
    }
}

enum LevelLibrary {
    static let all: [Level] = load()

    static func load(bundle: Bundle = .main) -> [Level] {
        guard let url = bundle.url(forResource: "levels", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let levels = try? JSONDecoder().decode([Level].self, from: data) else {
            return []
        }
        return levels
    }

    static func level(_ id: Int) -> Level? { all.first { $0.id == id } }
    static func levels(in pack: LevelPack) -> [Level] { all.filter { $0.pack == pack.rawValue } }
}
