# Cliff Rocks — grey-box build (Godot 4)

This build has three parts, all in grey boxes and synthesised sound:
- **Phase 1:** the core throw.
- **Phase 2:** the impact moment.
- **Phase 3:** a two-region career, with stars, pebbles, upgrades, unlocks and a save.
- **Phase 4:** the replay studio with video export, the Supporter pack and rewarded ads (mocked), play stats, a performance governor, settings and onboarding. See `STORE.md` for store prep.

It exists to answer three questions:
- **Gate 1:** does the flick feel good, and do people chase the clean release?
- **Gate 2:** does the impact feel good enough to rate 4/5?
- **Gate 3:** does a new player finish Region 1 in 1–2 sessions without help, and want to keep going?

## Run it

1. Install Godot 4.7+ (standard build, not .NET). On Windows: `winget install GodotEngine.GodotEngine`.
2. Open Godot → **Import** → pick `game/project.godot` → **Run** (F5).

The window opens at phone shape (405×720, portrait). On a phone, use **Project → Export** with the Android
or iOS preset. Touch works because the game reads touch as mouse input.

The placeholder sounds are synthesised by `scripts/sfx.gd` and baked into `audio/baked/`. After changing a sound, re-run `godot --headless --path game --script res://tools/bake_sfx.gd`.

## The career

You start on **Diving Rock**. Each cliff has **three star goals**, shown top left. A goal stays done once you've done it.

**Unlocking:**
- A cliff opens once the cliff before it has at least one star.
- **Lake Country** opens at 9 stars in total.

**The map** (Menu → Map) is a postcard album: every cliff's goals and stars, and a **Throw here** button.

**Region 1, The Old Quarry** (1.5–15 m, clear water, walled in by cut limestone):

| Cliff | Height | Goals |
|---|---|---|
| Diving Rock | 5 m | throw past 15 m · land in the ring · 1.5 m splash |
| The Low Ledge | 1.5 m, crouched sidearm | 2 skips · 4 skips · skip past 26 m |
| Quarry Wall | 8 m | past 28 m · 3 clean releases in a row · 2.5 m splash |
| The Lip | 12 m | land in the ring · make a Column · 3.5 m splash |
| High Shelf (finale) | 15 m | **sink the floating pallet** · throw a perfect · past 35 m |

**Region 2, Lake Country** (18–40 m, pine shores, summer water and winter ice):

| Cliff | Height | Goals |
|---|---|---|
| Boathouse Bluff | 18 m | past 40 m · land in the ring · 5 m splash |
| Pine Point | 22 m, ice | punch through · slide a stone 8 m · punch through inside the ring |
| Echo Crag | 28 m | land in the ring · 3 s of free fall · make a Column |
| Frozen Bay | 32 m, ice | punch through inside the ring · 8 ice cells in 3 throws · past 48 m |
| The Lookout (finale) | 40 m, ice | **shatter the lake: 30 ice cells** · throw a perfect · past 55 m |

**The finales:**
- **The pallet:** rocks that land on it stay there and it rides lower. At 6 kg it sinks to the bottom, where you can see it through the clear water. One boulder does it; so do three cobbles.
- **The lake:** every hole you break counts while you stay on the Lookout. At 30 cells the whole lake breaks up, crack by crack.

**Pebbles:**
- Every throw pays 3, plus 1 per 40 points.
- A goal pays +40, a new splash type +25, a perfect +20, and clearing a cliff for the first time +60.

**Upgrades** (Menu → Upgrades): five levels each, costing 50–390 pebbles a level.

| Upgrade | Per level |
|---|---|
| Arm | +1.1 m/s top throw speed |
| Grip | −18% of the aim wobble a full-power throw has (±4° at full power) |
| Eye | +10% of the arc shown while you wind up (from 30%) |

**Rocks:** three lie at your feet each throw, picked by rarity from the rocks you've unlocked.
On a skipping ledge one of them is always a river stone.

