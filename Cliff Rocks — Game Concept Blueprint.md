# Cliff Rocks — Game Concept Blueprint

Dec 4, 2026 · @Roman

## Pitch & pillars

Cliff Rocks (working title) is a mobile game where you flick rocks off cliffs around the world and chase the perfect splash. It is a relaxing grind: steady progress toward the highest cliff on Earth, with nothing that punishes you. It is the second side project, behind the fog-map game.

**One-liner:** Throw rocks off the world's best cliffs. Chase the perfect splash.

**Who it's for:** people who watch cliff-rock and other "satisfying" videos, casual mobile players, and chill-game players who want something to do with their hands while they unwind.

**Positioning: grinding for relaxing.** Progression gives a reason to come back. There are no timers, no energy, no lives, and no fail screens.

**Design pillars**

- **The splash is the product.** Every system either makes the impact moment better or gives a reason for one more throw.
- **Easy to throw, hard to throw perfectly.** One gesture, deep skill.
- **Calm grind.** Progress only moves forward. Nothing is ever lost on a bad throw.
- **Every throw is clip-worthy.** Replay and vertical export are built in from day one.
- **Respect the real world.** No people, boats or animals are ever targets.

**Core loop**

&#91;embedded content: core loop · 5 steps\]

The splash is the reward in every cycle; Pebbles and stars only decide where the next splash happens.

## Look & sound

The look is stylized low-poly 3D with painterly skies and splashes pushed past reality. Sound is half the game, so it gets as much budget as the art.

**Art direction**

- **References:** Alto's Adventure, A Short Hike, and Firewatch's colour palette. Simple shapes, strong silhouettes, huge views.
- **Selling the height:** tiny trees and birds below you, and on the highest cliffs, clouds *under* the ledge. The camera pulls back as cliffs get taller.
- **Exaggerated impacts:** splash columns, crown rings, spray mist, foam that lingers, and ice shards that tumble and slide.
- **Phone-camera frame:** a REC dot, timer, slight handheld sway and a focus pull on impact. It echoes the original Instagram clips and can be turned off.
- **Unlockable camera filters:** VHS camcorder, 2009 phone, black-and-white film, pixel mode, fisheye action cam. One house style, many looks.

**Sound direction**

- **Layered impact:** low *thunk* + splash body + spray tail + echo off the cliff walls. Pitch and depth scale with rock weight and fall height.
- **Silence before impact:** ambient sound ducks in the last half-second of the fall, so the hit lands in a quiet room.
- **Ice voices:** a sharp crack, the laser-like "pew" of thin ice, the deep boom of thick ice, and the long cascade of a sheet giving way.
- **The friend behind the camera:** voiced reactions graded by throw quality, from "that was weak, bro" to a screaming "OHHHH!". Extra voice packs are cosmetics.
- **Location ambience:** wind, gulls, waves, distant waterfalls. Chill mode is built on these.
- **Music:** minimal lo-fi or ambient in menus. None during the throw.

**Haptics**

A light tick on release, a heavy hit on impact scaled to rock weight, and a crackling pattern for ice. On a phone, haptics turn a nice splash into a felt one.

## The throw

One flick controls power, aim and spin. The skill ceiling comes from wind, rock weight and release timing, not from extra buttons.

**How a throw works**

1. **Pick a rock:** three rocks lie at your feet each throw. Tap one to pick it up (see Rocks).
2. **Lean and look:** drag up to lean over the edge and peek down. Vertigo camera, wind gets louder.
3. **Wind up:** touch and drag back. The arm cocks; a faint arc preview shows the first part of the flight.
4. **Throw:** swipe forward and release. Swipe speed = power, swipe direction = aim, a curved swipe = spin.
5. **Watch:** the camera follows the rock down. Tap to switch angle (follow cam, top-down, drone). Hold to slow time.

**Feel details**

