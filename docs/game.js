"use strict";
// Pullstar for the web. The physics mirrors Pullstar/Game/Simulator.swift exactly (y points up).
const SW = 400, SH = 700, RAD = 10, DT = 1 / 120, GRAV = -420, WK = 3e6, MIND2 = 1600, MAXSP = 900, REST = 0.55, FRIC = 0.995,
  PADMIN = 520, BUMPMIN = 380, SPARKR = 12, GOALR = 22, MAXSTEPS = 1200;
const BOUNDS = [[0, -60, 0, SH], [SW, -60, SW, SH], [0, SH, SW, SH]];
const C = { bg: "#0a0d1c", board: "#121529", wall: "#9eb8f2", spike: "#ff4d61", pad: "#59f28c", bumper: "#ff9e40", att: "#9466ff", rep: "#ff598c", goal: "#4debff", spark: "#ffdb59" };
const store = { get: (k, d) => { try { const v = localStorage.getItem("pullstar." + k); return v == null ? d : JSON.parse(v); } catch { return d; } },
  set: (k, v) => { try { localStorage.setItem("pullstar." + k, JSON.stringify(v)); } catch {} } };
const buzz = (p) => navigator.vibrate && navigator.vibrate(p);
let stars = store.get("stars", {});

function Sim(level, wells) {
  const W = wells.concat(level.fixed.map((f) => ({ x: f[0], y: f[1], s: f[2] })));
  const walls = BOUNDS.concat(level.walls);
  const s = { px: level.spawn[0], py: level.spawn[1], vx: level.vel[0] || 0, vy: level.vel[1] || 0, state: "running", steps: 0, got: level.sparks.map(() => false), events: [] };
  const seg = (q) => {
    const [x1, y1, x2, y2] = q, ex = x2 - x1, ey = y2 - y1, l2 = ex * ex + ey * ey;
    let t = ((s.px - x1) * ex + (s.py - y1) * ey) / l2; t = t < 0 ? 0 : t > 1 ? 1 : t;
    const cx = x1 + t * ex, cy = y1 + t * ey, dx = s.px - cx, dy = s.py - cy, d2 = dx * dx + dy * dy;
    if (d2 >= RAD * RAD) return null;
    const d = Math.sqrt(d2); let nx, ny;
    if (d < 1e-6) { const l = Math.sqrt(l2); nx = -ey / l; ny = ex / l; } else { nx = dx / d; ny = dy / d; }
    return [cx, cy, nx, ny];
  };
  s.step = () => {
    s.events = [];
    if (s.state !== "running") return s.state;
    let ax = 0, ay = GRAV;
    for (const w of W) { const dx = w.x - s.px, dy = w.y - s.py; let d2 = dx * dx + dy * dy; if (d2 < MIND2) d2 = MIND2; const d = Math.sqrt(d2), f = w.s * WK / d2; ax += f * dx / d; ay += f * dy / d; }
    s.vx += ax * DT; s.vy += ay * DT;
    const sp2 = s.vx * s.vx + s.vy * s.vy;
    if (sp2 > MAXSP * MAXSP) { const k = MAXSP / Math.sqrt(sp2); s.vx *= k; s.vy *= k; }
    s.px += s.vx * DT; s.py += s.vy * DT;
    for (const q of walls) {
      const h = seg(q); if (!h) continue; const [cx, cy, nx, ny] = h;
      s.px = cx + nx * RAD; s.py = cy + ny * RAD;
      const vn = s.vx * nx + s.vy * ny;
      if (vn < 0) { const tx = s.vx - vn * nx, ty = s.vy - vn * ny; s.vx = tx * FRIC - REST * vn * nx; s.vy = ty * FRIC - REST * vn * ny; s.events.push(["wall", -vn]); }
    }
    for (const q of level.pads) {
      const h = seg(q); if (!h) continue; const [cx, cy, nx, ny] = h;
      s.px = cx + nx * RAD; s.py = cy + ny * RAD;
      const vn = s.vx * nx + s.vy * ny;
      if (vn < 0) { let out = -vn; if (out < PADMIN) out = PADMIN; const tx = s.vx - vn * nx, ty = s.vy - vn * ny; s.vx = tx + out * nx; s.vy = ty + out * ny; s.events.push(["pad"]); }
    }
    for (const q of level.spikes) if (seg(q)) { s.state = "died"; return s.state; }
    level.bumpers.forEach((b, i) => {
      const [bx, by, br] = b, dx = s.px - bx, dy = s.py - by, d2 = dx * dx + dy * dy, rr = RAD + br;
      if (d2 < rr * rr && d2 > 1e-9) {
        const d = Math.sqrt(d2), nx = dx / d, ny = dy / d; s.px = bx + nx * rr; s.py = by + ny * rr;
        const vn = s.vx * nx + s.vy * ny;
        if (vn < 0) { let out = -vn * 1.05; if (out < BUMPMIN) out = BUMPMIN; const tx = s.vx - vn * nx, ty = s.vy - vn * ny; s.vx = tx + out * nx; s.vy = ty + out * ny; s.events.push(["bumper", i]); }
      }
    });
    const sr = RAD + SPARKR;
    level.sparks.forEach((p, i) => { if (s.got[i]) return; const dx = s.px - p[0], dy = s.py - p[1]; if (dx * dx + dy * dy < sr * sr) { s.got[i] = true; s.events.push(["spark", i]); } });
    const gdx = s.px - level.goal[0], gdy = s.py - level.goal[1];
    if (gdx * gdx + gdy * gdy < GOALR * GOALR) { s.state = "won"; return s.state; }
    if (s.py < -40) { s.state = "lost"; return s.state; }
    s.steps++; if (s.steps >= MAXSTEPS) s.state = "timeout";
    return s.state;
  };
  s.stars = () => (s.state === "won" ? 1 + s.got.filter(Boolean).length : 0);
  return s;
}
function validPlace(x, y, L, others) {
  if (x < 25 || x > 375 || y < 25 || y > 675) return false;
  if ((x - L.spawn[0]) ** 2 + (y - L.spawn[1]) ** 2 < 45 * 45) return false;
  if ((x - L.goal[0]) ** 2 + (y - L.goal[1]) ** 2 < 35 * 35) return false;
  for (const r of L.noplace) if (x >= r[0] && x <= r[0] + r[2] && y >= r[1] && y <= r[1] + r[3]) return false;
  for (const w of others) if ((x - w.x) ** 2 + (y - w.y) ** 2 < 30 * 30) return false;
  return true;
}

