extends Camera3D
## Smoothly chases a target position and look-at point, with impact shake. Uses unscaled time, so
## slow motion doesn't make the camera lag behind.

var target_pos := Vector3.ZERO
var target_look := Vector3(0.0, 0.0, -1.0)
var stiffness := 6.0
var target_fov := 60.0
var _look := Vector3(0.0, 0.0, -1.0)
var _snapped := false
var _shake := 0.0
var _shake_t := 0.0
var shake_scale := 1.0      # 0 turns screen shake off (accessibility setting)


func _ready() -> void:
	near = 0.05
	far = 6000.0
	fov = 60.0
	make_current()


func set_target(pos: Vector3, look: Vector3, k: float = 6.0, fov_deg: float = 60.0) -> void:
	target_pos = pos
	target_look = look
	stiffness = k
	target_fov = fov_deg
	if not _snapped:
		snap()


func snap() -> void:
	_snapped = true
	global_position = target_pos
	_look = target_look
	fov = target_fov
	_aim()


## 0..1. Decays on its own.
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount * shake_scale)


func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 0.01)
	var a := 1.0 - exp(-stiffness * dt)
	global_position = global_position.lerp(target_pos, a)
	_look = _look.lerp(target_look, a)
	fov = lerpf(fov, target_fov, 1.0 - exp(-4.0 * dt))
	_aim()
	_shake_t += dt
	_shake *= exp(-dt * 4.5)
	h_offset = (sin(_shake_t * 47.0) + sin(_shake_t * 31.0 + 1.3) * 0.5) * _shake * 0.12
	v_offset = (sin(_shake_t * 53.0 + 0.7) + sin(_shake_t * 23.0) * 0.5) * _shake * 0.12


func _aim() -> void:
	var d := _look - global_position
	if d.length_squared() < 0.000001:
		return
	var up := Vector3.UP if absf(d.normalized().y) < 0.995 else Vector3(0.0, 0.0, -1.0)
	look_at(_look, up)