- **Clean release:** letting go at peak swipe speed gives a small flash, a click, and a power bonus. It's the first skill players notice they're learning.
- **Throw styles** unlock over time: overhand (power), sidearm (skipping), underhand lob (accuracy), two-hand heave (boulders).
- **Throwing tools** come later, for specific goals only: sling → slingshot → catapult → trebuchet. Your hand stays the main way to throw.
- **Accessibility:** one-thumb play, left-handed mode, and an optional assist arc.

## The impact moment

Every throw is a 5–10 second mini-film in four beats. The game succeeds or fails on these seconds.

1. **Wind-up (about 0.5 s):** arm cocks, a short breath, slight camera push-in.
2. **Fall (1–8 s, longer on higher cliffs):** the camera rides along, wind pitch rises, the spin is visible. On high cliffs a free-fall timer counts and the last half-second slows down.
3. **Impact:** 2–3 frames of freeze (hit-stop), a beat of silence, then the layered *thunk*, screen shake and haptic hit scaled to weight, and the splash.
4. **Reaction:** the friend reacts, the echo comes back off the cliffs a second later, ripple rings spread, the score counts up with small ticks, and an auto-replay plays from the best angle.

**Juice checklist:** hit-stop, screen shake, haptics, delayed echo, ripple rings, lingering foam, birds lifting off the cliff, score count-up, and multiple slow-motion replay angles.

**Perfect throw**

- Hidden criteria: clean release + near-vertical entry + inside the target zone.
- Reward: a unique sound, a golden ripple, a special friend reaction and bonus pebbles.
- Design target: roughly 1 in 20 throws for an average player, so it always feels earned.

**Splash types to collect**

Named splashes go in a journal, like a field guide: *Rip* (almost no splash, deep bloop, like an Olympic diver), *Crown*, *Column*, *Kerplunk*, *Double Crown*, *Bellyflop*. The Rip is the hidden twist: sometimes the best throw is the one with *no* splash.

## World & progression

Progress is height. Players climb from a 5 m quarry ledge to a 1,000 m fjord wall across six regions of 4–6 cliffs each. Higher cliffs mean longer falls and bigger payoffs. Cliffs are fictional but inspired by real places, which avoids trademark issues and lets us exaggerate.

| Region | Cliff height | Water / surface | What it introduces |
| --- | --- | --- | --- |
| 1. The Old Quarry | 5–15 m | still, clear water | basics, clean release, skipping |
| 2. Lake Country | 15–40 m | lakes; winter versions with thin ice | ice, singing ice, seasons |
| 3. Mediterranean Coast | 20–60 m | sea, waves, sea caves | wave timing, tides, trick shots |
| 4. North Atlantic Isles | 60–200 m | rough sea, icebergs | strong and gusty wind |
| 5. The Frozen North | 30–100 m | thick clear ice | multi-hit ice, crack chains |
| 6. The Great Fjords | 300–1,000 m | deep fjord water | very long falls, clouds below, crosswind |

**Unlocking:** stars from goals open the next cliff; a region's finale opens the next region.

**Bonus cliffs** (off the main path): a canyon reservoir with a multi-echo, the top of a waterfall, a volcanic crater lake, and a night bay with glowing plankton.

**World map as a postcard album:** each cleared cliff becomes a postcard showing your best splash there. A full region is a full album page.

## Goals & winning a cliff

Each cliff has three star goals; each region ends with a finale. Throws are unlimited and a completed goal stays completed, so there is nothing to lose, only things to finish.

| Goal type | Example |
| --- | --- |
| Distance | Clear the reef line and reach deep water |
| Target | Land inside the floating ring or hit the buoy |
| Splash height | Throw a splash over 8 m |
| Clean entry | Get a Rip: enter with almost no splash |
| Skipping | 5 skips from the low ledge |
| Ice | Punch through inside the circle; crack the whole sheet in 3 throws |
| Sound | Hit the deepest bloop on the sound meter |
| Conditions | Hit the target in a 20 km/h crosswind |
| Trick shot | Bank off the rock outcrop into the hidden pool |
| Streak | Three clean releases in a row |
| Side bet | The friend bets you can't do something; win pebbles if you can |

**Region finales**