// ---------- game state ----------
let L = null, wells = [], selected = 1, phase = "placing", msg = "", sim = null, trail = [], lastTrail = [], showHint = false, flashes = [];
const left = (s) => (s > 0 ? L.attract : L.repel) - wells.filter((w) => Math.sign(w.s) === s).length;
function loadLevel(id) {
  L = LEVELS.find((l) => l.id === id); wells = []; phase = "placing"; msg = ""; sim = null; trail = []; lastTrail = []; showHint = false;
  selected = L.attract > 0 ? 1 : -1; store.set("last", id); hideOv(); renderUI();
}
function launch() { if (phase === "running") { phase = "placing"; sim = null; renderUI(); return; } sim = Sim(L, wells.map((w) => ({ ...w }))); trail = []; phase = "running"; msg = ""; renderUI(); }
function finish() {
  lastTrail = trail.slice();
  if (sim.state === "won") {
    const n = sim.stars(); stars[L.id] = Math.max(stars[L.id] || 0, n); store.set("stars", stars); phase = "won"; buzz([20, 40, 80]);
    showWon(n);
  } else { phase = "failed"; msg = { died: "Spiked! Adjust your wells.", lost: "The orb fell out. Try again.", timeout: "The orb got stuck. Try again." }[sim.state]; buzz(50); }
  sim = null; renderUI();
}
function toggleHint() {
  if (!L) return;
  if (!showHint) { showHint = true; renderUI(); return; }
  wells = L.hint.map((h) => ({ x: h[0], y: h[1], s: h[2] })); phase = "placing"; renderUI();
}

