# Pullstar

An original SpriteKit physics puzzle game for iOS 17+. Drop gravity wells on the board (purple wells pull, pink wells push), hit **Launch**, and steer the glowing orb into the goal ring. Collect both sparks for 3 stars.

- 24 handmade levels in two packs: **First Light** (1–12, free) and **Deep Field** (13–24, in-app purchase).
- Elements: walls, spike strips, bounce pads, bumpers, fixed wells and no-place zones.
- Deterministic fixed-step physics (`Pullstar/Game/Simulator.swift`), mirrored by `tools/sim.py`.
- Every level is proven 3-star solvable: `tools/solve.py` searches placements, `tools/finalize.py` stores a robust solution as the level's hint, and CI replays each hint through the Swift simulator (`tools/verify`).

## Monetisation (StoreKit 2)

| Product ID | Type | What |
|---|---|---|
| `com.mabram12.pullstar.deepfield` | Non-consumable | Unlocks levels 13–24 |
| `com.mabram12.pullstar.hints10` | Consumable | +10 hints |
| `com.mabram12.pullstar.hints30` | Consumable | +30 hints |

Players start with 3 free hints. A hint reveals ghost wells for one level permanently; tapping the bulb again places them.

**Sideload tester unlock:** CI builds compile with `SIDELOAD_BUILD`. In Settings, tap *Version* 7 times to show *Tester unlock* (all levels + unlimited hints). App Store builds don't include it.

## Building

CI (`.github/workflows/build.yml`) runs on `macos-15`, generates the project with XcodeGen, builds unsigned and publishes `Pullstar.ipa` on the rolling **latest** release for Sideloadly.

Local: `brew install xcodegen && xcodegen generate && open Pullstar.xcodeproj`.

## Editing levels

```
cd tools
python3 levels.py                         # writes levels_raw.json
python3 solve.py levels_raw.json sol.json # search solutions
python3 finalize.py                       # picks hints, writes ../Pullstar/Resources/levels.json
```
