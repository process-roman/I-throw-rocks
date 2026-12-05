# Cliff Rocks — Development Plan

Step-by-step build plan derived from `Cliff Rocks — Game Concept Blueprint.md`.
Each phase ends with a **gate**: don't start the next phase until it passes.

Assumptions (change these if the open questions resolve differently):
- **Engine:** Godot 4 (GDScript, Mobile renderer). Decided at the start of Phase 1.
- **Platform:** iOS first, Android right after MVP.
- **Team:** solo dev on a fixed weekly time box; VFX + sound help hired for Phase 2.
- Estimates are in **focused weeks** at roughly 8–10 h/week.

---

## Phase 0 — Clip test (validate before building) · ~2 weeks

Goal: prove that *game* clips get a reaction close to *real* cliff-rock clips.

1. **Throwaway prototype scene** (a Three.js browser page in `prototype/`, no architecture): one cliff, flat water plane, one rock, scripted throw.
2. **Fake the impact** with stock/cheap assets: splash particles, hit-stop, screen shake, layered thunk + splash + echo, phone-camera frame (REC dot, sway).
3. **Record 5–8 vertical clips** (6–10 s each): different heights, a Rip, a big Crown, an ice smash, one with a "friend" reaction.
4. **Post them** (TikTok / Reels / Shorts) next to 2–3 real-clip baselines.
5. **Measure:** watch-through rate, likes/shares per view, comments like "what game is this?".

**Gate 0:** game clips reach a meaningful share of real-clip engagement and people ask about the game. If not, change the style (more exaggeration, humour) and retest before writing real code.

---

## Phase 1 — Core throw prototype · ~4 weeks

Goal: the flick feels good with grey boxes.

1. **Project setup:** Godot project in `game/`, folders `scripts/`, `scenes/`, `tests/` (`art/`, `audio/` later), `.gitignore` for Godot. Git LFS once real art/audio arrives.
2. **Input:** one-thumb flick gesture — swipe speed → power, direction → aim, curve → spin. Left-handed mode flag.
3. **Throw sequence states:** Pick rock → Lean/peek → Wind-up → Release → Flight → Impact → Reaction → Reset.
4. **Rock flight physics:** precomputed deterministic flight with custom drag, wind force, Magnus spin-curve. Seedable RNG (needed later for Daily Cliff).
5. **Clean release:** detect release near peak swipe speed → flash, click, power bonus.
6. **Cameras:** cliff-top view, peek-over-edge vertigo cam, follow cam during fall.
7. **Wind + spit:** per-throw wind (direction/strength), visual cues (flags, grass), spit projectile that drifts with wind.
8. **Assist arc** (optional toggle) and short trajectory preview.
9. **Debug overlay:** wind values, release speed, entry angle, fall time.

**Gate 1:** 5 testers each throw 50+ times unprompted; they notice and chase the clean release.

---

## Phase 2 — The impact moment (the product) · ~6 weeks

Goal: every throw is a satisfying 5–10 s mini-film. Bring in VFX + sound help here.

