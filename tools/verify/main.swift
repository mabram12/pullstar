import Foundation

// Replays every level's hint through the Swift simulator and checks it earns 3 stars,
// proving Simulator.swift matches tools/sim.py.
let path = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Pullstar/Resources/levels.json"
let data = try Data(contentsOf: URL(fileURLWithPath: path))
let levels = try JSONDecoder().decode([Level].self, from: data)
var failures = 0
for level in levels {
    let wells = level.hint.map { Well(x: $0[0], y: $0[1], s: $0[2]) }
    let sim = Simulator(level: level, wells: wells)
    let state = sim.run()
    let empty = Simulator(level: level, wells: []).run()
    let ok = sim.stars == 3 && empty != .won
    print(String(format: "L%02d %-16@ %@ stars=%d steps=%d empty=%@", level.id, level.name as NSString, ok ? "OK  " : "FAIL", sim.stars, sim.steps, "\(empty)"), state)
    if !ok { failures += 1 }
}
if failures > 0 {
    print("\(failures) level(s) failed verification")
    exit(1)
}
print("All \(levels.count) levels verified.")