- Old Quarry: sink the floating pallet.
- Lake Country: shatter the whole frozen lake.
- Mediterranean Coast: thread a rock into the sea cave at low tide.
- North Atlantic Isles: hit the drifting iceberg in a gale.
- Frozen North: crack a single line across the entire ice sheet.
- Great Fjords: a Rip entry from 1,000 m. The ending.

**Keeping it relaxing:** after about 10 misses on a goal the game quietly offers the assist arc or a hint from the friend. No fail screens, no lost currency, no timers.

## Rocks, upgrades & economy

One earned currency, Pebbles, pays for upgrades. Real-money purchases are direct (no premium gem currency), which keeps the game honest and calm.

**Rocks**

| Rock | Behaviour | Best for | Unlocks |
| --- | --- | --- | --- |
| River stone | flat and light, skips well | skipping | start |
| Granite cobble | balanced all-rounder | general goals | start |
| Basalt boulder | heavy, short range, huge splash | splash height, ice | Region 1 |
| Sandstone | shatters into pieces on ice or rock | multi-target ice | Region 2 |
| Slate shard | spins and curves in the wind | curve shots | Region 3 |
| Pumice | floats and bobs (a surprise gag) | float goals | Region 3 |
| Obsidian | dense and sleek | Rip entries | Region 4 |
| Ice block | bursts into glitter on ice | ice goals, sound | Region 5 |
| Meteorite | very heavy, glows as it falls | finales | Region 6 |
| Geode | cracks open on impact, crystals scatter | rare find, cosmetic | random |

**Rock picking:** each throw, three random rocks lie at your feet. Usually ordinary, sometimes a rare one glints. It adds a tiny lottery moment to every throw, with no paid loot boxes.

**Upgrades (paid in Pebbles)**

- **Arm:** more maximum power and range.
- **Grip:** steadier aim, less wobble at full power.
- **Eye:** longer trajectory preview, clearer wind reading.
- **Footing:** step closer to the edge for steeper angles.
- **Pack:** carry favourite rocks instead of relying on the three at your feet.
- **Spit:** longer, clearer spit for reading the wind.

**Earning:** a small base amount per throw, plus bonuses for goals, perfect throws, new splash types and first clears. Upgrade costs rise gently so that every two or three sessions buy something new.

## Conditions: wind, spit, weather

Wind is the main skill variable. Weather, time of day and water state add variety without adding stress.

**Wind**

- Direction and strength vary per throw; higher cliffs add gusts and layers (calm at the top, crosswind lower down).
- Never shown as a number by default. You read it from flags, grass, clouds, spray and spit. The Eye upgrade adds a subtle readout for players who want it.

**Spit**

- A spit button: the spit arcs out and drifts with the wind, showing direction and strength. Unlimited and free.
- Gags: in a strong headwind it blows back onto the camera lens and you wipe it off with a swipe. Achievement: *Clean Lens* (never got hit).
- Alternative read: lick a finger and hold it up for a vaguer, haptic-only wind reading.
- Side game: a spit-distance contest with the friend on rest days.

**Weather & time of day**

- **Fog:** you can't see the water. Throw, then listen for the impact.
- **Rain:** rings everywhere, softer sound, moody light.
- **Storm:** big waves, lightning lights up the splash for a frame.
- **Golden hour:** rainbows in the spray.
- **Night:** moon reflection; glowing plankton on the bonus bay.

**Water states:** glassy calm (best for skipping), choppy, swell (time the throw for a wave trough), tide (low tide reveals rocks), thin ice, thick ice, slush, floating ice floes.

**Seasons:** some cliffs have summer and winter versions; the same lake freezes over. These can follow the real calendar, so December brings ice.

## More ideas to boost satisfaction

These go beyond what we'd discussed. The ones marked **MVP** are cheap and high-impact, so they belong in the first version.

**Anticipation**

- **Peek over the edge (MVP):** lean out and look down before throwing. Vertigo is free tension.
- **Free-fall readout (MVP):** "4.2 s of free fall" after each throw. Time in the air is its own brag.
- **Rock picking (MVP):** the three-rocks-at-your-feet lottery (see Rocks).

