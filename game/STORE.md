# Cliff Rocks — store prep

A working draft for the App Store and Google Play listings: copy, assets, privacy answers, and the decisions
still open. Nothing here has been submitted.

## Listing copy (draft)

- **Name:** Cliff Rocks
- **Subtitle (30 chars):** Throw rocks. Watch the splash.
- **Category:** Games → Casual (secondary: Simulation)
- **Age rating:** 4+ / Everyone. No violence, no chat, no user content shared in-app.
- **Promo text:** Stand on a cliff, pick a rock, flick it off the edge. Chase the perfect splash.
- **Description:**

  > You, a cliff, a pile of rocks and a lot of water below.
  >
  > Flick to throw. Lean over the edge to look down. Every splash is physics: a heavy rock from high up
  > throws a tall column, a flat stone skips, a clean entry barely makes a ripple. Find all eight splash
  > types, sink the floating pallet in the Old Quarry, and shatter the frozen lake in Lake Country.
  >
  > - Three goals on every cliff. No timers, no fail screens.
  > - Earn pebbles, then upgrade your Arm, Grip and Eye.
  > - Replay any throw from three angles in slow motion and save the video.
  > - No forced ads. Watch one only if you want double pebbles or a rare rock.
  > - Supporter pack: no ads ever, the glowing Moonstone, dawn and rain ambiences.

- **Keywords (100 chars, App Store):** rock,throw,splash,cliff,relaxing,physics,skipping stones,lake,quarry,casual,chill

## Icon

`icon.svg` is a 1024 × 1024 full-bleed square (no transparency, no rounded corners: the stores round it).
The Godot export presets build every size from it. For the App Store's 1024 px marketing icon, export a PNG:
open `icon.svg` in any browser or editor and save at 1024 × 1024 with no alpha.

## Screenshots

Shoot portrait at the largest phone size each store asks for. Check App Store Connect's current list; at the
time of writing that is the 6.9-inch iPhone (1320 × 2868). Google Play takes 1080 × 1920 or larger.

Run the game in a window sized to the target (or on a device) and capture these six:

1. **The flick:** standing on Diving Rock, a rock in hand, the ring below (the first-launch ghost hand helps
   show the gesture).
2. **The splash:** a Column or Double Crown from the High Shelf, mid-burst.
3. **Skipping:** a sidearm river stone on Low Ledge, three skip rings on the water.
4. **The ice:** a basalt punching through at The Lookout, cracks running out.
5. **The map:** the postcard album, a few cliffs starred.
6. **The studio:** a replay from the water cam with the angle and speed controls.

For frame-exact shots, `tests/capture.gd` renders scripted throws to PNGs (see the README). Its window is
405 × 720, so for store sizes change `window/size/window_width_override` and `window_height_override` in
`project.godot` for the session, or render on a device.

## Preview video (15–30 s)

Build it from the studio's exported clips (Menu → Studio → ▶ Play → Export video). Suggested cut:

1. 0–4 s: the flick from the cliff top, real time.
2. 4–12 s: three splashes in slow-mo: Crown, Column, a Rip that barely ripples.
3. 12–18 s: skipping, then a punch through the ice.
4. 18–24 s: the frozen lake shattering (the Lake Country finale).
5. Last 2 s: the icon and the name.

App Store previews must show footage captured from the app itself. The studio's output qualifies, but
re-encode the MJPEG .avi to H.264 .mp4 at the exact preview size App Store Connect asks for.

## In-app purchase

| | |
|---|---|
| Product id | `supporter_pack` (the code's `Store.SUPPORTER`; change both together if the bundle id needs a prefix) |
| Type | Non-consumable (App Store) / one-time product (Play) |
| Price | $3.99 tier |
| Gives | no ads; the Moonstone rock; the dawn and rain ambiences |
| Restore | Settings → Supporter pack → Restore (App Store review requires a restore button) |

## Privacy

**As built now:** the game collects nothing.
- Play stats stay on the device, in `user://analytics.json`.
- The "share stats" switch is off by default, and its upload does nothing yet.
- Ads and purchases are mocks.

So today both stores' answers would be "Data not collected".

**Once real ads and purchases are in,** the answers change. What follows is the likely shape; the ad
network's own disclosure is the source of truth:
- **App Store privacy labels:**
  - The rewarded-ad SDK collects **Identifiers** (device ID), **Usage Data** (product interaction,
    advertising data) and **Diagnostics**. Mark these "used for third-party advertising".
  - Mark them "used to track you" only if personalised ads are on. Plan: keep ads non-personalised, with no
    ATT prompt.
  - Purchases: Apple handles payment. The app stores only "supporter = true".
- **Google Play Data safety:** the same categories (device or other IDs, app interactions, crash logs),
  shared with the ad network, encrypted in transit, no deletion request needed because no account exists.
- **If the stats upload is ever built:** opt-in only. Send the summary numbers with a random install id,
  never the save. Then declare "App activity → App interactions, used for analytics, not linked to you".
- Both stores need a **privacy policy URL** before review, even when nothing is collected.

## Decisions needed

- [ ] **Bundle id / package name.** Example: `com.<you>.cliffrocks`. It goes into the export presets
      (`export_presets.cfg` doesn't exist yet: create it from Project → Export).
- [ ] **Developer accounts:** Apple Developer Program ($99/yr) and Google Play Console ($25 once).
- [ ] **iOS first, or both together?** This is still open from the DEV_PLAN.
- [ ] **Ad network:** AdMob or AppLovin MAX (both have Godot plugins). Also decide personalised vs.
      non-personalised ads.
- [ ] **Billing plugins:** StoreKit 2 for iOS and Play Billing for Android, wired into `scripts/store.gd`
      behind the existing `purchased` and `reward_granted` signals.
- [ ] **Stats backend for D1/D7 and the goal funnel across players.** Options: none (local only), an
      opt-in self-hosted endpoint, or Firebase. `scripts/analytics.gd` has the event model and an empty
      `upload()`.
- [ ] **Phone video export:** a native plugin for H.264 MP4 plus the share sheet, or rely on the phone's own
      screen recorder with the studio's "Clean view". The current .avi export is desktop-only.
- [ ] **Privacy policy and support URLs:** a one-page site.
- [ ] **Soft-launch market for Gate 4,** for example one of NZ, Canada or the Nordics.