1. **Water:** shader water plane, ripple height-field, foam decals that linger.
2. **Splash system:** pick splash set by speed, entry angle, rock weight → *Rip, Crown, Column, Kerplunk, Double Crown, Bellyflop*. Splash classifier in code drives VFX, sound and score.
3. **Skipping:** rule-based bounce (shallow angle + speed → bounce with energy loss).
4. **Ice (thin ice for MVP):** pre-broken meshes, crack decals spreading along a graph, punch-through.
5. **Juice pass:** 2–3 frame hit-stop, screen shake + haptic scaled to weight, ambient duck in last 0.5 s, delayed cliff echo, ripple rings, birds lifting off.
6. **Audio:** layered randomised impact (thunk + body + spray tail + echo), pitch/depth by weight & height; ice crack/"pew"/boom. Godot audio buses (FMOD if they're outgrown).
7. **Haptics:** release tick, impact hit, ice crackle (Core Haptics on iOS via plugin).
8. **Reaction beat:** friend reaction (text bubble + grunt placeholder), score count-up ticks, free-fall readout ("4.2 s of free fall").
9. **Perfect throw:** clean release + near-vertical entry + target zone → golden ripple, unique sound, bonus. Tune to ~1 in 20 throws.
10. **Replay system:** record rock transform per frame; auto-replay from best angle; slow-mo.
11. **World remembers:** sunk rocks stay on the bottom / frozen in ice.

**Gate 2:** blind playtest — testers rate the impact ≥ 4/5 and new clips match or beat Phase 0 engagement.

**Status (Dec 2026):**
- All eleven items exist in grey-box form in `game/`, with synthesised sound and placeholder VFX. See `game/README.md`.
- Started before Gate 1 was run.
- Still needed:
  - the VFX + sound pass by outside help;
  - Core Haptics on iOS (the build uses Godot's basic vibration);
  - tuning splash and perfect-throw rates from real throws.

---

## Phase 3 — MVP content & progression · ~8 weeks

Goal: a complete two-region career loop.

1. **Data model:** Godot Resources for Cliffs, Rocks, Goals, Upgrades, Regions.
2. **Save system:** local JSON save (stars, pebbles, upgrades, unlocked rocks, records, splash journal). Never lose progress.
3. **Goal system:** 3 star goals per cliff — distance, target, splash height, clean entry, skipping, ice, streak. Completed goals stay completed.
4. **Rocks (6):** River stone, Granite cobble, Basalt boulder, Sandstone, + 2 more; three-rocks-at-your-feet picking with rare glint.
5. **Economy:** Pebbles per throw + goal/perfect/new-splash/first-clear bonuses. Upgrades: **Arm, Grip, Eye** with gently rising costs (new buy every 2–3 sessions).
6. **Region 1 — The Old Quarry** (5–15 m, ~5 cliffs), finale: sink the floating pallet.
7. **Region 2 — Lake Country** (15–40 m, ~5 cliffs, thin ice), finale: shatter the frozen lake.
8. **Relaxing safety net:** after ~10 misses on a goal, offer assist arc / friend hint. No fail screens.
9. **UI:** cliff-top HUD, world map as postcard album, splash journal, upgrades screen, settings (haptics, camera frame, left-handed, assist).
10. **Art pass:** low-poly kit for terrain, painterly skies, hero cliffs for finales.

**Gate 3:** a new player finishes Region 1 in 1–2 sessions without help and wants to continue.

**Status (Dec 2026):**
- Items 1–9 exist in grey-box form in `game/`. See `game/README.md`.
- Item 10 (art pass) is a light pass only: per-cliff sky, water and rock palettes; quarry walls; pine shores; snow.
- Started before Gates 0, 1 and 2 were run.
- The goals were checked against simulated throws (`game/tools/tune.gd`), not against players.
- Still needed:
  - the real art pass (low-poly kit, painterly skies, hero cliffs);
  - tuning goal values, pebble payouts and upgrade costs from Gate 3 playtests.

---

## Phase 4 — Sharing, monetization, polish · ~4 weeks

1. **Replay studio (basic):** list saved throws, choose angle, slow-mo, vertical export with watermark (platform screen recording / native plugin).
2. **Monetization:** Supporter pack ($3.99: no ads, bonus rock, extra ambiences) via StoreKit / Google Play Billing plugins; rewarded ads (double pebbles, reveal rare rock). No forced ads.
3. **Analytics:** throws/session, sessions/day, goal completion funnel, D1/D7 retention, export count.
4. **Performance:** 60 fps on a 3-year-old iPhone; particle budgets, LODs, battery check.
5. **Accessibility & settings polish,** onboarding (first throw in under 10 s, no text walls).
6. **Store prep:** icon, screenshots, preview video made from in-game clips, privacy labels.

**Status (Dec 2026):** items 1–6 exist in `game/` (see `game/README.md` and `game/STORE.md`). Started before Gates 0–3 were run.

What's built:
- **Studio:** saved clips, three angles and three speeds, a watermark, and Motion-JPEG `.avi` export on desktop.
- **Store:** the Supporter pack (no ads, the Moonstone, dawn and rain ambiences) and rewarded ads for double pebbles and a rare rock. Both run on a mock backend.
- **Play stats:** local only, with an opt-in switch that uploads nothing yet.
- **Graphics:** an Auto/High/Low governor plus a particle cap.
- **Sound:** baked sounds.
- **Settings:** volumes, bigger text, screen shake, the camera frame.
- **Onboarding:** a ghost-hand tutorial and one-time tips from Kai.
- **Store prep:** a new icon and the listing draft.

Still needed:
- real StoreKit, Play Billing and ad-network plugins;
- a stats backend, for D1/D7 across players;
- phone MP4 export with the share sheet;
- the 60 fps check on a real 3-year-old iPhone;
- store screenshots and the preview video at store sizes;
- the privacy policy and support URLs;
- the open decisions in `game/STORE.md`.

**Gate 4 (soft launch):** TestFlight + one small market. Targets (rule-of-thumb): D1 ≥ 35%, D7 ≥ 12%, clips exported by a visible share of players.

---

## Phase 5 — Launch & beyond

**Launch:** Daily Cliff (shared seed, leaderboard via Game Center/Play Games or Firebase, Wordle-style result card), Chill mode, Android build, cosmetic packs.

**Post-launch, one region at a time:** Regions 3–6, bonus cliffs, more rocks & upgrades (Footing, Pack, Spit), throwing tools, friend voice packs, camera filters, ghost splashes, challenge links, weather/seasons/night, events.

---

## Decisions needed before Phase 1

- [x] Engine: Godot 4
- [ ] iOS first, or both platforms together?
- [ ] Budget for VFX artist + sound designer in Phase 2?
- [ ] Weekly hours alongside the fog-map game?
- [ ] Friend: voice actor, or text bubbles + grunts?

## Immediate next steps (this week)

1. Record and post the Phase 0 clip set (`prototype/CLIPS.md`) next to 2–3 real cliff-rock baselines; measure.
2. Gate 1 playtest of the build in `game/` (see `game/README.md`): 5 testers, 50+ throws each.
3. Tune the flick (power range, clean-release window, spin gain) from what testers actually do.
4. Gate 2 blind playtest of the impact moment; line up the VFX artist and sound designer.
5. Gate 3 playtest of the career: new players, fresh save, no help. Do they sink the pallet in 1–2 sessions?
