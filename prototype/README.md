# Phase 0 — clip-test prototype

Throwaway browser prototype for **Phase 0, step 1** of [DEV_PLAN.md](../DEV_PLAN.md): one scripted throw per cliff, faked impact, phone-camera framing, so we can record vertical clips and see whether people react to them before building the real game.

Not production code — no architecture, all in one file (`phase0/index.html`, Three.js from a CDN, sounds synthesised in Web Audio).

## Run it

```powershell
powershell -ExecutionPolicy Bypass -File prototype\serve.ps1
```

Then open http://localhost:8137/phase0/ in Chrome or Edge (needs internet for Three.js). Click once to enable sound.

## Controls

| Key | Action |
| --- | --- |
| Space | Throw |
| R | Record a clip (downloads a `.webm` with sound and the HUD) |
| 1–5 | Quarry 12 m · Lake 35 m · Winter ice 25 m · Coast 55 m · Fjords 300 m |
| V | Toggle vertical 9:16 |
| H | Hide the control panel |

**Stock sounds (step 2):** drop `.wav`/`.mp3` files into `phase0/sfx/` with the names listed in [phase0/sfx/README.md](phase0/sfx/README.md) and they replace the synthesised layers; the panel's "Sound:" line shows what loaded, and the Crown / Column / Rip / Ice buttons play an impact without throwing.

The panel can also force a splash type (Crown, Column, Rip, Kerplunk, Bellyflop), toggle the phone-camera frame, auto-replay and an auto-throw loop.

## What's in each throw

Peek over the edge → wind-up → flight with free-fall timer → slow-mo last half-second with the wind ducking out → hit-stop, screen shake, layered thunk/splash/echo → splash VFX (droplets, crown sheet, column jet, mist, ripples, foam; ice punch-through with cracks and sliding shards) → birds lift off → splash name, height count-up, friend reaction → 0.5× replay from a side angle.