// ---------- canvas ----------
const cv = document.getElementById("cv"), ctx = cv.getContext("2d");
let scale = 1;
function layout() {
  const st = document.getElementById("stage"), dpr = window.devicePixelRatio || 1;
  scale = Math.min(st.clientWidth / SW, st.clientHeight / SH);
  cv.style.width = SW * scale + "px"; cv.style.height = SH * scale + "px"; cv.width = SW * scale * dpr; cv.height = SH * scale * dpr;
  ctx.setTransform(scale * dpr, 0, 0, scale * dpr, 0, 0);
}
window.addEventListener("resize", layout);
const Y = (y) => SH - y; // sim y-up → canvas y-down
function line(q, color, w) { ctx.strokeStyle = color; ctx.lineWidth = w; ctx.lineCap = "round"; ctx.beginPath(); ctx.moveTo(q[0], Y(q[1])); ctx.lineTo(q[2], Y(q[3])); ctx.stroke(); }
let t0 = 0;
function draw(now) {
  t0 = now / 1000;
  ctx.fillStyle = C.board; ctx.fillRect(0, 0, SW, SH);
  ctx.fillStyle = "rgba(255,255,255,.05)"; for (let i = 0; i < 40; i++) { const x = (i * 97) % SW, y = (i * 233) % SH; ctx.fillRect(x, y, 2, 2); }
  for (const r of L.noplace) {
    ctx.save(); ctx.beginPath(); ctx.rect(r[0], Y(r[1] + r[3]), r[2], r[3]); ctx.clip();
    ctx.fillStyle = "rgba(255,255,255,.04)"; ctx.fill(); ctx.strokeStyle = "rgba(255,255,255,.12)"; ctx.lineWidth = 2;
    for (let k = -SH; k < SW + SH; k += 16) { ctx.beginPath(); ctx.moveTo(k, 0); ctx.lineTo(k + SH, SH); ctx.stroke(); }
    ctx.restore();
  }
  for (const q of L.walls) { line(q, "rgba(158,184,242,.18)", 14); line(q, C.wall, 6); }
  for (const q of L.pads) { line(q, "rgba(89,242,140,.25)", 16); line(q, C.pad, 7); }
  for (const q of L.spikes) {
    line(q, C.spike, 4);
    const [x1, y1, x2, y2] = q, len = Math.hypot(x2 - x1, y2 - y1), n = Math.max(2, Math.floor(len / 14)), nx = -(y2 - y1) / len, ny = (x2 - x1) / len;
    ctx.fillStyle = C.spike;
    for (let i = 0; i < n; i++) {
      const a = i / n, b = (i + 1) / n, m = (a + b) / 2;
      ctx.beginPath(); ctx.moveTo(x1 + (x2 - x1) * a, Y(y1 + (y2 - y1) * a)); ctx.lineTo(x1 + (x2 - x1) * m + nx * 10, Y(y1 + (y2 - y1) * m + ny * 10));
      ctx.lineTo(x1 + (x2 - x1) * b, Y(y1 + (y2 - y1) * b)); ctx.fill();
      ctx.beginPath(); ctx.moveTo(x1 + (x2 - x1) * a, Y(y1 + (y2 - y1) * a)); ctx.lineTo(x1 + (x2 - x1) * m - nx * 10, Y(y1 + (y2 - y1) * m - ny * 10));
      ctx.lineTo(x1 + (x2 - x1) * b, Y(y1 + (y2 - y1) * b)); ctx.fill();
    }
  }
  L.bumpers.forEach((b, i) => {
    const f = flashes.find((x) => x.b === i), k = f ? 1 + 0.15 * (1 - f.age / 0.2) : 1;
    ctx.fillStyle = C.bumper; ctx.strokeStyle = "#fff"; ctx.lineWidth = 3; ctx.beginPath(); ctx.arc(b[0], Y(b[1]), b[2] * k, 0, 7); ctx.fill(); ctx.stroke();
    ctx.fillStyle = "rgba(0,0,0,.25)"; ctx.beginPath(); ctx.arc(b[0], Y(b[1]), b[2] * 0.45, 0, 7); ctx.fill();
  });
  const g = L.goal, gp = 1 + 0.1 * Math.sin(t0 * 3);
  ctx.strokeStyle = C.goal; ctx.lineWidth = 4; ctx.fillStyle = "rgba(77,235,255,.18)"; ctx.beginPath(); ctx.arc(g[0], Y(g[1]), GOALR * gp, 0, 7); ctx.fill(); ctx.stroke();
  ctx.beginPath(); ctx.arc(g[0], Y(g[1]), GOALR * 0.45, 0, 7); ctx.fillStyle = C.goal; ctx.fill();
  const got = sim ? sim.got : L.sparks.map(() => false);
  L.sparks.forEach((p, i) => { if (got[i]) return; ctx.save(); ctx.translate(p[0], Y(p[1])); ctx.rotate(t0); ctx.fillStyle = C.spark; star(0, 0, SPARKR, 5); ctx.restore(); });
  const drawWell = (w, fixed, ghost) => {
    const col = w.s > 0 ? C.att : C.rep, x = w.x, y = Y(w.y);
    ctx.globalAlpha = ghost ? 0.4 : 1;
    for (let k = 0; k < 3; k++) { const ph = ((t0 * 0.8 + k / 3) % 1), r = w.s > 0 ? 60 * (1 - ph) + 14 : 14 + 60 * ph; ctx.strokeStyle = col; ctx.globalAlpha = (ghost ? 0.2 : 0.45) * (1 - Math.abs(ph - 0.5) * 1.6); ctx.lineWidth = 2; ctx.beginPath(); ctx.arc(x, y, r, 0, 7); ctx.stroke(); }
    ctx.globalAlpha = ghost ? 0.45 : 1; ctx.fillStyle = col; ctx.strokeStyle = fixed ? "rgba(255,255,255,.8)" : col; ctx.lineWidth = 3;
    ctx.setLineDash(ghost ? [4, 4] : []); ctx.beginPath(); ctx.arc(x, y, 14, 0, 7); ctx.fill(); ctx.stroke(); ctx.setLineDash([]);
    ctx.fillStyle = "#fff"; ctx.font = "bold 18px system-ui"; ctx.textAlign = "center"; ctx.textBaseline = "middle"; ctx.fillText(w.s > 0 ? "+" : "−", x, y + 1);
    if (fixed) { ctx.strokeStyle = "#fff"; ctx.lineWidth = 1.5; ctx.beginPath(); ctx.arc(x, y, 19, 0, 7); ctx.stroke(); }
    ctx.globalAlpha = 1;
  };
  if (showHint) L.hint.forEach((h) => drawWell({ x: h[0], y: h[1], s: h[2] }, false, true));
  L.fixed.forEach((f) => drawWell({ x: f[0], y: f[1], s: f[2] }, true));
  wells.forEach((w) => drawWell(w, false));
  const tr = phase === "running" ? trail : lastTrail;
  if (tr.length > 1) { ctx.strokeStyle = phase === "running" ? "rgba(255,255,255,.5)" : "rgba(255,255,255,.18)"; ctx.lineWidth = 3; ctx.setLineDash(phase === "running" ? [] : [3, 6]); ctx.beginPath(); tr.forEach((p, i) => (i ? ctx.lineTo(p[0], Y(p[1])) : ctx.moveTo(p[0], Y(p[1])))); ctx.stroke(); ctx.setLineDash([]); }
  const ox = sim ? sim.px : L.spawn[0], oy = sim ? sim.py : L.spawn[1];
  ctx.fillStyle = "#fff"; ctx.shadowColor = "#fff"; ctx.shadowBlur = 16; ctx.beginPath(); ctx.arc(ox, Y(oy), RAD, 0, 7); ctx.fill(); ctx.shadowBlur = 0;
  if (!sim && (L.vel[0] || L.vel[1])) { ctx.strokeStyle = "rgba(255,255,255,.5)"; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(ox, Y(oy)); ctx.lineTo(ox + L.vel[0] * 0.18, Y(oy + L.vel[1] * 0.18)); ctx.stroke(); }
  flashes.forEach((f) => { if (f.x != null) { ctx.globalAlpha = 1 - f.age / 0.4; ctx.strokeStyle = C.spark; ctx.lineWidth = 3; ctx.beginPath(); ctx.arc(f.x, Y(f.y), 12 + 40 * f.age, 0, 7); ctx.stroke(); ctx.globalAlpha = 1; } });
}
function star(x, y, r, n) { ctx.beginPath(); for (let i = 0; i < n * 2; i++) { const a = -Math.PI / 2 + i * Math.PI / n, rr = i % 2 ? r * 0.45 : r; ctx.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr); } ctx.closePath(); ctx.fill(); }
let last = performance.now(), acc = 0;
function frame(now) {
  const dt = Math.min(0.05, (now - last) / 1000); last = now;
  flashes.forEach((f) => (f.age += dt)); flashes = flashes.filter((f) => f.age < 0.4);
  if (L && phase === "running" && sim) {
    acc += dt;
    while (acc >= DT && sim && sim.state === "running") {
      acc -= DT; sim.step(); if (sim.steps % 3 === 0) trail.push([sim.px, sim.py]);
      for (const e of sim.events) { if (e[0] === "spark") { const p = L.sparks[e[1]]; flashes.push({ x: p[0], y: p[1], age: 0 }); buzz(12); } if (e[0] === "bumper") { flashes.push({ b: e[1], age: 0 }); buzz(8); } if (e[0] === "pad") buzz(8); }
    }
    if (sim && sim.state !== "running") { trail.push([sim.px, sim.py]); const s = sim; draw(now); sim = s; finish(); }
  } else acc = 0;
  if (L) draw(now);
  requestAnimationFrame(frame);
}