| Rock | Unlocks at | What it does |
|---|---|---|
| River stone | start | flat and light; skips; skids across ice |
| Granite cobble | start | the all-rounder |
| Basalt boulder | 3 ★ | heavy: Columns, big holes in the ice, sinks the pallet alone |
| Sandstone | 8 ★ | **shatters on ice**: two pieces fly on and hit it again |
| Pumice | 13 ★ | **floats**: goes under, pops back up and bobs |
| Obsidian | 18 ★ | rare, glints at your feet; **sleek**: allows twice the Rip angle and wobble |
| Moonstone | Supporter pack | glows; skips well (a thank-you, not an edge) |

**The relaxing safety net:** there are no fail screens. After 10 throws on a cliff with no new star,
Kai gives a tip for the next open goal, and a **Show the arc** button turns on the assist arc.

**The journal** (Menu → Journal) holds the splash types you've seen and how often, your records, and the rocks.

**Settings** (Menu → Settings):
- haptics, left-handed, assist arc; sound, seeing and graphics options (see Phase 4 below); debug overlay;
- **Test cliffs**: adds the Phase 1–2 sandbox to the map;
- **Reset progress**: tap twice; settings, kept clips and the Supporter pack stay.

**The save:**
- It's local JSON at `user://save.json`, written after every throw, purchase and setting change.
- Each write goes to a temp file first, and the previous save is kept as `save.json.bak`. A torn write falls back to the backup.
- The save holds stars, pebbles, upgrades, the journal, records, settings, where you were standing, the rocks resting on each cliff's bottom, saved clips, the Supporter flag and which tips you've seen. Numbers are written at full precision so clips replay exactly.

## Sharing, monetization and polish (Phase 4)

**The replay studio** (Menu → Studio):
- Every landed throw is saved as a clip. The last 5 are kept automatically, and **Keep clip** (bottom right after a throw) holds one for good, up to 20.
- A clip stores only the release (point, velocity, spin, rock, wind seed) and how it landed. The flight is deterministic, so the studio simulates it again.
- **▶ Play** rebuilds the clip's cliff (fresh ice, the pallet) and loops the replay. There are three angles (water, side, cliff top) and three speeds (slow-mo, super slow, real time). The watermark is **CLIFF ROCKS** plus the clip's title. Tap the screen to change the angle; Escape closes the studio.
- **Export video** (desktop) replays the clip once with the controls hidden and writes a 30 fps Motion-JPEG `.avi` to `user://clips/`, then offers **Show file**.
  - On Windows that is `%APPDATA%\Godot\app_userdata\Cliff Rocks\clips`.
  - The video is as big as the window, up to 1080 px wide.
- **Clean view** hides the controls so a phone's own screen recorder gets a clean shot. A native MP4 plus share-sheet export on phones is still to do (see `STORE.md`).
- The **phone-camera frame** setting adds corner brackets and a blinking REC counter to throws and replays.

**The Supporter pack and rewarded ads** (`scripts/store.gd`, a mock for now):
- **The Supporter pack** costs $3.99, under Settings → Supporter pack. It removes ads and adds the **Moonstone** (a pale skipping stone that glows, no better than a river stone) and the **dawn** and **rain** ambiences. A reset keeps it.
- **Rewarded ads** are offered, never forced, at most once every 5 minutes:
  - **▶ Ad: double pebbles** after a throw that paid 15 or more;
  - **▶ Ad: find a rare rock** every 8th throw, which swaps the middle rock at your feet for an obsidian.
- Supporters get the same rewards without the ad.
- The mock shows a "TEST AD" screen with a 5 s countdown (skip = no reward) and a "TEST PURCHASE" confirm. The real StoreKit, Play Billing and ad-network backends plug in behind the same signals.

**Settings and accessibility:**
- Effects and ambience volume, bigger text (+15%), screen shake on/off, and the phone-camera frame.
- **Graphics:** Auto, High or Battery saver.
- The ambience choice (lake, dawn, rain).
- **Share anonymous play stats:** off by default, and it uploads nothing yet.
- Play stats: sessions, throws per session, next-day and next-week return, time to the first throw, throws per star, clips exported.