**Feedback that lingers**

- **The world remembers (MVP):** in clear water, your sunk rocks rest on the bottom; on ice, rocks stay frozen where they landed. Your history is visible.
- **Echo counting:** in canyons the echo repeats; more echoes, more bonus.
- **Ripple art:** from the top-down camera, ripples from several throws interfere into patterns. A pure chill toy.
- **Personal records board:** highest splash, longest fall, most skips, deepest bloop, most echoes.

**Visible progress**

- **Postcard album:** your best throw per cliff becomes a postcard.
- **Cairns:** each star adds a stone to a cairn on the cliff top. Fully starred cliffs have a tall cairn you can see from the map.
- **Splash journal:** a field guide of splash types with silhouettes of the ones still undiscovered.

**Surprise and delight (rare, 1–3% of throws)**

- A fish leaps at the splash; a whale surfaces far out; a rainbow appears in the spray.
- The rock lands on driftwood and floats away on it.
- A message in a bottle bobs up, unlocking a hidden cliff.
- Throw into the top of a waterfall and the rock pops out downstream.
- Secret rocks: a rubber duck, a bowling ball, a garden gnome.

**The friend as a character**

- A named friend behind the camera with running jokes, side bets and reactions that remember your history ("you missed this one 14 times last week").
- Keeps the tone funny and the game feeling social, even when playing alone.

**Social without pressure**

- **Ghost splashes:** faint outlines of friends' best splashes on the same cliff.
- **Challenge links:** send your exact throw conditions to a friend and dare them to beat it.

**Calm extras**

- **Local weather sync (optional):** your real weather becomes the weather at your home cliff.
- **Sleep timer in Chill mode:** ambient sound keeps playing after the screen dims.

## Modes & social

Career is the spine; Daily Cliff brings people back; Chill mode is the relaxing half of "grinding for relaxing."

| Mode | What it is | Why it matters | When |
| --- | --- | --- | --- |
| Career | the climb through six regions | main progression | MVP |
| Daily Cliff | same cliff, rock and wind for everyone; 3 throws; global and friends leaderboard | daily habit, fair competition | Launch |
| Chill | no goals, no score, any unlocked cliff, ambient sound | wind-down, relaxation | Launch |
| Replay studio | rewatch saved throws, pick angle, filter, slow-mo, export | content creation | MVP (basic) |
| Events | themed cliffs: Halloween pumpkin drop, New Year ice | live ops, returning players | Post-launch |

**Sharing**

- **One-tap vertical export:** auto-trimmed to the best 6–10 seconds, sound included, small watermark with the game name.
- **Daily Cliff result card:** a short text summary people can paste anywhere, Wordle-style.
- **Challenge links:** open the exact same throw conditions for a friend.

## Monetization

Free to download, with a one-time supporter purchase, cosmetic packs and optional rewarded ads. Nothing sold affects scores or leaderboards.

| Stream | What players get | Price idea (USD) | When |
| --- | --- | --- | --- |
| Supporter pack | no ads, a bonus rock, extra Chill mode ambiences | $3.99 one-time | MVP |
| Cosmetic packs | rock skins, splash colours, friend voice packs, camera filters | $0.99–$2.99 each | Launch |
| Rewarded ads | double Pebbles, an extra Daily Cliff throw, reveal a rare rock | free (ad-funded) | MVP |
| Bonus cliff packs | extra cliffs outside the main career | $1.99 each | Post-launch |
| Seasonal pass | themed cosmetics each season | $2.99–$4.99 per season | Only if daily players hold up |
| Sponsorships | a sponsored real-world location from a tourism board or outdoor brand | deal-based | Later |

**Rules:** no energy systems, no forced ads between throws, no paid power, no premium currency.

## Tech approach

A native mobile game (Unity is the safe default) that fakes water and ice with effects instead of simulating fluids. Only one object moves per throw, so physics and replays stay cheap.