// ---------- input: tap to place / remove, drag to move ----------
let drag = null;
const toSim = (ev) => { const r = cv.getBoundingClientRect(); return { x: (ev.clientX - r.left) / scale, y: SH - (ev.clientY - r.top) / scale }; };
cv.addEventListener("pointerdown", (ev) => {
  if (!L || phase === "running" || phase === "won") return;
  cv.setPointerCapture(ev.pointerId);
  const p = toSim(ev), hit = wells.findIndex((w) => (w.x - p.x) ** 2 + (w.y - p.y) ** 2 < 26 * 26);
  if (phase === "failed") { phase = "placing"; msg = ""; }
  drag = { idx: hit, start: p, moved: false };
});
cv.addEventListener("pointermove", (ev) => {
  if (!drag || drag.idx < 0) return;
  const p = toSim(ev); if ((p.x - drag.start.x) ** 2 + (p.y - drag.start.y) ** 2 > 64) drag.moved = true;
  if (drag.moved) { const others = wells.filter((_, i) => i !== drag.idx); if (validPlace(p.x, p.y, L, others)) { wells[drag.idx].x = Math.round(p.x); wells[drag.idx].y = Math.round(p.y); } }
});
cv.addEventListener("pointerup", (ev) => {
  if (!drag) return; const d = drag; drag = null;
  if (d.idx >= 0) { if (!d.moved) { wells.splice(d.idx, 1); buzz(6); renderUI(); } return; }
  const p = toSim(ev);
  let type = selected; if (left(type) <= 0) { type = -type; if (left(type) <= 0) { flashTip("No wells left. Tap a well to remove it."); return; } }
  if (!validPlace(p.x, p.y, L, wells)) { flashTip("Can't place a well there."); buzz(30); return; }
  wells.push({ x: Math.round(p.x), y: Math.round(p.y), s: type }); buzz(8);
  if (left(selected) <= 0 && left(-selected) > 0) selected = -selected;
  renderUI();
});

