"""Handmade Pullstar levels. Run to write ../Pullstar/Resources/levels.json (without hints).
Board is 400 x 700, y up. Segments are [x1, y1, x2, y2]."""
import json, os

L = []


def lv(name, spawn, goal, sparks, attract=0, repel=0, vel=(0, 0), walls=(), spikes=(), pads=(), bumpers=(), fixed=(), noplace=(), tip=""):
    L.append(dict(id=len(L) + 1, name=name, pack=0 if len(L) < 12 else 1, spawn=list(spawn), vel=list(vel), goal=list(goal),
                  sparks=[list(s) for s in sparks], attract=attract, repel=repel,
                  walls=[list(s) for s in walls], spikes=[list(s) for s in spikes], pads=[list(s) for s in pads],
                  bumpers=[list(b) for b in bumpers], fixed=[list(f) for f in fixed], noplace=[list(n) for n in noplace], tip=tip))


# ---------------- Pack 1: First Light ----------------
lv("First Pull", (80, 620), (310, 330), [(190, 560), (290, 430)], attract=1, vel=(120, 0),
   tip="Drag a well onto the board, then tap Launch. Wells pull the orb toward them.")
lv("Overhang", (320, 640), (80, 200), [(250, 450), (110, 330)], attract=1, vel=(-60, 0),
   walls=[(150, 350, 400, 310)], tip="Pull the orb around the ledge.")
lv("Push Off", (200, 650), (330, 130), [(230, 420), (310, 260)], repel=1,
   spikes=[(110, 260, 290, 260)], tip="Red wells push the orb away.")
lv("Spring Step", (60, 640), (320, 520), [(80, 300), (230, 460)], attract=1, vel=(30, 0),
   pads=[(20, 120, 170, 70)], tip="Green pads launch the orb.")
lv("Ping", (200, 660), (70, 170), [(150, 330), (90, 250)], attract=1,
   bumpers=[(200, 420, 32)], spikes=[(140, 60, 400, 60)], tip="Bumpers kick the orb hard.")
lv("Switchback", (40, 640), (70, 190), [(320, 400), (180, 250)], attract=2, vel=(150, 0),
   walls=[(0, 480, 260, 480), (140, 300, 400, 300)], tip="Two wells this time.")
lv("Keep Out", (200, 660), (340, 120), [(120, 420), (250, 230)], attract=1,
   noplace=[(220, 150, 180, 420)], spikes=[(150, 80, 260, 80)], tip="You can't place wells in hatched zones.")
lv("Fixed Star", (60, 660), (340, 160), [(200, 560), (330, 330)], attract=1, vel=(80, 0),
   fixed=[(200, 380, -1)], tip="Some wells are part of the level.")
lv("Needle", (200, 660), (200, 60), [(120, 400), (280, 250)], attract=1, repel=1,
   walls=[(130, 130, 130, 30), (270, 130, 270, 30)], spikes=[(110, 360, 290, 360)])
lv("Ricochet", (60, 670), (340, 90), [(200, 500), (300, 300)], attract=1, vel=(90, 0),
   bumpers=[(120, 420, 26), (260, 420, 26), (190, 260, 26)], spikes=[(0, 40, 280, 40)])
lv("Slingshot", (200, 660), (330, 520), [(150, 330), (280, 380)], attract=1,
   bumpers=[(200, 250, 30)], spikes=[(0, 40, 400, 40)], tip="Use the bumper as a slingshot.")
lv("Lantern", (50, 660), (350, 80), [(200, 600), (130, 230)], attract=2, repel=1, vel=(100, 0),
   walls=[(0, 520, 300, 520), (100, 380, 400, 380), (0, 220, 300, 220)], spikes=[(330, 470, 400, 470)])

# ---------------- Pack 2: Deep Field ----------------
lv("Undertow", (350, 660), (60, 520), [(200, 300), (90, 400)], attract=1, vel=(-40, 0),
   walls=[(0, 470, 200, 470)], pads=[(140, 90, 300, 60)])
lv("Crossfire", (200, 660), (200, 80), [(80, 360), (320, 260)], attract=1, repel=1,
   fixed=[(90, 500, -1), (310, 500, -1)], spikes=[(150, 300, 250, 300)])
lv("Cradle", (40, 660), (360, 660), [(200, 150), (290, 420)], attract=2, vel=(60, 0),
   pads=[(0, 60, 400, 60)], walls=[(200, 700, 200, 260)], tip="Go under the divider and climb back up.")
lv("Pinball", (200, 670), (60, 620), [(330, 330), (90, 220)], attract=1,
   bumpers=[(200, 520, 24), (140, 360, 24), (270, 220, 24), (100, 120, 24)], spikes=[(0, 30, 400, 30)])
lv("Narrows", (40, 660), (330, 80), [(200, 560), (200, 330)], attract=2, repel=1, vel=(120, 0),
   walls=[(0, 450, 300, 450), (100, 260, 400, 260)])
lv("No Man's Land", (360, 640), (330, 190), [(60, 380), (330, 330)], attract=2, vel=(-150, 0),
   walls=[(140, 480, 400, 480), (0, 300, 260, 300)], noplace=[(100, 0, 200, 700)], spikes=[(0, 40, 400, 40)])
lv("Orbit", (200, 640), (200, 380), [(80, 380), (320, 380)], attract=1, vel=(260, 0),
   noplace=[(150, 330, 100, 100)], spikes=[(0, 150, 400, 150)], tip="Loop around before landing.")
lv("Trampoline", (360, 660), (60, 640), [(200, 400), (60, 300)], attract=1, vel=(-30, 0),
   pads=[(240, 60, 400, 100), (0, 120, 140, 60)], walls=[(140, 700, 140, 450)])
lv("Repulse", (60, 660), (340, 660), [(200, 300), (340, 420)], repel=2, vel=(70, 0),
   walls=[(200, 700, 200, 380)], pads=[(120, 40, 280, 40)])
lv("Gauntlet", (40, 670), (360, 80), [(330, 580), (60, 300)], attract=2, repel=1, vel=(140, 0),
   walls=[(0, 520, 300, 520), (100, 360, 400, 360), (0, 200, 300, 200)],
   spikes=[(100, 522, 200, 522), (200, 358, 300, 358)], bumpers=[(340, 440, 20)])
lv("Black Bloom", (200, 670), (200, 60), [(60, 400), (340, 400)], attract=1, repel=2,
   fixed=[(200, 380, 1)], spikes=[(130, 250, 270, 250)])
lv("Pullstar", (40, 670), (200, 360), [(340, 620), (60, 120)], attract=2, repel=1, vel=(160, 0),
   walls=[(120, 420, 280, 420), (120, 300, 280, 300), (120, 420, 120, 330), (280, 420, 280, 330)],
   spikes=[(0, 40, 400, 40)], tip="The final box. Get inside.")

if __name__ == "__main__":
    try:
        ov = json.load(open(os.path.join(os.path.dirname(__file__), "spark_overrides.json")))
    except FileNotFoundError:
        ov = {}
    for l in L:
        if str(l["id"]) in ov:
            l["sparks"] = ov[str(l["id"])]
    out = os.path.join(os.path.dirname(__file__), "levels_raw.json")
    json.dump(L, open(out, "w"), indent=1)
    print(len(L), "levels ->", out)
