class_name RockFlight
extends RefCounted
## A precomputed rock trajectory: gravity, quadratic air drag (set by terminal velocity), wind and spin curve.
## The whole path is simulated at release, which keeps previews, replays and a shared-seed Daily Cliff
## deterministic, and lets cameras know where the rock will land.

const G := 9.81
const DT := 1.0 / 120.0
const MAGNUS := 0.12

var points := PackedVector3Array()
var duration := 0.0
var impact_pos := Vector3.ZERO
var impact_vel := Vector3.ZERO
var hit_water := false


## spin: -1 (curves left) .. +1 (curves right). The flight ends at water_y or after max_time.
static func simulate(p0: Vector3, v0: Vector3, rock: Dictionary, wind: WindModel, spin: float,
		water_y: float = 0.0, max_time: float = 30.0) -> RockFlight:
	var f := RockFlight.new()
	var vt: float = rock.get("vt", 45.0)
	var k := G / (vt * vt)
	var curve: float = rock.get("curve", 0.5)
	var p := p0
	var v := v0
	var t := 0.0
	f.points.append(p)
	while t < max_time:
		var w := Vector3.ZERO
		if wind != null:
			w = wind.at(p.y, t)
		var rel := v - w
		var a := Vector3(0.0, -G, 0.0) - rel * (k * rel.length())
		var hv := Vector3(v.x, 0.0, v.z)
		var hs := hv.length()
		if hs > 0.01 and spin != 0.0:
			a += Vector3(-hv.z, 0.0, hv.x) / hs * (spin * curve * hs * MAGNUS)
		var nv := v + a * DT
		var np := p + nv * DT
		if np.y <= water_y:
			var frac := (p.y - water_y) / maxf(p.y - np.y, 0.000001)
			p = p.lerp(np, frac)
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
