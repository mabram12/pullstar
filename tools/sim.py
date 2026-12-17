"""Reference simulator for Pullstar. Must mirror Pullstar/Game/Simulator.swift exactly.

World: 400 x 700 units, y up. Orb radius 10. Fixed step 1/120 s.
"""
import math

W, H = 400.0, 700.0
R = 10.0
DT = 1.0 / 120.0
G = -420.0
K = 3.0e6
MIN_D2 = 1600.0
MAX_SPEED = 900.0
WALL_REST = 0.55
FRICTION = 0.995
PAD_MIN = 520.0
BUMP_MIN = 380.0
SPARK_R = 12.0
GOAL_R = 22.0
MAX_STEPS = 1200

BOUNDS = [[0.0, -60.0, 0.0, H], [W, -60.0, W, H], [0.0, H, W, H]]

# result codes
RUNNING, WON, DIED, LOST, TIMEOUT = 0, 1, 2, 3, 4


class Sim:
    def __init__(self, level, wells):
        self.lv = level
        self.wells = [tuple(map(float, w)) for w in wells] + [tuple(map(float, w)) for w in level.get("fixed", [])]
        self.walls = BOUNDS + [list(map(float, s)) for s in level.get("walls", [])]
        self.pads = [list(map(float, s)) for s in level.get("pads", [])]
        self.spikes = [list(map(float, s)) for s in level.get("spikes", [])]
        self.bumpers = [list(map(float, b)) for b in level.get("bumpers", [])]
        self.sparks = [list(map(float, s)) for s in level.get("sparks", [])]
        self.got = [False] * len(self.sparks)
        self.px, self.py = map(float, level["spawn"])
        self.vx, self.vy = map(float, level.get("vel", [0, 0]))
        self.gx, self.gy = map(float, level["goal"])
        self.steps = 0
        self.state = RUNNING

    def _seg(self, s):
        x1, y1, x2, y2 = s
        ex = x2 - x1
        ey = y2 - y1
        l2 = ex * ex + ey * ey
        t = ((self.px - x1) * ex + (self.py - y1) * ey) / l2
        if t < 0.0:
            t = 0.0
        elif t > 1.0:
            t = 1.0
        cx = x1 + t * ex
        cy = y1 + t * ey
        dx = self.px - cx
        dy = self.py - cy
        d2 = dx * dx + dy * dy
        if d2 >= R * R:
            return None
        d = math.sqrt(d2)
        if d < 1e-6:
            l = math.sqrt(l2)
            nx = -ey / l
            ny = ex / l
        else:
            nx = dx / d
            ny = dy / d
        return cx, cy, nx, ny

    def step(self):
        if self.state != RUNNING:
            return self.state
        ax = 0.0
        ay = G
        for (wx, wy, ws) in self.wells:
            dx = wx - self.px
            dy = wy - self.py
            d2 = dx * dx + dy * dy
            if d2 < MIN_D2:
                d2 = MIN_D2
            d = math.sqrt(d2)
            f = ws * K / d2
            ax += f * dx / d
            ay += f * dy / d
        self.vx += ax * DT
        self.vy += ay * DT
        sp2 = self.vx * self.vx + self.vy * self.vy
        if sp2 > MAX_SPEED * MAX_SPEED:
            s = MAX_SPEED / math.sqrt(sp2)
            self.vx *= s
            self.vy *= s
        self.px += self.vx * DT
        self.py += self.vy * DT

        for s in self.walls:
            hit = self._seg(s)
            if hit is None:
                continue
            cx, cy, nx, ny = hit
            self.px = cx + nx * R
            self.py = cy + ny * R
            vn = self.vx * nx + self.vy * ny
            if vn < 0.0:
                tx = self.vx - vn * nx
                ty = self.vy - vn * ny
                self.vx = tx * FRICTION - WALL_REST * vn * nx
                self.vy = ty * FRICTION - WALL_REST * vn * ny
        for s in self.pads:
            hit = self._seg(s)
            if hit is None:
                continue
            cx, cy, nx, ny = hit
            self.px = cx + nx * R
            self.py = cy + ny * R
            vn = self.vx * nx + self.vy * ny
            if vn < 0.0:
                out = -vn
                if out < PAD_MIN:
                    out = PAD_MIN
                tx = self.vx - vn * nx
                ty = self.vy - vn * ny
                self.vx = tx + out * nx
                self.vy = ty + out * ny
        for s in self.spikes:
            if self._seg(s) is not None:
                self.state = DIED
                return self.state
        for b in self.bumpers:
            bx, by, br = b
            dx = self.px - bx
            dy = self.py - by
            d2 = dx * dx + dy * dy
            rr = R + br
            if d2 < rr * rr and d2 > 1e-9:
                d = math.sqrt(d2)
                nx = dx / d
                ny = dy / d
                self.px = bx + nx * rr
                self.py = by + ny * rr
                vn = self.vx * nx + self.vy * ny
                if vn < 0.0:
                    out = -vn * 1.05
                    if out < BUMP_MIN:
                        out = BUMP_MIN
                    tx = self.vx - vn * nx
                    ty = self.vy - vn * ny
                    self.vx = tx + out * nx
                    self.vy = ty + out * ny
        for i, sp in enumerate(self.sparks):
            if not self.got[i]:
                dx = self.px - sp[0]
                dy = self.py - sp[1]
                if dx * dx + dy * dy < (R + SPARK_R) * (R + SPARK_R):
                    self.got[i] = True
        dx = self.px - self.gx
        dy = self.py - self.gy
        if dx * dx + dy * dy < GOAL_R * GOAL_R:
            self.state = WON
            return self.state
        if self.py < -40.0:
            self.state = LOST
            return self.state
        self.steps += 1
        if self.steps >= MAX_STEPS:
            self.state = TIMEOUT
        return self.state

    def run(self, trace=None):
        while self.state == RUNNING:
            self.step()
            if trace is not None:
                trace.append((self.px, self.py))
        return self.state

    def stars(self):
        if self.state != WON:
            return 0
        return 1 + sum(1 for g in self.got if g)


def valid_place(level, wells):
    sx, sy = level["spawn"]
    gx, gy = level["goal"]
    for i, (x, y, _s) in enumerate(wells):
        if x < 25 or x > 375 or y < 25 or y > 675:
            return False
        if (x - sx) ** 2 + (y - sy) ** 2 < 45 ** 2:
            return False
        if (x - gx) ** 2 + (y - gy) ** 2 < 35 ** 2:
            return False
        for (rx, ry, rw, rh) in level.get("noplace", []):
            if rx <= x <= rx + rw and ry <= y <= ry + rh:
                return False
        for (x2, y2, _s2) in wells[:i]:
            if (x - x2) ** 2 + (y - y2) ** 2 < 30 ** 2:
                return False
    return True


def play(level, wells):
    s = Sim(level, wells)
    s.run()
    return s.stars()