**Onboarding:**
- On a fresh save, a ghost hand taps the middle rock, then shows the drag-down-and-flick until the first throw.
- After that, Kai gives one-time tips: the goals after the first throw, the map when something unlocks, upgrades once you can afford one.
- The rule is "first throw in under 10 s, no text walls". `first_throw_secs` in the play stats measures it.

**Performance** (`scripts/perf_governor.gd`):
- **Auto** starts on High. If the frame rate stays under 45 fps for two 3-second windows, it drops to Low for the session.
- **Low** means 75% 3D resolution, no MSAA, no sun shadows, half the splash particles and half the trees.
- Splash particles are capped at 1,500 alive at once.
- The sounds are baked to `audio/baked/*.res` (`tools/bake_sfx.gd`), so a phone's first launch doesn't synthesise them.
- The real check, 60 fps on a 3-year-old iPhone, needs a device.

## Test cliffs (sandbox)

Turn on **Test cliffs** in Settings, then pick them at the bottom of the map. The **Next cliff** button cycles through them.
They have no goals and pay no pebbles; the target ring moves every throw.

| Cliff | Height | What it's for |
|---|---|---|
| Low ledge | 1.5 m | crouched sidearm throw: **skipping**; clear water |
| Old quarry | 12 m | clear water: sunk rocks stay visible on the bottom |
| Frozen lake | 25 m | **thin ice**: punch through, cracks, singing ice |
| Sea cliff | 35 m | open sea |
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
| Menu (map, journal, upgrades, settings) | **Menu** button | `M` / `Esc` |
| Assist arc | Settings | `A` |
| Next test cliff (sandbox only) | **Next cliff** button | `C` |
| Debug overlay | Settings | `D` / `F3` |

## What happens on a throw

1. **Release:**
   - A whoosh plays.
   - A **clean release** (letting go while your thumb is still at ≥ 88% of peak speed) gives a flash, a click, a haptic tick and +8% power.
   - A full-power throw wobbles up to ±4° off line; Grip steadies it.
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
   - Goals you just met pop up with a chime, then pebbles, then anything you unlocked.
5. **Replay:** an auto-replay plays in slow motion from the best angle. Tap to change the angle.

**Splash types** (`scripts/splash_classifier.gd`) are set by impact speed, entry angle, rock weight and shape,
and tumble (spin plus a late release):

| Splash | When |
|---|---|
| Rip | fast, within 6° of vertical (12° for obsidian), almost no tumble |
| Kerplunk | small or slow |
| Crown | the everyday splash |
| Column | heavy rock or high energy, steep entry |
| Double Crown | very high energy, steep entry |
| Bellyflop | a flat stone at an angle, or any shallow fast entry |

**Skipping:** flat river stones bounce if they come in shallow enough and fast enough. They lose speed each skip.

**Thin ice:**
- The lake surface is a pre-broken Voronoi sheet.
- Whether a rock goes through depends on its **downward** impact energy (250 J). A heavy rock punches through: cells break out as shards and cracks run along the cell edges.
- A light stone, or one that comes in at a glancing angle, only cracks the ice, then skitters across singing ("pew").
- Holes stay open while you stay on that cliff.

**Perfect throw:** clean release + entry within 20° of vertical + landing inside the orange target ring.
It gets a golden ripple, gold glitter, a chime, a special friend line and +500.
On low cliffs only a gentle lob comes in steep enough.

**The world remembers:**
- In clear water, sunk rocks rest on the bottom.
- On ice, rocks stay frozen where they stopped.
- Both are saved per cliff, so they're still there next launch.

## What's placeholder

