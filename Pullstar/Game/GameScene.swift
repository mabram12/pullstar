import SpriteKit
import UIKit

enum Palette {
    static let background = UIColor(red: 0.04, green: 0.05, blue: 0.11, alpha: 1)
    static let board = UIColor(red: 0.07, green: 0.08, blue: 0.17, alpha: 1)
    static let wall = UIColor(red: 0.62, green: 0.72, blue: 0.95, alpha: 1)
    static let spike = UIColor(red: 1.0, green: 0.30, blue: 0.38, alpha: 1)
    static let pad = UIColor(red: 0.35, green: 0.95, blue: 0.55, alpha: 1)
    static let bumper = UIColor(red: 1.0, green: 0.62, blue: 0.25, alpha: 1)
    static let attract = UIColor(red: 0.58, green: 0.42, blue: 1.0, alpha: 1)
    static let repel = UIColor(red: 1.0, green: 0.35, blue: 0.55, alpha: 1)
    static let goal = UIColor(red: 0.30, green: 0.92, blue: 1.0, alpha: 1)
    static let spark = UIColor(red: 1.0, green: 0.86, blue: 0.35, alpha: 1)
    static let orb = UIColor.white
}

final class GameScene: SKScene {
    let model: GameModel

    /// Space left for the SwiftUI HUD, in points.
    var topInset: CGFloat = 120 { didSet { layoutWorld() } }
    var bottomInset: CGFloat = 150 { didSet { layoutWorld() } }

    private let world = SKNode()
    private let staticLayer = SKNode()
    private let hintLayer = SKNode()
    private let wellLayer = SKNode()
    private let fxLayer = SKNode()
    private let orb = SKShapeNode(circleOfRadius: CGFloat(Simulator.radius))
    private let trail = SKShapeNode()
    private var trailPoints: [CGPoint] = []
    private var sparkNodes: [SKNode] = []
    private var bumperNodes: [SKNode] = []
    private var wellNodes: [UUID: SKNode] = [:]

    private var sim: Simulator?
    private var lastTime: TimeInterval = 0
    private var accumulator: Double = 0
    private var resetAt: TimeInterval?

    private var dragging: UUID?
    private var dragMoved = false
    private var dragStart = CGPoint.zero

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let notify = UINotificationFeedbackGenerator()

    init(model: GameModel) {
        self.model = model
        super.init(size: CGSize(width: 400, height: 800))
        scaleMode = .resizeFill
        backgroundColor = Palette.background
        anchorPoint = .zero
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func didMove(to view: SKView) {
        view.isMultipleTouchEnabled = false
        if world.parent == nil {
            addChild(world)
            for layer in [staticLayer, hintLayer, wellLayer, fxLayer] { world.addChild(layer) }
            trail.strokeColor = Palette.orb.withAlphaComponent(0.35)
            trail.lineWidth = 4
            trail.lineCap = .round
            trail.lineJoin = .round
            world.addChild(trail)
            orb.fillColor = Palette.orb
            orb.strokeColor = Palette.goal.withAlphaComponent(0.8)
            orb.lineWidth = 2
            orb.glowWidth = 6
            orb.zPosition = 10
            world.addChild(orb)
        }
        model.onWellsChanged = { [weak self] in self?.syncWells() }
        model.onPhaseChanged = { [weak self] in self?.phaseChanged() }
        model.onLevelChanged = { [weak self] in self?.buildLevel() }
        buildLevel()
        layoutWorld()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        layoutWorld()
    }

    private func layoutWorld() {
        guard size.width > 0, size.height > 0 else { return }
        let availH = max(100, size.height - topInset - bottomInset)
        let scale = min((size.width - 16) / CGFloat(Simulator.width), availH / CGFloat(Simulator.height))
        world.setScale(scale)
        world.position = CGPoint(x: (size.width - CGFloat(Simulator.width) * scale) / 2,
                                 y: bottomInset + (availH - CGFloat(Simulator.height) * scale) / 2)
    }

    // MARK: - Level drawing

    private func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }

    private func line(_ s: [Double], color: UIColor, width: CGFloat) -> SKShapeNode {
        let path = CGMutablePath()
        path.move(to: p(s[0], s[1]))
        path.addLine(to: p(s[2], s[3]))
        let n = SKShapeNode(path: path)
        n.strokeColor = color
        n.lineWidth = width
        n.lineCap = .round
        return n
    }

