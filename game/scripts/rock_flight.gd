class_name RockFlight
extends RefCounted
## A precomputed rock trajectory: gravity, quadratic air drag (set by terminal velocity), wind, spin curve
## and, if allowed, skips off the water. The whole path is simulated at release, which keeps previews,
## replays and a shared-seed Daily Cliff deterministic, and lets cameras know where the rock will land.

const G := 9.81
const DT := 1.0 / 120.0
const MAGNUS := 0.12
const SKIP_MIN_SPEED := 6.0   # horizontal m/s needed to bounce
const SKIP_KEEP := 0.82       # share of horizontal speed kept per skip
const SKIP_LIFT := 0.5        # share of the vertical speed returned upward
const MAX_SKIPS := 30

var points := PackedVector3Array()   # one point every DT seconds; the last one is the impact
var duration := 0.0
var impact_pos := Vector3.ZERO
var impact_vel := Vector3.ZERO
var hit_water := false
var skips: Array[Dictionary] = []    # {"t", "pos", "vel"} for every bounce, in order


## spin: -1 (curves left) .. +1 (curves right). The flight ends when it sinks at water_y or after max_time.
static func simulate(p0: Vector3, v0: Vector3, rock: Dictionary, wind: WindModel, spin: float,
		water_y: float = 0.0, max_time: float = 30.0, allow_skips: bool = false) -> RockFlight:
	var f := RockFlight.new()
	var vt: float = rock.get("vt", 45.0)
	var k := G / (vt * vt)
	var curve: float = rock.get("curve", 0.5)
	var p := p0
	var v := v0
	var t := 0.0
	f.points.append(p)
	while t < max_time:
		var nv := v + _accel(p, v, t, k, curve, spin, wind) * DT
		var np := p + nv * DT
		if np.y <= water_y:
			var frac := (p.y - water_y) / maxf(p.y - np.y, 0.000001)
			var contact := p.lerp(np, frac)
			if allow_skips and f.skips.size() < MAX_SKIPS and can_skip(nv, rock):
				f.skips.append({"t": t + DT * frac, "pos": contact, "vel": nv})
				v = Vector3(nv.x * SKIP_KEEP, absf(nv.y) * SKIP_LIFT + 0.3, nv.z * SKIP_KEEP)
				# finish this time step after the bounce so points stay DT apart
				p = contact + v * (DT * (1.0 - frac))
				p.y = maxf(p.y, water_y + 0.001)
				t += DT
				f.points.append(p)
				continue
			p = contact
			t += DT * frac
			v = nv
			f.points.append(p)
			f.hit_water = true
			break
		p = np
		v = nv
		t += DT
		f.points.append(p)
	f.duration = t
	f.impact_pos = p
	f.impact_vel = v
	return f


static func _accel(p: Vector3, v: Vector3, t: float, k: float, curve: float, spin: float, wind: WindModel) -> Vector3:
	var w := Vector3.ZERO
	if wind != null:
		w = wind.at(p.y, t)
	var rel := v - w
	var a := Vector3(0.0, -G, 0.0) - rel * (k * rel.length())
	var hv := Vector3(v.x, 0.0, v.z)
	var hs := hv.length()
	if hs > 0.01 and spin != 0.0:
		a += Vector3(-hv.z, 0.0, hv.x) / hs * (spin * curve * hs * MAGNUS)
	return a


## A rock bounces if it can skip at all, is moving fast enough across the water, and comes in flat enough.
## Flat river stones skip at up to 25° below horizontal; a cobble needs a much flatter entry.
static func can_skip(v: Vector3, rock: Dictionary) -> bool:
	var s: float = rock.get("skip", 0.0)
	if s <= 0.0:
		return false
	var hs := Vector2(v.x, v.z).length()
	if hs < SKIP_MIN_SPEED:
		return false
	return rad_to_deg(atan2(-v.y, hs)) <= 8.0 + 17.0 * s


func sample(t: float) -> Vector3:
	if t >= duration:
		return impact_pos
	var u := clampf(t / DT, 0.0, float(points.size() - 1))
	var i := int(floor(u))
	var j := mini(i + 1, points.size() - 1)
	return points[i].lerp(points[j], u - float(i))


func velocity_at(t: float) -> Vector3:
	if t >= duration:
		return impact_vel
	var t0 := maxf(t - 0.02, 0.0)
	if t - t0 < 0.001:
		return (sample(0.02) - sample(0.0)) / 0.02
	return (sample(t) - sample(t0)) / (t - t0)


## Angle between the entry direction and straight down: 0 = vertical (best for a Rip).
func entry_angle_deg() -> float:
	var s := impact_vel.length()
	if s < 0.001:
		return 0.0
	return rad_to_deg(acos(clampf(-impact_vel.y / s, -1.0, 1.0)))
