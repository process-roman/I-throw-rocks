# Cliff Rocks — grey-box prototype (Godot 4)

This is the core throw (Phase 1) plus the impact moment (Phase 2), all in grey boxes and synthesised sound.
It exists to answer two questions:
- **Gate 1:** does the flick feel good, and do people chase the clean release?
- **Gate 2:** does the impact feel good enough to rate 4/5?

## Run it

1. Install Godot 4.7+ (standard build, not .NET). On Windows: `winget install GodotEngine.GodotEngine`.
2. Open Godot → **Import** → pick `game/project.godot` → **Run** (F5).

The window opens at phone shape (405×720, portrait). On a phone, use **Project → Export** with the Android
or iOS preset. Touch works because the game reads touch as mouse input.

The first start synthesises all the sounds, which takes a moment; later starts load them from `user://sfx_cache_v1`.

## Cliffs

The **Cliff** button cycles through six test cliffs (`scripts/cliffs.gd`):

| Cliff | Height | What it's for |
|---|---|---|
| Low ledge | 1.5 m | crouched sidearm throw: **skipping**; clear water |
| Old quarry | 12 m | clear water: sunk rocks stay visible on the bottom |
| Frozen lake | 25 m | **thin ice**: punch through, cracks, singing ice |
| Sea cliff | 35 m | the default |
| Headland | 120 m | long fall, free-fall timer, slow last half-second |
| Fjord | 300 m | very long fall, two wind layers |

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
| Watch the replay now | tap after the splash | |
| Change replay angle | tap during the replay (water → side → cliff cam) | |
| Next throw | **Next** button | `R` / `N` |
| Spit to read the wind | **Spit** button | `S` |
| Assist arc | **Assist arc** button | `A` |
| Change cliff | **Cliff** button | `C` |
| Debug overlay | **Debug** button | `D` / `F3` |

## What happens on a throw

1. **Release:**
   - A whoosh plays.
   - A **clean release** (letting go while your thumb is still at ≥ 88% of peak speed) gives a flash, a click, a haptic tick and +8% power.
2. **Fall:**
   - The wind rush rises with the rock's speed.
   - On high cliffs a free-fall timer counts, and the last half-second slows down.
   - The ambience drops out in the last 0.5 s, a beat of silence before the hit.
3. **Impact:**
   - About 3 frames of near-freeze (hit-stop).
   - Then all at once: the splash, the layered sound (thunk + body + spray), screen shake and a haptic hit scaled to weight and energy.
   - Ripple rings and lingering foam spread on the water, and nearby gulls lift off.
   - A delayed echo comes back off the cliff.
4. **Reaction:**
   - The friend (Kai) reacts with a text bubble and a grunt.
   - The score counts up with ticks.
   - The first time you see a splash type, it's flagged as new.
5. **Replay:** an auto-replay plays in slow motion from the best angle. Tap to change the angle.

**Splash types** (`scripts/splash_classifier.gd`) are set by impact speed, entry angle, rock weight and shape,
and tumble (spin plus a late release):

| Splash | When |
|---|---|
| Rip | fast, within 6° of vertical, almost no tumble |
| Kerplunk | small or slow |
| Crown | the everyday splash |
| Column | heavy rock or high energy, steep entry |
| Double Crown | very high energy, steep entry |
| Bellyflop | a flat stone at an angle, or any shallow fast entry |

**Skipping:** flat river stones bounce if they come in shallow enough and fast enough. They lose speed each skip.

**Thin ice:**
- The lake surface is a pre-broken Voronoi sheet.
- A heavy enough hit punches through: cells break out as shards and cracks run along the cell edges.
- A light rock only cracks the ice, then skitters across singing ("pew").
- Holes stay open while you stay on that cliff.

**Perfect throw:** clean release + entry within 20° of vertical + landing inside the orange target ring.
It gets a golden ripple, gold glitter, a chime, a special friend line and +500.

