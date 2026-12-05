class_name SplashClassifier
extends RefCounted
## Names the splash from how the rock meets the water. The name drives the VFX, the sound, the score,
## the friend's reaction and the splash journal.
##   speed: m/s at impact. entry: degrees from vertical (0 = straight down).
##   tumble: 0 (clean release, no spin) .. 1 (wobbling). A Rip needs a steep, fast, untumbling entry.

const KINDS: Array[String] = ["Rip", "Kerplunk", "Crown", "Column", "Double Crown", "Bellyflop"]
const COLORS := {
	"Rip": Color(0.55, 0.95, 1.0), "Kerplunk": Color(0.85, 0.85, 0.85), "Crown": Color(1.0, 1.0, 1.0),
	"Column": Color(0.75, 0.9, 1.0), "Double Crown": Color(1.0, 0.85, 0.4), "Bellyflop": Color(1.0, 0.6, 0.5),
	"Punch-through": Color(0.7, 0.9, 1.0), "Ice skitter": Color(0.8, 0.95, 1.0), "Thunk": Color(1.0, 0.8, 0.55),
}
## Splash height (m) per cube root of impact energy (J).
const HEIGHT_K := {
	"Rip": 0.03, "Kerplunk": 0.22, "Crown": 0.33, "Column": 0.5, "Double Crown": 0.55, "Bellyflop": 0.15,
}
const RIP_MAX_ENTRY := 6.0
const RIP_MAX_TUMBLE := 0.12
const RIP_MIN_SPEED := 18.0
const KERPLUNK_MAX_ENERGY := 250.0
const COLUMN_MIN_ENERGY := 1500.0
const DOUBLE_MIN_ENERGY := 4000.0


## Spin and a late (slowing) release both make the rock wobble.
static func tumble_of(spin: float, release_ratio: float) -> float:
	return clampf(absf(spin) * 0.8 + maxf(0.0, 0.97 - release_ratio) * 3.0, 0.0, 1.0)


static func classify(speed: float, entry: float, rock: Dictionary, tumble: float) -> Dictionary:
	var mass: float = rock.get("mass", 1.0)
	var flat: float = rock.get("flat", 1.0)
	var energy := 0.5 * mass * speed * speed
	var kind := "Crown"
	# sleek rocks (obsidian) slip in cleanly: a Rip forgives more angle and wobble
	var sleek: bool = rock.get("special", "") == "sleek"
	var rip_entry := RIP_MAX_ENTRY * (2.0 if sleek else 1.0)
	var rip_tumble := RIP_MAX_TUMBLE * (2.0 if sleek else 1.0)
	if speed >= 8.0 and ((flat < 0.6 and entry >= 35.0 and speed >= 10.0) or entry >= 62.0):
		kind = "Bellyflop"
	elif entry <= rip_entry and tumble <= rip_tumble and speed >= RIP_MIN_SPEED:
		kind = "Rip"
	elif energy < KERPLUNK_MAX_ENERGY:
		kind = "Kerplunk"
	elif energy >= DOUBLE_MIN_ENERGY and entry <= 25.0:
		kind = "Double Crown"
	elif (mass >= 4.0 or energy >= COLUMN_MIN_ENERGY) and entry <= 30.0:
		kind = "Column"
	var height: float = pow(energy, 1.0 / 3.0) * float(HEIGHT_K[kind])
	return {"kind": kind, "energy": energy, "height": height}
