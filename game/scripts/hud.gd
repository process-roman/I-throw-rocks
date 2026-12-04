extends CanvasLayer
## Grey-box HUD: settings buttons, hint line, splash name + score count-up, the friend's bubble,
## the free-fall timer, the replay badge, flash messages and the debug overlay.

signal spit_pressed
signal assist_toggled(on: bool)
signal left_toggled(on: bool)
signal cliff_pressed
signal debug_toggled(on: bool)
signal next_pressed

var debug_label: Label
var hint_label: Label
var title_label: Label
var result_label: Label
var score_label: Label
var parts_label: Label
var flash_label: Label
var timer_label: Label
var replay_label: Label
var friend_panel: PanelContainer
var friend_label: Label
var cliff_button: Button
var assist_button: Button
var debug_button: Button
var next_button: Button
var _flash_t := 0.0
var _friend_t := 0.0
var _clock := 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.offset_left = -214.0
	box.offset_right = -14.0
	box.offset_top = 14.0
	box.add_theme_constant_override("separation", 8)
	root.add_child(box)
	box.add_child(_button("Spit", false, func(_on: bool) -> void: spit_pressed.emit()))
	assist_button = _button("Assist arc", true, func(on: bool) -> void: assist_toggled.emit(on))
	box.add_child(assist_button)
	box.add_child(_button("Left-handed", true, func(on: bool) -> void: left_toggled.emit(on)))
	cliff_button = _button("Sea cliff 35 m", false, func(_on: bool) -> void: cliff_pressed.emit())
	box.add_child(cliff_button)
	debug_button = _button("Debug", true, func(on: bool) -> void: debug_toggled.emit(on))
	debug_button.button_pressed = true
	box.add_child(debug_button)

	debug_label = _label(19, HORIZONTAL_ALIGNMENT_LEFT)
	debug_label.anchor_right = 0.0
	debug_label.offset_left = 14.0
	debug_label.offset_top = 14.0
	debug_label.offset_right = 500.0
	root.add_child(debug_label)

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
	_place(replay_label, 0.24)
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

	next_button = _button("Next  ▶", false, func(_on: bool) -> void: next_pressed.emit())
	next_button.anchor_left = 1.0
	next_button.anchor_right = 1.0
	next_button.anchor_top = 1.0
	next_button.anchor_bottom = 1.0
	next_button.offset_left = -214.0
	next_button.offset_right = -14.0
	next_button.offset_top = -100.0
	next_button.offset_bottom = -30.0
	next_button.visible = false
	root.add_child(next_button)


func _place(l: Label, at: float) -> void:
	l.anchor_top = at
	l.anchor_bottom = at


func _button(text: String, toggle: bool, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = toggle
	b.custom_minimum_size = Vector2(200.0, 62.0)
	b.add_theme_font_size_override("font_size", 24)
	b.focus_mode = Control.FOCUS_NONE
	if toggle:
		b.toggled.connect(on_press)
	else:
		b.pressed.connect(func() -> void: on_press.call(false))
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


func set_debug(text: String) -> void:
	debug_label.text = text


func set_debug_visible(on: bool) -> void:
	debug_label.visible = on
	debug_button.set_pressed_no_signal(on)


func set_assist(on: bool) -> void:
	assist_button.set_pressed_no_signal(on)


func set_hint(text: String) -> void:
	hint_label.text = text


func set_cliff_label(cliff_name: String, h: float) -> void:
	cliff_button.text = "%s %s m" % [cliff_name, str(h) if h < 10.0 else str(int(h))]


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


func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 0.01)
	_clock += dt
	_flash_t = maxf(_flash_t - dt, 0.0)
	flash_label.modulate.a = clampf(_flash_t / 0.4, 0.0, 1.0)
	if _friend_t > 0.0:
		_friend_t -= dt
		if _friend_t <= 0.0:
			friend_panel.visible = false
	replay_label.modulate.a = 0.55 + 0.45 * absf(sin(_clock * 3.0))