**The world remembers:**
- In clear water, sunk rocks rest on the bottom.
- On ice, rocks stay frozen where they stopped.
- Both persist for the session, per cliff.

## What's placeholder

- **Sound:** every sound is synthesised in `scripts/sfx.gd`. A sound designer should replace them; the layering and timing are what's being tested.
- **VFX:** splashes are particles plus two animated "water sheet" meshes. A VFX artist should redo the look; the shapes, sizes and timings are what's being tested.
- **The friend:** text plus a synthesised grunt. Voice vs. text is still an open question in the blueprint.
- **Not built yet:**
  - persistence across launches (Phase 3 save system);
  - video export (Phase 4);
  - a separate replay of the ice breaking (the replay shows the rock going into the existing hole).

## Code map

| File | What it does |
|---|---|
| `scripts/main.gd` | state machine, input, throw, impact sequence, reaction, replay, remembered rocks, cameras |
| `scripts/flick_analyzer.gd` | turns a touch stroke into power, aim, spin and clean release |
| `scripts/rock_flight.gd` | deterministic flight: drag, wind, spin curve, skips |
| `scripts/splash_classifier.gd` | names the splash |
| `scripts/throw_score.gd`, `scripts/friend.gd` | points, perfect-throw rule, the friend's lines |
| `scripts/ice_sheet.gd` | Voronoi ice, crack graph, punch-through, shards |
| `scripts/splash_fx.gd`, `shaders/splash_sheet.gdshader` | splash VFX per type |
| `scripts/water_surface.gd`, `shaders/water.gdshader` | water: waves, ripple rings, foam, golden ripple |
| `scripts/sfx.gd` | synthesised sounds, buses (echo, ambience duck), wind rush |
| `scripts/birds.gd` | gulls that lift off |
| `scripts/greybox_world.gd`, `scripts/cliffs.gd` | the cliffs and their scenery |
| `scripts/wind_model.gd`, `scripts/rock_types.gd` | seeded wind; rock stats |
| `scripts/throw_camera.gd`, `trajectory_preview.gd`, `hud.gd` | camera + shake, dotted arcs, HUD |

Tuning constants sit at the top of each file. The main ones:
- `main.gd`: speeds, hit-stop, replay timing, target size.
- `splash_classifier.gd`: splash thresholds.
- `rock_flight.gd`: skip rules.
- `ice_sheet.gd`: punch energy.

## Tests

From the repo root (use the full path to the Godot console exe if `godot` isn't on your PATH):

```powershell
godot --headless --path game --import
```

```powershell
godot --headless --path game --fixed-fps 60 --script res://tests/run_tests.gd
```

The suite has 78 checks:
- flight physics, skipping, flick analysis, wind;
- splash classification, score and the perfect-throw rule, friend lines;
- the ice sheet;
- a full scripted game loop that throws once from every cliff.

The exit code is non-zero on failure.

To render one scripted throw (with its reaction and replay) to PNG frames for a visual check:

```powershell
New-Item -ItemType Directory -Force clips\frames
```

```powershell
godot --path game --script res://tests/capture.gd --write-movie "$PWD\clips\frames\f.png" --fixed-fps 30 -- 2 granite
```

The arguments after `--` are the cliff index (0–5, see the table above), the rock (`granite`, `basalt`, `river`) and an optional aim (-1..1).
`clips/` is git-ignored.

## Gate checklists

**Gate 1 (core throw):**
- 5 testers, each throws 50+ times without being asked to keep going.
- Watch whether they notice the clean release and start chasing it.
- Note where the flick feels wrong (too weak, too twitchy, unwanted spin) and tune the constants.

**Gate 2 (impact):**
- A blind playtest: testers rate the impact out of 5. The target is ≥ 4/5.
- Record new clips and compare engagement with the Phase 0 clips.
- Tune how often each splash type comes up. The perfect throw should land about 1 in 20 throws.
