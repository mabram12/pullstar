import Foundation

/// Deterministic orb physics. This must mirror tools/sim.py exactly: level hints are
/// solved by the Python copy and checked against this one in CI (tools/verify).
struct Well: Equatable {
    var x: Double
    var y: Double
    /// +1 pulls the orb in, -1 pushes it away.
    var s: Double
}

enum SimState: Equatable {
    case running, won, died, lost, timeout
}

enum SimEvent {
    case wall(Double)
    case pad
    case bumper(Int)
    case spark(Int)
}

final class Simulator {
    static let width = 400.0
    static let height = 700.0
    static let radius = 10.0
    static let dt = 1.0 / 120.0
    static let gravity = -420.0
    static let wellK = 3.0e6
    static let minD2 = 1600.0
    static let maxSpeed = 900.0
    static let wallRest = 0.55
    static let friction = 0.995
    static let padMin = 520.0
    static let bumpMin = 380.0
    static let sparkR = 12.0
    static let goalR = 22.0
    static let maxSteps = 1200

    static let bounds: [[Double]] = [[0, -60, 0, height], [width, -60, width, height], [0, height, width, height]]

    private(set) var px: Double
    private(set) var py: Double
    private(set) var vx: Double
    private(set) var vy: Double
    private(set) var state: SimState = .running
    private(set) var steps = 0
    private(set) var got: [Bool]
    /// Effects raised during the last step. Purely cosmetic.
    var events: [SimEvent] = []

    private let wells: [Well]
    private let walls: [[Double]]
    private let pads: [[Double]]
    private let spikes: [[Double]]
    private let bumpers: [[Double]]
    private let sparks: [[Double]]
    private let gx: Double
    private let gy: Double

    init(level: Level, wells playerWells: [Well]) {
        wells = playerWells + level.fixed.map { Well(x: $0[0], y: $0[1], s: $0[2]) }
        walls = Simulator.bounds + level.walls
        pads = level.pads
        spikes = level.spikes
        bumpers = level.bumpers
        sparks = level.sparks
        got = Array(repeating: false, count: level.sparks.count)
        px = level.spawn[0]
        py = level.spawn[1]
        vx = level.vel.count > 0 ? level.vel[0] : 0
        vy = level.vel.count > 1 ? level.vel[1] : 0
        gx = level.goal[0]
        gy = level.goal[1]
    }

    var stars: Int {
        guard state == .won else { return 0 }
        return 1 + got.filter { $0 }.count
    }

    private func seg(_ s: [Double]) -> (Double, Double, Double, Double)? {
        let x1 = s[0], y1 = s[1], x2 = s[2], y2 = s[3]
        let ex = x2 - x1
        let ey = y2 - y1
        let l2 = ex * ex + ey * ey
        var t = ((px - x1) * ex + (py - y1) * ey) / l2
        if t < 0.0 {
            t = 0.0
        } else if t > 1.0 {
            t = 1.0
        }
        let cx = x1 + t * ex
        let cy = y1 + t * ey
        let dx = px - cx
        let dy = py - cy
        let d2 = dx * dx + dy * dy
        let r = Simulator.radius
        if d2 >= r * r { return nil }
        let d = d2.squareRoot()
        let nx: Double
        let ny: Double
        if d < 1e-6 {
            let l = l2.squareRoot()
            nx = -ey / l
            ny = ex / l
        } else {
            nx = dx / d
            ny = dy / d
        }
        return (cx, cy, nx, ny)
    }