| Area | Approach |
| --- | --- |
| Engine | Unity: mature mobile tooling, haptics plugins, particle systems, a big asset store. Godot is the free, lighter alternative with fewer mobile plugins. |
| Platforms | iOS and Android; iOS first is fine given the App Store experience from VINNIE. |
| Rock flight | Rigidbody with custom drag, wind force and spin-curve (Magnus effect). A fixed random seed per Daily Cliff keeps it fair. |
| Water | Shader water plane with a cheap ripple height-field, splash particle sets chosen by speed, angle and weight, foam decals. |
| Skipping | Rule-based bounce: shallow entry angle + enough speed = bounce with energy loss. |
| Ice | Pre-broken meshes, crack decals that spread along a graph, hit points per ice cell for thick ice. |
| Audio | Layered, randomised sounds driven by weight, speed and depth (FMOD or built-in audio); per-location echo delay. |
| Haptics | Core Haptics on iOS for custom patterns; Android vibration with amplitude control. |
| Replays | Record the rock's position each frame and replay it with any camera. Video export via the platform's screen recording. |
| Backend | Minimal: leaderboards and the daily seed through Game Center / Google Play Games or Firebase. |
| Art pipeline | Low-poly asset kits for terrain and props; custom work only for hero cliffs, splashes and the friend. |

**Likely outside help:** a VFX artist for splashes and ice, and a sound designer for impacts. These two make or break the feel.

## Risks & mitigations

The biggest risk is that game clips don't get the reaction real clips get. The clip test in the roadmap exists to check that before any real build.

| Risk | Severity | Mitigation |
| --- | --- | --- |
| Game clips don't spark the reaction real clips do | High | Clip test first; lean on stylized exaggeration and humour rather than realism |
| A 5-second core loop gives weak day-7 retention | High | Goals, rock picking, Daily Cliff; measure retention in a soft launch |
| Splash and ice don't feel satisfying enough | High | Build the impact moment first; budget for VFX and sound help |
| Side project stalls behind the fog-map game | Medium | Small MVP, a fixed weekly time box, ship one region at a time |
| The cliff trend fades before launch | Medium | Pitch it as a satisfying, calm game, not "the trend game" |
| Clones appear quickly if it takes off | Medium | Polish, the friend character, fast updates, community |
| Players copy it at real cliffs | Medium | Nothing living below; a light "keep the rocks in the game" loading tip |
| Low revenue at small scale | Low–Medium | Keep costs low; treat a small result as a portfolio win |
| Trademark trouble with real places or brands | Low | Fictional cliffs inspired by real ones; no logos unless sponsored |

## MVP, roadmap & validation

Validate with clips before writing game code, then ship a two-region MVP. Each phase has a gate that must pass before the next one starts.

&#91;embedded content: roadmap · 5 phases, 4 gates\]

Phase 0 is the cheapest and most important step: if game clips don't get a reaction, the plan changes before months go in. The retention numbers are common rule-of-thumb targets for casual games, not guarantees.

**In the MVP**

- Regions 1 and 2 (about 10 cliffs) with star goals and two finales
- Flick throw with clean release; wind and spit
- 6 rocks and rock picking
- Arm, Grip and Eye upgrades
- The full impact moment: hit-stop, layered sound, haptics, replay
- Peek over the edge, free-fall readout, sunk rocks that stay visible
- Basic replay studio with vertical export
- Supporter pack and rewarded ads

**Left for later**

- Regions 3 to 6 and bonus cliffs
- Daily Cliff and Chill mode (full launch)
- Throwing tools, friend voice packs, camera filters
- Ghost splashes and challenge links
- Storms, night cliffs, seasons, events and the seasonal pass

## Open questions

- [ ] Final name (working title: Cliff Rocks).
- [ ] Engine: Unity or Godot?
- [ ] iOS first, or iOS and Android together?
- [ ] Solo build, or hire a VFX artist and sound designer for the impact moment?
- [ ] How many hours a week go to this alongside the fog-map game?
- [ ] Friend character: a voiced actor, or text bubbles plus grunts?
- [ ] Cliffs: fully fictional, or real place names?
- [ ] Daily Cliff: one throw or three?
