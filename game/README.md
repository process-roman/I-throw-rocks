# Cliff Rocks — Phase 1 core-throw prototype (Godot 4)

Grey-box build of the core loop: pick a rock, flick, watch it fall, see the splash and numbers.
Its only job is to answer one question for **Gate 1**: does the flick feel good, and do people
chase the clean release?

## Run it

1. Install Godot 4.7+ (standard build, not .NET). On Windows: `winget install GodotEngine.GodotEngine`.
2. Open Godot → **Import** → pick `game/project.godot` → **Run** (F5).

The window opens at phone shape (405×720, portrait). On a phone, use **Project → Export** with
the Android or iOS preset; touch works because the game reads touch as mouse input.

## Controls

| Action | Touch / mouse | Keyboard |
|---|---|---|
| Pick one of the three rocks at your feet | tap it | `1` `2` `3` |
| Lean over the edge to peek | press and drag **up** | |
| Wind up | press and drag **down** | |
| Throw | from the wind-up, flick **up** and let go | |
| Aim | flick slightly left / right | |
| Spin (curves in the air) | bow the stroke: bowing right then hooking left spins left | |
| Switch camera in flight | tap (follow → top-down → drone) | |
| Slow motion in flight | hold | |
| Next throw | tap after the splash | `R` new round |
| Spit to read the wind | **Spit** button | `S` |
| Assist arc | **Assist arc** button | `A` |
| Change cliff (12 / 35 / 120 / 300 m) | **Cliff** button | `C` |
| Debug overlay | **Debug** button | `D` / `F3` |

**Clean release:** you get one by letting go while your thumb is still at full speed (≥ 88 % of
the stroke's peak) on a reasonably fast flick. It flashes, buzzes once on phones and adds 8 % power.
If you slow down before lifting off, you lose it. There's no sound in this build; audio comes in Phase 2.

The wind is different every throw: watch the flag and the grass, or spit. On 120 m and 300 m
cliffs a second crosswind layer sits lower down.

## Code map

| File | What it does |
|---|---|
| `scripts/main.gd` | state machine (Pick → Aim/Lean → Wind-up → Flight → Impact), cameras, input, debug text |
| `scripts/flick_analyzer.gd` | turns a touch stroke into power, aim, spin and clean-release |
| `scripts/rock_flight.gd` | deterministic flight: drag, wind, Magnus curve, precomputed at release |
| `scripts/wind_model.gd` | seeded per-throw wind with gusts and a lower layer |
| `scripts/rock_types.gd` | granite / basalt / river stone stats |
| `scripts/greybox_world.gd` | cliff, water, distance buoys, flag, grass, splash |
| `scripts/throw_camera.gd`, `trajectory_preview.gd`, `hud.gd` | camera smoothing, dotted arcs, buttons and labels |

Tuning constants are at the top of `main.gd` (speeds, aim range, clean bonus, slow-mo) and
`flick_analyzer.gd` (gesture thresholds).

## Tests

From the repo root (use the full path to the Godot console exe if `godot` isn't on your PATH):

```powershell
godot --headless --path game --import
```

```powershell
godot --headless --path game --fixed-fps 60 --script res://tests/run_tests.gd
```

These are 33 checks covering flight physics, flick analysis, wind and a full scripted game loop.
The exit code is non-zero on failure.

To render one scripted throw to PNG frames for a visual check (optional args: cliff height, rock index):

```powershell
New-Item -ItemType Directory -Force clips\frames
```

```powershell
godot --path game --script res://tests/capture.gd --write-movie "$PWD\clips\frames\f.png" --fixed-fps 30 -- 300 1
```

(`clips/` is git-ignored.)

## Gate 1 checklist

- 5 testers, each throws 50+ times without being asked to keep going.
- Watch whether they notice the clean release and start chasing it.
- Note where the flick feels wrong (too weak, too twitchy, unwanted spin) and tune the constants.