    @discardableResult
    func step() -> SimState {
        events.removeAll(keepingCapacity: true)
        guard state == .running else { return state }
        let R = Simulator.radius
        let dt = Simulator.dt

        var ax = 0.0
        var ay = Simulator.gravity
        for w in wells {
            let dx = w.x - px
            let dy = w.y - py
            var d2 = dx * dx + dy * dy
            if d2 < Simulator.minD2 { d2 = Simulator.minD2 }
            let d = d2.squareRoot()
            let f = w.s * Simulator.wellK / d2
            ax += f * dx / d
            ay += f * dy / d
        }
        vx += ax * dt
        vy += ay * dt
        let sp2 = vx * vx + vy * vy
        if sp2 > Simulator.maxSpeed * Simulator.maxSpeed {
            let s = Simulator.maxSpeed / sp2.squareRoot()
            vx *= s
            vy *= s
        }
        px += vx * dt
        py += vy * dt

        for s in walls {
            guard let hit = seg(s) else { continue }
            let (cx, cy, nx, ny) = hit
            px = cx + nx * R
            py = cy + ny * R
            let vn = vx * nx + vy * ny
            if vn < 0.0 {
                let tx = vx - vn * nx
                let ty = vy - vn * ny
                vx = tx * Simulator.friction - Simulator.wallRest * vn * nx
                vy = ty * Simulator.friction - Simulator.wallRest * vn * ny
                events.append(.wall(-vn))
            }
        }
        for s in pads {
            guard let hit = seg(s) else { continue }
            let (cx, cy, nx, ny) = hit
            px = cx + nx * R
            py = cy + ny * R
            let vn = vx * nx + vy * ny
            if vn < 0.0 {
                var out = -vn
                if out < Simulator.padMin { out = Simulator.padMin }
                let tx = vx - vn * nx
                let ty = vy - vn * ny
                vx = tx + out * nx
                vy = ty + out * ny
                events.append(.pad)
            }
        }
        for s in spikes {
            if seg(s) != nil {
                state = .died
                return state
            }
        }
        for (i, b) in bumpers.enumerated() {
            let bx = b[0], by = b[1], br = b[2]
            let dx = px - bx
            let dy = py - by
            let d2 = dx * dx + dy * dy
            let rr = R + br
            if d2 < rr * rr && d2 > 1e-9 {
                let d = d2.squareRoot()
                let nx = dx / d
                let ny = dy / d
                px = bx + nx * rr
                py = by + ny * rr
                let vn = vx * nx + vy * ny
                if vn < 0.0 {
                    var out = -vn * 1.05
                    if out < Simulator.bumpMin { out = Simulator.bumpMin }
                    let tx = vx - vn * nx
                    let ty = vy - vn * ny
                    vx = tx + out * nx
                    vy = ty + out * ny
                    events.append(.bumper(i))
                }
            }
        }
        let sr = R + Simulator.sparkR
        for (i, sp) in sparks.enumerated() where !got[i] {
            let dx = px - sp[0]
            let dy = py - sp[1]
            if dx * dx + dy * dy < sr * sr {
                got[i] = true
                events.append(.spark(i))
            }
        }
        let gdx = px - gx
        let gdy = py - gy
        if gdx * gdx + gdy * gdy < Simulator.goalR * Simulator.goalR {
            state = .won
            return state
        }
        if py < -40.0 {
            state = .lost
            return state
        }
        steps += 1
        if steps >= Simulator.maxSteps { state = .timeout }
        return state
    }

    func run() -> SimState {
        while state == .running { step() }
        return state
    }
}

enum Placement {
    static func isValid(_ x: Double, _ y: Double, level: Level, others: [Well]) -> Bool {
        if x < 25 || x > 375 || y < 25 || y > 675 { return false }
        let sx = level.spawn[0], sy = level.spawn[1]
        if (x - sx) * (x - sx) + (y - sy) * (y - sy) < 45 * 45 { return false }
        let gx = level.goal[0], gy = level.goal[1]
        if (x - gx) * (x - gx) + (y - gy) * (y - gy) < 35 * 35 { return false }
        for r in level.noplace where x >= r[0] && x <= r[0] + r[2] && y >= r[1] && y <= r[1] + r[3] {
            return false
        }
        for w in others where (x - w.x) * (x - w.x) + (y - w.y) * (y - w.y) < 30 * 30 {
            return false
        }
        return true
    }
}