- **Sound:** every sound is synthesised in `scripts/sfx.gd`. A sound designer should replace them; the layering and timing are what's being tested.
- **VFX:** splashes are particles plus two animated "water sheet" meshes. A VFX artist should redo the look; the shapes, sizes and timings are what's being tested.
- **Art:** the regions are boxes, cones and colours: the quarry walls, pine shores, snow, sky and water palettes. The hero-cliff art pass is still to come.
- **The friend:** text plus a synthesised grunt. Voice vs. text is still an open question in the blueprint.
- **Store, ads and stats:** mocks and local-only. Real StoreKit, Play Billing, an ad network and a stats backend are decisions listed in `STORE.md`.
- **Not built yet:**
  - phone video export (MP4 + share sheet);
  - a separate replay of the ice breaking in the in-game replay (the studio does rebuild the ice and break it again).

## Content

Career content lives in Godot resources under `content/`. Edit them in the Godot inspector, or as text.

| Path | What it holds |
|---|---|
| `content/index.tres` | the list of regions, rocks and upgrades |
| `content/regions/*.tres` | a region: name, blurb, stars to unlock, its cliffs in order |
| `content/cliffs/*.tres` | a cliff: height, water/ice, wind, target ring, pallet, sky/water/rock colours, props, three goals |
| `content/rocks/*.tres` | a rock: physics, colour, rarity, unlock stars, special (`shatter`, `float`, `sleek`) |
| `content/upgrades/*.tres` | an upgrade: costs per level and effect per level |

The resource classes are in `scripts/data/`.

**Goal kinds** (`scripts/goal_check.gd`):
- `distance`, `target`, `splash_height`, `splash_kind` (with `what`), `skips`, `fall_time`, `perfect`;
- over several throws: `streak_clean`;
- ice: `punch`, `punch_target`, `skitter`, `ice_cells`, `ice_cells_window` (with `window`);
- the quarry finale: `pallet`.

After changing goals or cliffs, check every goal can still be reached:

```powershell
godot --headless --path game --script res://tools/tune.gd
```

It prints, per cliff and Arm level, each rock's shortest and longest throw, fall time, splash type and height,
how far it slides on ice, and which powers land a cobble in the ring and at what entry angle.

## Code map

| File | What it does |
|---|---|
| `scripts/main.gd` | state machine, input, throw, impact sequence, reaction, replay, remembered rocks, cameras, career hookup |
| `scripts/career.gd` | stars, unlocks, pebbles, upgrades, visits, the safety net, records and journal |
| `scripts/goal_check.gd` | whether a throw meets a goal, and goal progress text |
| `scripts/save_game.gd` | the JSON save with temp file and backup |
| `scripts/content.gd`, `scripts/data/*.gd` | loads `content/index.tres`; the resource classes |
| `scripts/menus.gd` | map, journal, upgrades, studio, settings |
| `scripts/hud.gd` | cliff-top HUD: place, stars, goals, pebbles, toasts, the friend's bubble, Keep clip and ad offers, the camera frame, the onboarding ghost hand |
| `scripts/flick_analyzer.gd` | turns a touch stroke into power, aim, spin and clean release |
| `scripts/rock_flight.gd` | deterministic flight: drag, wind, spin curve, skips |
| `scripts/splash_classifier.gd` | names the splash |
| `scripts/throw_score.gd`, `scripts/friend.gd` | points, perfect-throw rule, the friend's lines |
| `scripts/ice_sheet.gd` | Voronoi ice, crack graph, punch-through, shards |
| `scripts/splash_fx.gd`, `shaders/splash_sheet.gdshader` | splash VFX per type |
| `scripts/water_surface.gd`, `shaders/water.gdshader` | water: waves, ripple rings, foam, golden ripple |
| `scripts/sfx.gd` | synthesised sounds, buses (echo, ambience duck), wind rush |
| `scripts/birds.gd` | gulls that lift off |
| `scripts/greybox_world.gd` | the cliff and its scenery: quarry walls, pine shores, the pallet |
| `scripts/cliffs.gd` | the sandbox test cliffs |
| `scripts/wind_model.gd`, `scripts/rock_types.gd` | seeded wind; rock stats as dictionaries (built from `content/rocks`) |
| `scripts/throw_camera.gd`, `trajectory_preview.gd` | camera + shake, dotted arcs |
| `scripts/clips.gd`, `scripts/studio.gd`, `scripts/avi_writer.gd` | saved throws; the replay studio and its controls; the MJPEG .avi writer |
| `scripts/store.gd` | Supporter pack and rewarded ads (mock backend) |
| `scripts/analytics.gd` | local play stats: sessions, retention days, funnel, exports |
| `scripts/perf_governor.gd` | Auto/High/Low graphics levels |
| `tools/bake_sfx.gd`, `tools/tune.gd` | bake the sounds; check goals are reachable |