// ---------- UI ----------
let tipT;
function flashTip(t) { const el = document.getElementById("tip"); el.textContent = t; clearTimeout(tipT); tipT = setTimeout(renderUI, 1600); }
function renderUI() {
  if (!L) return;
  document.getElementById("title").innerHTML = `${L.id}. ${L.name}<small>${"★".repeat(stars[L.id] || 0)}${"☆".repeat(3 - (stars[L.id] || 0))} · ${L.pack ? "Deep Field" : "First Light"}</small>`;
  document.getElementById("tip").textContent = msg || (phase === "placing" && !wells.length ? (L.tip || "Tap to place wells, then Launch. Tap a well to remove it, drag to move it.") : showHint ? "Dashed wells show the hint. Tap 💡 again to place them." : "");
  document.getElementById("hintb").textContent = showHint ? "💡 Use" : "💡";
  const a = L.attract ? `<button class="att ${selected > 0 ? "sel" : ""}" onclick="selected=1;renderUI()">＋ ×${left(1)}</button>` : "";
  const r = L.repel ? `<button class="rep ${selected < 0 ? "sel" : ""}" onclick="selected=-1;renderUI()">− ×${left(-1)}</button>` : "";
  document.getElementById("bar").innerHTML = `${a}${r}<button onclick="wells=[];phase='placing';msg='';renderUI()" ${phase === "running" ? "disabled" : ""}>Clear</button>
    <button class="go" onclick="launch()">${phase === "running" ? "■ Stop" : "▶ Launch"}</button>`;
}
function hideOv() { document.getElementById("ov").style.display = "none"; }
function showMenu() {
  const ov = document.getElementById("ov"); ov.style.display = "flex"; phase = phase === "running" ? "placing" : phase; sim = null;
  const total = Object.values(stars).reduce((a, b) => a + b, 0);
  const unlocked = (id) => id === 1 || (stars[id - 1] || 0) > 0 || (stars[id] || 0) > 0;
  const pack = (p, name) => `<h2>${name}</h2><div class="grid">${LEVELS.filter((l) => l.pack === p).map((l) =>
    `<div class="lv ${unlocked(l.id) ? "" : "locked"}" ${unlocked(l.id) ? `onclick="loadLevel(${l.id})"` : ""}>${l.id}<small>${"★".repeat(stars[l.id] || 0) || "&nbsp;"}</small></div>`).join("")}</div>`;
  ov.innerHTML = `<h1>PULLSTAR</h1><p class="muted">Place gravity wells, launch the orb, reach the portal. Grab both ✦ sparks for three stars.</p>
    <p class="muted">★ ${total} / ${LEVELS.length * 3}</p>${pack(0, "First Light")}${pack(1, "Deep Field")}
    ${L ? `<button class="wide" onclick="hideOv();renderUI()">Back to level ${L.id}</button>` : ""}`;
}
function showWon(n) {
  const ov = document.getElementById("ov"); ov.style.display = "flex";
  const next = LEVELS.find((l) => l.id === L.id + 1);
  ov.innerHTML = `<h2>${L.name}</h2><div class="stars">${"★".repeat(n)}${"☆".repeat(3 - n)}</div>
    <p class="muted">${n === 3 ? "Perfect! Both sparks collected." : "Collect both sparks on the way for 3 stars."}</p>
    ${next ? `<button class="wide go" onclick="loadLevel(${next.id})">Next level ›</button>` : `<p>🎉 You finished every level!</p>`}
    <button class="wide" onclick="hideOv();phase='placing';renderUI()">Replay</button><button class="wide" onclick="showMenu()">Levels</button>`;
}

loadLevel(store.get("last", 1));
layout();
if (!Object.keys(stars).length) showMenu();
requestAnimationFrame(frame);
