"""Search solutions for each level, verify solvable, record hint solutions.
usage: python3 solve.py levels.json out.json [ids...]
"""
import json, random, sys
from multiprocessing import Pool
from sim import Sim, play, valid_place, WON

SAMPLES = 6000


def rand_wells(level, rng):
    out = []
    for _ in range(level.get("attract", 0)):
        out.append([rng.uniform(25, 375), rng.uniform(25, 675), 1])
    for _ in range(level.get("repel", 0)):
        out.append([rng.uniform(25, 375), rng.uniform(25, 675), -1])
    return out


def robustness(level, wells, stars):
    ok = 0
    n = 0
    for dx in (-4, 0, 4):
        for dy in (-4, 0, 4):
            if dx == 0 and dy == 0:
                continue
            w2 = [[w[0] + dx, w[1] + dy, w[2]] for w in wells]
            n += 1
            if play(level, w2) >= stars:
                ok += 1
    return ok / n


def search(level):
    rng = random.Random(level["id"] * 7919)
    zero = play(level, [])
    best = None  # (stars, robust, wells)
    hits = {1: 0, 2: 0, 3: 0}
    tried = 0
    cands = []
    for _ in range(SAMPLES):
        w = rand_wells(level, rng)
        if not valid_place(level, w):
            continue
        tried += 1
        st = play(level, w)
        if st:
            hits[st] += 1
            cands.append((st, w))
    # refine: hill climb from 3-star or best candidates
    cands.sort(key=lambda c: -c[0])
    top = cands[:25]
    for st, w in top:
        r = robustness(level, w, st)
        if best is None or (st, r) > (best[0], best[1]):
            best = (st, r, w)
    # local improvement around best for stars
    if best:
        st, r, w = best
        for _ in range(1500):
            w2 = [[x + rng.gauss(0, 12), y + rng.gauss(0, 12), s] for x, y, s in w]
            if not valid_place(level, w2):
                continue
            s2 = play(level, w2)
            if s2 > st or (s2 == st and s2 > 0 and rng.random() < 0.15):
                r2 = robustness(level, w2, s2)
                if (s2, r2) > (st, r):
                    st, r, w = s2, r2, w2
        best = (st, r, w)
    return {"id": level["id"], "zero": zero, "tried": tried, "hits": hits,
            "best": best and {"stars": best[0], "robust": round(best[1], 2),
                              "wells": [[round(x, 1), round(y, 1), s] for x, y, s in best[2]]}}


if __name__ == "__main__":
    levels = json.load(open(sys.argv[1]))
    ids = set(int(a) for a in sys.argv[3:])
    todo = [l for l in levels if not ids or l["id"] in ids]
    with Pool(4) as p:
        res = p.map(search, todo)
    out = {}
    try:
        out = json.load(open(sys.argv[2]))
    except Exception:
        pass
    for r in res:
        b = r["best"]
        print(f'L{r["id"]:2d} zero={r["zero"]} tried={r["tried"]} hits={r["hits"]} best={b}')
        out[str(r["id"])] = r
    json.dump(out, open(sys.argv[2], "w"), indent=1)