Tuning constants sit at the top of each file. The main ones:
- `main.gd`: speeds, hit-stop, replay timing, target size.
- `career.gd`: pebble payouts, pallet weight, the safety-net count, wobble.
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

The suite has 176 checks. The tests use their own save and stats files (`user://test_save.json`, `user://test_analytics.json`), never yours.
- flight physics, skipping, flick analysis, wind;
- splash classification, score and the perfect-throw rule, friend lines;
- the ice sheet;
- content: every cliff has three known goals, regions end in finales;
- the save: round trip, corrupt-file fallback to the backup, older saves gaining new keys;
- the career: goals, streaks, ice windows, the pallet, unlocks, pebbles, upgrades, the safety net, reset;
- a full scripted game loop that throws once from every test cliff;
- clips (auto-keep, keep cap, delete), the .avi file layout, the store mock (ad cooldown, Supporter unlocks, reset keeps it), play stats (first-throw time, D1, funnel), the performance governor;
- a career run: Diving Rock's first star saved to disk, the pallet sinking, sandstone on ice, the lake shattering, every menu tab.
- in that run: the onboarding hand, the first throw saved as a clip, the studio replaying it to the same landing spot and looping, rewarded pebbles and the rare rock, low and high quality.

The exit code is non-zero on failure. (A "Parse JSON failed" line in the log comes from the corrupt-save test.)

To render one scripted throw (with its reaction and replay) to PNG frames for a visual check:

```powershell
New-Item -ItemType Directory -Force clips\frames
```

```powershell
godot --path game --script res://tests/capture.gd --write-movie "$PWD\clips\frames\f.png" --fixed-fps 30 -- the_lip basalt 0 0.6
```

Arguments after `--`:
1. A career cliff id (the file names in `content/cliffs`), a test-cliff index (0–5), or `menu:Map`, `menu:Journal`, `menu:Upgrades`, `menu:Studio` or `menu:Settings`.
2. The rock id.
3. Optional aim (-1..1).
4. Optional power (0..1).
5. Optional mode:
   - `onpallet`: on High Shelf, moves the pallet under the throw to film the finale;
   - `studio`: once the throw lands, opens it in the studio and exports a video (it prints the path; run it without `--write-movie` for a real-time export);
   - `fresh`: a brand-new save, to film the first-launch ghost hand.

Captures use their own save with some made-up progress. `clips/` is git-ignored.

## Gate checklists

**Gate 1 (core throw):**
- 5 testers, each throws 50+ times without being asked to keep going.
- Watch whether they notice the clean release and start chasing it.
- Note where the flick feels wrong (too weak, too twitchy, unwanted spin) and tune the constants.

**Gate 2 (impact):**
- A blind playtest: testers rate the impact out of 5. The target is ≥ 4/5.
- Record new clips and compare engagement with the Phase 0 clips.
- Tune how often each splash type comes up. The perfect throw should land about 1 in 20 throws.

**Gate 3 (career):**
- New players, fresh save, no help: do they finish Region 1 (sink the pallet) in 1–2 sessions?
- Do they want to carry on into Lake Country?
- Note where they get stuck, how often Kai's tip appears, and whether they buy an upgrade every 2–3 sessions.
