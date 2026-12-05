extends CanvasLayer
## Cliff-top HUD: where you are, your stars and the three goals (top left); pebbles, Menu, Spit (top right);
## the hint line, splash name + score count-up, the friend's bubble, toasts for goals and unlocks,
## the free-fall timer, the replay badge, flash messages and the debug overlay.

signal spit_pressed
signal menu_pressed
signal cliff_pressed
signal next_pressed
signal offer_pressed
signal keep_pressed
signal reward_pressed

const GOLD := Color(1.0, 0.84, 0.35)
const TOAST_TIME := 2.0

var debug_label: Label
var hint_label: Label
var title_label: Label
var result_label: Label
var score_label: Label
var parts_label: Label
var flash_label: Label
var timer_label: Label
var replay_label: Label
var place_label: Label
var stars_label: RichTextLabel
var goal_labels: Array[Label] = []
var pebbles_label: Label
var gain_label: Label
var toast_label: Label
var friend_panel: PanelContainer
var friend_label: Label
var cliff_button: Button
var next_button: Button
var offer_button: Button
var keep_button: Button
var reward_button: Button
var frame: FrameOverlay
var ghost: GhostHand
var _flash_t := 0.0
var _friend_t := 0.0
var _gain_t := 0.0
var _toast_t := 0.0
var _toasts: Array[Array] = []
var _clock := 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# top left: where you are and what to do here
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.offset_left = 18.0
	info.offset_top = 14.0
	info.offset_right = 480.0
	info.add_theme_constant_override("separation", 2)
	root.add_child(info)
	place_label = _label(30, HORIZONTAL_ALIGNMENT_LEFT)
	info.add_child(place_label)
	stars_label = RichTextLabel.new()
	stars_label.bbcode_enabled = true
	stars_label.fit_content = true
	stars_label.scroll_active = false
	stars_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars_label.add_theme_font_size_override("normal_font_size", 34)
	stars_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	stars_label.add_theme_constant_override("outline_size", 8)
	info.add_child(stars_label)
	for i in 3:
		var g := _label(23, HORIZONTAL_ALIGNMENT_LEFT)
		goal_labels.append(g)
		info.add_child(g)

	# top right: pebbles and buttons
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.offset_left = -194.0
	box.offset_right = -14.0
	box.offset_top = 14.0
	box.add_theme_constant_override("separation", 8)
	root.add_child(box)
	pebbles_label = _label(30, HORIZONTAL_ALIGNMENT_RIGHT)
	box.add_child(pebbles_label)
	gain_label = _label(24, HORIZONTAL_ALIGNMENT_RIGHT)
	gain_label.add_theme_color_override("font_color", GOLD)
	box.add_child(gain_label)
	box.add_child(_button("Menu", func() -> void: menu_pressed.emit()))
	box.add_child(_button("Spit", func() -> void: spit_pressed.emit()))
	cliff_button = _button("Next cliff", func() -> void: cliff_pressed.emit())
	cliff_button.visible = false
	box.add_child(cliff_button)

	debug_label = _label(19, HORIZONTAL_ALIGNMENT_LEFT)
	debug_label.anchor_right = 0.0
	debug_label.offset_left = 18.0
	debug_label.offset_top = 210.0
	debug_label.offset_right = 520.0
	root.add_child(debug_label)

	toast_label = _label(34, HORIZONTAL_ALIGNMENT_CENTER)
	_place(toast_label, 0.19)
	root.add_child(toast_label)

	timer_label = _label(64, HORIZONTAL_ALIGNMENT_CENTER)
	_place(timer_label, 0.4)
	root.add_child(timer_label)

	title_label = _label(60, HORIZONTAL_ALIGNMENT_CENTER)
	_place(title_label, 0.31)
	root.add_child(title_label)
	result_label = _label(28, HORIZONTAL_ALIGNMENT_CENTER)
	_place(result_label, 0.37)
	root.add_child(result_label)
	score_label = _label(54, HORIZONTAL_ALIGNMENT_CENTER)
	score_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	_place(score_label, 0.45)
	root.add_child(score_label)
	parts_label = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_place(parts_label, 0.51)
	root.add_child(parts_label)

	flash_label = _label(38, HORIZONTAL_ALIGNMENT_CENTER)
	_place(flash_label, 0.62)
	root.add_child(flash_label)

	replay_label = _label(30, HORIZONTAL_ALIGNMENT_CENTER)
	replay_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	_place(replay_label, 0.26)
	root.add_child(replay_label)

	friend_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 1.0, 1.0, 0.93)
	sb.set_corner_radius_all(22)
	sb.content_margin_left = 22.0
	sb.content_margin_right = 22.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 14.0
	friend_panel.add_theme_stylebox_override("panel", sb)
	friend_panel.anchor_top = 1.0
	friend_panel.anchor_bottom = 1.0
	friend_panel.offset_left = 24.0
	friend_panel.offset_right = 560.0
	friend_panel.offset_top = -215.0
	friend_panel.offset_bottom = -215.0
	friend_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	friend_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	friend_panel.visible = false
	friend_label = Label.new()
	friend_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	friend_label.custom_minimum_size = Vector2(480.0, 0.0)
	friend_label.add_theme_font_size_override("font_size", 28)
	friend_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.12))
	friend_panel.add_child(friend_label)
	root.add_child(friend_panel)

	hint_label = _label(28, HORIZONTAL_ALIGNMENT_CENTER)
	hint_label.anchor_top = 1.0
	hint_label.anchor_bottom = 1.0
	hint_label.offset_top = -200.0
	hint_label.offset_bottom = -120.0
	root.add_child(hint_label)

	next_button = _button("Next  ▶", func() -> void: next_pressed.emit())
	_bottom(next_button, true)
	next_button.visible = false
	root.add_child(next_button)

	offer_button = _button("Show the arc", func() -> void:
		offer_button.visible = false
		offer_pressed.emit())
	offer_button.custom_minimum_size = Vector2(250.0, 62.0)
	_bottom(offer_button, false)
	offer_button.offset_top = -180.0
	offer_button.offset_bottom = -116.0
	offer_button.visible = false
	root.add_child(offer_button)

	keep_button = _button("Keep clip", func() -> void: keep_pressed.emit())
	keep_button.anchor_top = 1.0
	keep_button.anchor_bottom = 1.0
	keep_button.anchor_left = 1.0
	keep_button.anchor_right = 1.0
	keep_button.offset_left = -214.0
	keep_button.offset_right = -14.0
	keep_button.offset_top = -180.0
	keep_button.offset_bottom = -116.0
	keep_button.visible = false
	root.add_child(keep_button)

	reward_button = _button("▶ Ad: double pebbles", func() -> void:
		reward_button.visible = false
		reward_pressed.emit())
	reward_button.custom_minimum_size = Vector2(300.0, 62.0)
	_bottom(reward_button, false)
	reward_button.visible = false
	root.add_child(reward_button)

	frame = FrameOverlay.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.visible = false
	root.add_child(frame)
	root.move_child(frame, 0)

	ghost = GhostHand.new()
	ghost.set_anchors_preset(Control.PRESET_FULL_RECT)
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ghost)


