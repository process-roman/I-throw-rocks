# Phase 0, step 3 — recording the clips

## Shot list

The **🎬 Record clip set** button records all eight in a row, one file per shot, with each outcome scripted so the set covers what step 3 asks for: different heights, a Rip, a big Crown, an ice smash, and friend reactions.

| # | File | Cliff | What happens | Friend |
| --- | --- | --- | --- | --- |
| 1 | `01-quarry-crown` | Old Quarry · 12 m | clean release, Crown | impressed |
| 2 | `02-quarry-bellyflop` | Old Quarry · 12 m | sloppy throw, Bellyflop | roasts you |
| 3 | `03-lake-column` | Lake Country · 35 m, golden hour | basalt boulder, tall Column | "OHHHH!" tier |
| 4 | `04-ice-smash` | Winter lake · 25 m | punch-through, cracks, sliding shards | "the ice sang" |
| 5 | `05-coast-big-crown` | Coast · 55 m | max-size Crown, PERFECT | "OHHHH!" tier |
| 6 | `06-coast-column-replay` | Coast · 55 m | big Column + 0.5× side replay | "OHHHH!" tier |
| 7 | `07-lake-kerplunk` | Lake Country · 35 m | plain Kerplunk (a "normal" throw for comparison) | lukewarm |
| 8 | `08-fjord-rip-300m` | Great Fjords · 300 m | ~9 s fall through clouds, Rip, PERFECT | "where did it go?" |

Most clips land around 9–11 s; the replay clip and the 300 m fall run longer (about 14–16 s). Trim to taste when posting.

## How to record

1. Start the server and open the page in **Chrome or Edge** (not a background tab):
   ```powershell
   powershell -ExecutionPolicy Bypass -File prototype\serve.ps1
   ```
   then go to http://localhost:8137/phase0/
2. Optional: drop real sound files into `prototype/phase0/sfx/` first (see the README there). Real impact sounds will likely matter a lot for the reaction test.
3. Click the start screen once (enables sound), then click **🎬 Record clip set (8)**.
4. Leave the tab visible and in front until the panel says "Clip set done" (about 2½ minutes). Browsers pause animation in background tabs, which would ruin the clips. The first time, the browser may ask to allow multiple downloads: allow it.
5. The files land in your Downloads folder as `cliff-rocks_01-quarry-crown.webm` and so on. Move them into `clips/` in this repo (it's git-ignored, so videos don't bloat the repository).

Tips:
- Make the browser window tall (or full-screen it with F11): the recording uses the on-screen size of the vertical frame, so a taller window gives a sharper video.
- Press **H** before recording to hide the control panel from your own view (it is never in the recording anyway).
- TikTok, Reels and Shorts accept `.webm` in some apps but not all. If an upload fails, convert to MP4 with any free converter (for example HandBrake).

## For step 4: real-clip baselines

Next to the game clips, collect 2–3 real cliff-rock clips that did well as the comparison. Save the link, views, likes, shares and comments for each, the same way you'll track the game clips.