    private func buildLevel() {
        staticLayer.removeAllChildren()
        fxLayer.removeAllChildren()
        sparkNodes = []
        bumperNodes = []
        let level = model.level

        let board = SKShapeNode(rect: CGRect(x: 0, y: 0, width: Simulator.width, height: Simulator.height), cornerRadius: 14)
        board.fillColor = Palette.board
        board.strokeColor = Palette.wall.withAlphaComponent(0.35)
        board.lineWidth = 3
        staticLayer.addChild(board)

        var rng = SeededRandom(seed: UInt64(level.id) &* 2654435761)
        for _ in 0..<70 {
            let dot = SKShapeNode(circleOfRadius: CGFloat(rng.next(in: 0.6...1.8)))
            dot.fillColor = .white
            dot.strokeColor = .clear
            dot.alpha = CGFloat(rng.next(in: 0.08...0.35))
            dot.position = p(rng.next(in: 8...392), rng.next(in: 8...692))
            staticLayer.addChild(dot)
        }

        for r in level.noplace {
            let rect = CGRect(x: r[0], y: r[1], width: r[2], height: r[3])
            let zone = SKShapeNode(rect: rect)
            zone.fillColor = Palette.spike.withAlphaComponent(0.06)
            zone.strokeColor = Palette.spike.withAlphaComponent(0.35)
            zone.lineWidth = 1.5
            staticLayer.addChild(zone)
            let hatch = CGMutablePath()
            var c = rect.minX + rect.minY - rect.height
            while c < rect.maxX + rect.maxY {
                // line x + y = c, clipped to rect, drawn at 45 degrees
                let x0 = max(rect.minX, c - rect.maxY), x1 = min(rect.maxX, c - rect.minY)
                if x1 > x0 {
                    hatch.move(to: CGPoint(x: x0, y: c - x0))
                    hatch.addLine(to: CGPoint(x: x1, y: c - x1))
                }
                c += 22
            }
            let h = SKShapeNode(path: hatch)
            h.strokeColor = Palette.spike.withAlphaComponent(0.18)
            h.lineWidth = 1.5
            staticLayer.addChild(h)
        }

        for w in level.walls {
            let glow = line(w, color: Palette.wall.withAlphaComponent(0.18), width: 14)
            staticLayer.addChild(glow)
            staticLayer.addChild(line(w, color: Palette.wall, width: 6))
        }

        for s in level.spikes {
            let path = CGMutablePath()
            let dx = s[2] - s[0], dy = s[3] - s[1]
            let len = (dx * dx + dy * dy).squareRoot()
            let ux = dx / len, uy = dy / len
            let nx = -uy, ny = ux
            let teeth = max(2, Int(len / 14))
            let step = len / Double(teeth)
            for side in [1.0, -1.0] {
                path.move(to: p(s[0], s[1]))
                for i in 0..<teeth {
                    let mid = (Double(i) + 0.5) * step
                    let end = Double(i + 1) * step
                    path.addLine(to: p(s[0] + ux * mid + nx * 8 * side, s[1] + uy * mid + ny * 8 * side))
                    path.addLine(to: p(s[0] + ux * end, s[1] + uy * end))
                }
            }
            let n = SKShapeNode(path: path)
            n.strokeColor = Palette.spike
            n.fillColor = Palette.spike.withAlphaComponent(0.25)
            n.lineWidth = 2
            n.lineJoin = .miter
            staticLayer.addChild(n)
        }

        for s in level.pads {
            staticLayer.addChild(line(s, color: Palette.pad.withAlphaComponent(0.25), width: 16))
            staticLayer.addChild(line(s, color: Palette.pad, width: 7))
            let mx = (s[0] + s[2]) / 2, my = (s[1] + s[3]) / 2
            let chevron = SKShapeNode(path: chevronPath())
            chevron.strokeColor = Palette.pad
            chevron.lineWidth = 2.5
            chevron.position = p(mx, my)
            chevron.zRotation = CGFloat(atan2(s[3] - s[1], s[2] - s[0]))
            chevron.run(.repeatForever(.sequence([.fadeAlpha(to: 0.3, duration: 0.6), .fadeAlpha(to: 1, duration: 0.6)])))
            staticLayer.addChild(chevron)
        }

        for b in level.bumpers {
            let n = SKShapeNode(circleOfRadius: CGFloat(b[2]))
            n.fillColor = Palette.bumper.withAlphaComponent(0.25)
            n.strokeColor = Palette.bumper
            n.lineWidth = 4
            n.glowWidth = 3
            n.position = p(b[0], b[1])
            let inner = SKShapeNode(circleOfRadius: CGFloat(b[2]) * 0.45)
            inner.fillColor = Palette.bumper
            inner.strokeColor = .clear
            n.addChild(inner)
            staticLayer.addChild(n)
            bumperNodes.append(n)
        }

        for f in level.fixed {
            let n = makeWellNode(s: f[2], fixed: true)
            n.position = p(f[0], f[1])
            staticLayer.addChild(n)
        }

        let spawn = SKShapeNode(circleOfRadius: 14)
        spawn.strokeColor = Palette.orb.withAlphaComponent(0.3)
        spawn.lineWidth = 2
        spawn.position = p(level.spawn[0], level.spawn[1])
        staticLayer.addChild(spawn)

        let goal = SKNode()
        goal.position = p(level.goal[0], level.goal[1])
        let core = SKShapeNode(circleOfRadius: CGFloat(Simulator.goalR))
        core.fillColor = Palette.goal.withAlphaComponent(0.18)
        core.strokeColor = Palette.goal
        core.lineWidth = 3
        core.glowWidth = 5
        goal.addChild(core)
        let ring = SKShapeNode(path: CGPath(ellipseIn: CGRect(x: -32, y: -32, width: 64, height: 64), transform: nil)
            .copy(dashingWithPhase: 0, lengths: [10, 8]))
        ring.strokeColor = Palette.goal.withAlphaComponent(0.6)
        ring.lineWidth = 2
        ring.run(.repeatForever(.rotate(byAngle: .pi, duration: 4)))
        goal.addChild(ring)
        core.run(.repeatForever(.sequence([.scale(to: 1.1, duration: 0.8), .scale(to: 1.0, duration: 0.8)])))
        staticLayer.addChild(goal)

        for s in level.sparks {
            let n = SKShapeNode(path: starPath(outer: 11, inner: 4.5, points: 4))
            n.fillColor = Palette.spark
            n.strokeColor = Palette.spark.withAlphaComponent(0.6)
            n.glowWidth = 3
            n.position = p(s[0], s[1])
            n.run(.repeatForever(.rotate(byAngle: .pi / 2, duration: 1.6)))
            staticLayer.addChild(n)
            sparkNodes.append(n)
        }

        wellLayer.removeAllChildren()
        wellNodes = [:]
        syncWells()
        resetOrb()
    }