func _bottom(b: Button, right: bool) -> void:
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_top = -100.0
	b.offset_bottom = -30.0
	if right:
		b.anchor_left = 1.0
		b.anchor_right = 1.0
		b.offset_left = -214.0
		b.offset_right = -14.0
	else:
		b.offset_left = 14.0
		b.offset_right = 264.0


func _place(l: Label, at: float) -> void:
	l.anchor_top = at
	l.anchor_bottom = at


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(180.0, 62.0)
	b.add_theme_font_size_override("font_size", 24)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b


func _label(size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	return l


# ---------------------------------------------------------------- where you are

static func height_text(h: float) -> String:
	return "%s m" % (str(h) if h < 10.0 else str(int(h)))


static func stars_text(stars: Array) -> String:
	var s := ""
	for on in stars:
		s += "★" if on else "☆"
	return s


func set_place(cliff_name: String, h: float) -> void:
	place_label.text = "%s · %s" % [cliff_name, height_text(h)]


## goals: [{"text", "done", "progress"}]. An empty list hides the stars and goals (test cliffs).
func set_goals(stars: Array, goals: Array) -> void:
	stars_label.text = _stars_bb(stars) if not goals.is_empty() else "Test cliff"
	for i in goal_labels.size():
		var l := goal_labels[i]
		if i >= goals.size():
			l.text = ""
			continue
		var g: Dictionary = goals[i]
		var done: bool = g["done"]
		var prog: String = g.get("progress", "")
		l.text = "%s %s%s" % ["✓" if done else "○", g["text"], ("  (%s)" % prog) if prog != "" and not done else ""]
		l.add_theme_color_override("font_color", GOLD if done else Color(0.95, 0.95, 0.95))


func set_sandbox(on: bool) -> void:
	cliff_button.visible = on


func set_pebbles(n: int, gain: int = 0) -> void:
	pebbles_label.text = "● %d" % n
	if gain > 0:
		gain_label.text = "+%d" % gain
		_gain_t = 2.5


# ---------------------------------------------------------------- the throw

func set_debug(text: String) -> void:
	debug_label.text = text


func set_debug_visible(on: bool) -> void:
	debug_label.visible = on


func set_hint(text: String) -> void:
	hint_label.text = text


func show_splash(title: String, color: Color) -> void:
	title_label.text = title
	title_label.add_theme_color_override("font_color", color)


func show_result(text: String) -> void:
	result_label.text = text


func set_score(points: int, parts: String) -> void:
	score_label.text = "+%d" % points if points > 0 else ""
	parts_label.text = parts


func clear_result() -> void:
	title_label.text = ""
	result_label.text = ""
	score_label.text = ""
	parts_label.text = ""
	friend_panel.visible = false
	replay_label.text = ""


func set_timer(text: String) -> void:
	timer_label.text = text


func set_replay(text: String) -> void:
	replay_label.text = text


func set_next_visible(on: bool) -> void:
	next_button.visible = on


## The safety net: a button offering help (the assist arc).
func offer(text: String) -> void:
	offer_button.text = text
	offer_button.visible = true


func clear_offer() -> void:
	offer_button.visible = false


func say(who: String, text: String) -> void:
	friend_label.text = "%s: %s" % [who, text]
	friend_panel.visible = true
	friend_panel.scale = Vector2(0.6, 0.6)
	friend_panel.pivot_offset = Vector2(0.0, 60.0)
	friend_panel.create_tween().tween_property(friend_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_friend_t = 3.5


func flash(text: String, color: Color = Color(1.0, 0.88, 0.4)) -> void:
	flash_label.text = text
	flash_label.add_theme_color_override("font_color", color)
	_flash_t = 1.4


## Goals, unlocks and finales queue up and show one after another.
func toast(text: String, color: Color = GOLD) -> void:
	_toasts.append([text, color])


func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 0.01)
	_clock += dt
	_flash_t = maxf(_flash_t - dt, 0.0)
	flash_label.modulate.a = clampf(_flash_t / 0.4, 0.0, 1.0)
	_gain_t = maxf(_gain_t - dt, 0.0)
	gain_label.modulate.a = clampf(_gain_t / 0.6, 0.0, 1.0)
	if _friend_t > 0.0:
		_friend_t -= dt
		if _friend_t <= 0.0:
			friend_panel.visible = false
	_toast_t -= dt
	if _toast_t <= 0.0:
		if _toasts.is_empty():
			toast_label.text = ""
		else:
			var t: Array = _toasts.pop_front()
			toast_label.text = t[0]
			toast_label.add_theme_color_override("font_color", t[1])
			toast_label.scale = Vector2(0.7, 0.7)
			toast_label.pivot_offset = Vector2(360.0, 20.0)
			toast_label.create_tween().tween_property(toast_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_toast_t = TOAST_TIME
	toast_label.modulate.a = clampf(_toast_t / 0.3, 0.0, 1.0) if not toast_label.text.is_empty() else 0.0
	replay_label.modulate.a = 0.55 + 0.45 * absf(sin(_clock * 3.0))


## Earned stars gold, the rest dim, so the count reads at a glance.
func _stars_bb(stars: Array) -> String:
	var s := ""
	for on in stars:
		s += "[color=#ffd659]★[/color]" if on else "[color=#8a8f96]★[/color]"
	return s


# ---------------------------------------------------------------- clips, offers, the camera frame, onboarding

func set_keep_visible(on: bool, kept: bool = false) -> void:
	keep_button.visible = on
	keep_button.disabled = kept
	keep_button.text = "Kept ✓" if kept else "Keep clip"


func offer_reward(text: String) -> void:
	reward_button.text = text
	reward_button.visible = true


func clear_reward() -> void:
	reward_button.visible = false


## The phone-camera look: corner brackets, and a REC dot with a running clock while recording.
func set_camera_frame(on: bool) -> void:
	frame.visible = on


func set_recording(on: bool) -> void:
	if on and not frame.recording:
		frame.rec_t = 0.0
	frame.recording = on


## The first-launch ghost hand: "tap" a point, or show the drag-down-then-flick-up throw.
func ghost_tap(at: Vector2) -> void:
	ghost.show_tap(at)


func ghost_flick() -> void:
	ghost.show_flick()


func ghost_off() -> void:
	ghost.mode = ""
	ghost.queue_redraw()


class FrameOverlay extends Control:
	var recording := false
	var rec_t := 0.0

	func _process(delta: float) -> void:
		if visible:
			rec_t += delta / maxf(Engine.time_scale, 0.01)
			queue_redraw()

	func _draw() -> void:
		var s := size
		var m := 26.0
		var l := 70.0
		var c := Color(1, 1, 1, 0.75)
		for corner in [Vector2(m, m), Vector2(s.x - m, m), Vector2(m, s.y - m), Vector2(s.x - m, s.y - m)]:
			var dx := l if corner.x < s.x * 0.5 else -l
			var dy := l if corner.y < s.y * 0.5 else -l
			draw_line(corner, corner + Vector2(dx, 0), c, 4.0)
			draw_line(corner, corner + Vector2(0, dy), c, 4.0)
		if recording:
			var font := ThemeDB.fallback_font
			if fmod(rec_t, 1.0) < 0.6:
				draw_circle(Vector2(s.x * 0.5 - 70.0, s.y - 62.0), 9.0, Color(1.0, 0.2, 0.2))
			var secs := int(rec_t)
			draw_string(font, Vector2(s.x * 0.5 - 52.0, s.y - 52.0), "REC  00:%02d" % (secs % 60), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1, 0.9))


class GhostHand extends Control:
	var mode := ""
	var at := Vector2.ZERO
	var t := 0.0

	func show_tap(p: Vector2) -> void:
		mode = "tap"
		at = p
		t = 0.0

	func show_flick() -> void:
		mode = "flick"
		t = 0.0

	func _process(delta: float) -> void:
		if mode != "":
			t += delta / maxf(Engine.time_scale, 0.01)
			queue_redraw()

	func _draw() -> void:
		if mode == "":
			return
		var p := at
		var press := false
		var trail := Vector2.ZERO
		if mode == "tap":
			var u := fmod(t, 1.4)
			press = u > 0.5 and u < 0.8
			p = at + Vector2(18.0, 30.0) * (0.0 if press else 1.0)
		else:
			# drag down slowly, then flick up fast: a 2.4 s loop
			var u := fmod(t, 2.4)
			var top := Vector2(size.x * 0.5, size.y * 0.58)
			var low := Vector2(size.x * 0.5, size.y * 0.72)
			var end := Vector2(size.x * 0.5, size.y * 0.36)
			if u < 0.3:
				p = top
			elif u < 1.2:
				p = top.lerp(low, smoothstep(0.3, 1.2, u))
				press = true
			elif u < 1.45:
				var k := (u - 1.2) / 0.25
				p = low.lerp(end, k * k)
				press = true
				trail = low
			else:
				p = end
				modulate.a = clampf(1.0 - (u - 1.45) / 0.5, 0.0, 1.0)
			if u < 1.45:
				modulate.a = 1.0
		if trail != Vector2.ZERO:
			draw_line(trail, p, Color(1, 1, 1, 0.35), 10.0)
		draw_circle(p, 34.0 if press else 40.0, Color(1, 1, 1, 0.22))
		draw_circle(p, 22.0 if press else 26.0, Color(1, 1, 1, 0.85))
		draw_arc(p, 26.0, 0.0, TAU, 32, Color(0, 0, 0, 0.5), 3.0)