    private func chevronPath() -> CGPath {
        let path = CGMutablePath()
        for off in [-6.0, 4.0] {
            path.move(to: CGPoint(x: -8, y: 6 + off))
            path.addLine(to: CGPoint(x: 0, y: 13 + off))
            path.addLine(to: CGPoint(x: 8, y: 6 + off))
        }
        return path
    }

    private func starPath(outer: CGFloat, inner: CGFloat, points: Int) -> CGPath {
        let path = CGMutablePath()
        for i in 0..<(points * 2) {
            let r = i % 2 == 0 ? outer : inner
            let a = CGFloat(i) * .pi / CGFloat(points) + .pi / 2
            let pt = CGPoint(x: cos(a) * r, y: sin(a) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private func makeWellNode(s: Double, fixed: Bool) -> SKNode {
        let color = s > 0 ? Palette.attract : Palette.repel
        let node = SKNode()
        node.zPosition = 5
        for i in 0..<2 {
            let ring = SKShapeNode(circleOfRadius: 56)
            ring.strokeColor = color.withAlphaComponent(0.45)
            ring.lineWidth = 2
            ring.fillColor = .clear
            let from: CGFloat = s > 0 ? 1.0 : 0.3
            let to: CGFloat = s > 0 ? 0.3 : 1.0
            ring.setScale(from)
            ring.alpha = 0
            let cycle = SKAction.sequence([
                .group([.scale(to: to, duration: 1.4), .sequence([.fadeAlpha(to: 0.9, duration: 0.5), .fadeAlpha(to: 0, duration: 0.9)])]),
                .scale(to: from, duration: 0),
            ])
            ring.run(.sequence([.wait(forDuration: 0.7 * Double(i)), .repeatForever(cycle)]))
            node.addChild(ring)
        }
        let body = SKShapeNode(circleOfRadius: 15)
        body.fillColor = color
        body.strokeColor = fixed ? UIColor.white.withAlphaComponent(0.8) : color.withAlphaComponent(0.6)
        body.lineWidth = fixed ? 3 : 2
        body.glowWidth = 4
        node.addChild(body)
        let glyph = CGMutablePath()
        glyph.move(to: CGPoint(x: -6, y: 0))
        glyph.addLine(to: CGPoint(x: 6, y: 0))
        if s > 0 {
            glyph.move(to: CGPoint(x: 0, y: -6))
            glyph.addLine(to: CGPoint(x: 0, y: 6))
        }
        let g = SKShapeNode(path: glyph)
        g.strokeColor = .white
        g.lineWidth = 3
        g.lineCap = .round
        node.addChild(g)
        if fixed {
            let lock = SKShapeNode(rectOf: CGSize(width: 8, height: 7), cornerRadius: 1.5)
            lock.fillColor = .white
            lock.strokeColor = .clear
            lock.position = CGPoint(x: 15, y: 15)
            node.addChild(lock)
        }
        return node
    }

    // MARK: - Wells

    private func syncWells() {
        let ids = Set(model.wells.map(\.id))
        for (id, node) in wellNodes where !ids.contains(id) {
            node.removeFromParent()
            wellNodes[id] = nil
        }
        for w in model.wells {
            if let node = wellNodes[w.id] {
                node.position = p(w.x, w.y)
            } else {
                let node = makeWellNode(s: w.s, fixed: false)
                node.position = p(w.x, w.y)
                node.setScale(0.2)
                node.run(.scale(to: 1, duration: 0.15))
                wellLayer.addChild(node)
                wellNodes[w.id] = node
            }
        }
        hintLayer.removeAllChildren()
        if model.showHint {
            for h in model.hintWells {
                let color = h.s > 0 ? Palette.attract : Palette.repel
                let ghost = SKShapeNode(path: CGPath(ellipseIn: CGRect(x: -17, y: -17, width: 34, height: 34), transform: nil)
                    .copy(dashingWithPhase: 0, lengths: [6, 5]))
                ghost.strokeColor = color
                ghost.lineWidth = 2.5
                ghost.position = p(h.x, h.y)
                ghost.run(.repeatForever(.sequence([.fadeAlpha(to: 0.35, duration: 0.7), .fadeAlpha(to: 1, duration: 0.7)])))
                hintLayer.addChild(ghost)
            }
        }
    }

    private func wellAt(_ pt: CGPoint) -> PlacedWell? {
        let x = Double(pt.x), y = Double(pt.y)
        func dist(_ w: PlacedWell) -> Double { ((w.x - x) * (w.x - x) + (w.y - y) * (w.y - y)).squareRoot() }
        guard let best = model.wells.min(by: { dist($0) < dist($1) }), dist(best) < 30 else { return nil }
        return best
    }

    // MARK: - Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard model.canEdit, let t = touches.first else { return }
        let pt = t.location(in: world)
        if let w = wellAt(pt) {
            dragging = w.id
            dragMoved = false
            dragStart = pt
            return
        }
        let before = Set(model.wells.map(\.id))
        if model.place(Double(pt.x), Double(pt.y)) {
            if PlayerProgress.shared.haptics { light.impactOccurred() }
            dragging = model.wells.first { !before.contains($0.id) }?.id
            dragMoved = true
            dragStart = pt
        } else {
            flashInvalid(at: pt)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard model.canEdit, let id = dragging, let t = touches.first else { return }
        let pt = t.location(in: world)
        if hypot(pt.x - dragStart.x, pt.y - dragStart.y) > 8 { dragMoved = true }
        guard dragMoved else { return }
        let x = min(375, max(25, Double(pt.x)))
        let y = min(675, max(25, Double(pt.y)))
        if model.canPlace(x, y, ignoring: id) {
            model.move(id, to: x, y)
            wellNodes[id]?.alpha = 1
        } else {
            wellNodes[id]?.alpha = 0.5
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer { dragging = nil }
        guard let id = dragging else { return }
        wellNodes[id]?.alpha = 1
        if !dragMoved {
            if let node = wellNodes[id] {
                node.run(.scale(to: 0.1, duration: 0.1))
            }
            model.remove(id)
            if PlayerProgress.shared.haptics { light.impactOccurred() }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let id = dragging { wellNodes[id]?.alpha = 1 }
        dragging = nil
    }

    private func flashInvalid(at pt: CGPoint) {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -8, y: -8)); path.addLine(to: CGPoint(x: 8, y: 8))
        path.move(to: CGPoint(x: -8, y: 8)); path.addLine(to: CGPoint(x: 8, y: -8))
        let x = SKShapeNode(path: path)
        x.strokeColor = Palette.spike
        x.lineWidth = 3
        x.position = pt
        fxLayer.addChild(x)
        x.run(.sequence([.group([.fadeOut(withDuration: 0.5), .scale(to: 1.6, duration: 0.5)]), .removeFromParent()]))
    }

    // MARK: - Simulation

    private func resetOrb() {
        sim = nil
        orb.removeAllActions()
        orb.position = p(model.level.spawn[0], model.level.spawn[1])
        orb.alpha = 1
        orb.setScale(1)
        trailPoints = []
        trail.path = nil
        for n in sparkNodes {
            n.removeAction(forKey: "collect")
            n.alpha = 1
            n.setScale(1)
            n.isHidden = false
        }
    }

    private func phaseChanged() {
        switch model.phase {
        case .running:
            resetAt = nil
            resetOrb()
            sim = Simulator(level: model.level, wells: model.wells.map(\.well))
            accumulator = 0
            for (_, n) in wellNodes { n.run(.sequence([.scale(to: 1.2, duration: 0.08), .scale(to: 1, duration: 0.12)])) }
        case .placing:
            resetOrb()
        case .failed:
            burst(at: orb.position, color: Palette.spike, count: 14)
            orb.alpha = 0
            resetAt = lastTime + 0.5
        case .won:
            burst(at: orb.position, color: Palette.goal, count: 24)
            orb.run(.group([.scale(to: 0.1, duration: 0.3), .fadeOut(withDuration: 0.3)]))
        }
    }

    override func update(_ currentTime: TimeInterval) {
        let frame = lastTime == 0 ? 0 : min(currentTime - lastTime, 0.05)
        lastTime = currentTime
        if let r = resetAt, currentTime >= r {
            resetAt = nil
            if model.isFailed { resetOrb() }
        }
        guard model.phase == .running, let sim else { return }
        accumulator += frame
        while accumulator >= Simulator.dt && sim.state == .running {
            sim.step()
            accumulator -= Simulator.dt
            for e in sim.events { handle(e) }
        }
        let pos = p(sim.px, sim.py)
        orb.position = pos
        trailPoints.append(pos)
        if trailPoints.count > 28 { trailPoints.removeFirst(trailPoints.count - 28) }
        if trailPoints.count > 1 {
            let path = CGMutablePath()
            path.addLines(between: trailPoints)
            trail.path = path
        }
        if sim.state != .running {
            let haptics = PlayerProgress.shared.haptics
            if sim.state == .won {
                if haptics { notify.notificationOccurred(.success) }
            } else if haptics {
                notify.notificationOccurred(.error)
            }
            model.finish(sim.state, stars: sim.stars)
        }
    }

    private func handle(_ e: SimEvent) {
        switch e {
        case .wall(let speed):
            if speed > 140 && PlayerProgress.shared.haptics { light.impactOccurred(intensity: min(1, CGFloat(speed / 600))) }
        case .pad:
            if PlayerProgress.shared.haptics { medium.impactOccurred() }
            burst(at: orb.position, color: Palette.pad, count: 6)
        case .bumper(let i):
            if PlayerProgress.shared.haptics { medium.impactOccurred() }
            if i < bumperNodes.count {
                bumperNodes[i].run(.sequence([.scale(to: 1.18, duration: 0.06), .scale(to: 1, duration: 0.12)]))
            }
        case .spark(let i):
            model.sparksGot += 1
            if PlayerProgress.shared.haptics { light.impactOccurred() }
            if i < sparkNodes.count {
                let n = sparkNodes[i]
                n.run(.sequence([.group([.scale(to: 2.2, duration: 0.25), .fadeOut(withDuration: 0.25)]), .hide()]), withKey: "collect")
                burst(at: n.position, color: Palette.spark, count: 8)
            }
        }
    }

    private func burst(at pt: CGPoint, color: UIColor, count: Int) {
        for i in 0..<count {
            let d = SKShapeNode(circleOfRadius: 2.5)
            d.fillColor = color
            d.strokeColor = .clear
            d.position = pt
            let a = CGFloat(i) / CGFloat(count) * 2 * .pi
            let dist = CGFloat.random(in: 25...55)
            fxLayer.addChild(d)
            d.run(.sequence([
                .group([.moveBy(x: cos(a) * dist, y: sin(a) * dist, duration: 0.45), .fadeOut(withDuration: 0.45)]),
                .removeFromParent(),
            ]))
        }
    }
}

/// Small deterministic RNG so each level's star field is stable.
struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
    mutating func nextUInt() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
    mutating func next(in range: ClosedRange<Double>) -> Double {
        let unit = Double(nextUInt() >> 11) / Double(1 << 53)
        return range.lowerBound + unit * (range.upperBound - range.lowerBound)
    }
}
