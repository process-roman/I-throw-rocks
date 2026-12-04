extends CanvasLayer
## Grey-box HUD: settings buttons, hint line, throw result, flash messages and the debug overlay.

signal spit_pressed
signal assist_toggled(on: bool)
signal left_toggled(on: bool)
signal cliff_pressed
signal debug_toggled(on: bool)

var debug_label: Label
var hint_label: Label
var result_label: Label
var flash_label: Label
var cliff_button: Button
var assist_button: Button
var debug_button: Button
var _flash_t := 0.0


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
	cliff_button = _button("Cliff: 35 m", false, func(_on: bool) -> void: cliff_pressed.emit())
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

	result_label = _label(34, HORIZONTAL_ALIGNMENT_CENTER)
	result_label.anchor_top = 0.2
	result_label.anchor_bottom = 0.2
	root.add_child(result_label)

	flash_label = _label(38, HORIZONTAL_ALIGNMENT_CENTER)
	flash_label.anchor_top = 0.58
	flash_label.anchor_bottom = 0.58
	root.add_child(flash_label)

	hint_label = _label(28, HORIZONTAL_ALIGNMENT_CENTER)
	hint_label.anchor_top = 1.0
	hint_label.anchor_bottom = 1.0
	hint_label.offset_top = -200.0
	hint_label.offset_bottom = -120.0
	root.add_child(hint_label)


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


func show_result(text: String) -> void:
	result_label.text = text


func set_cliff_label(h: float) -> void:
	cliff_button.text = "Cliff: %d m" % int(h)


func flash(text: String, color: Color = Color(1.0, 0.88, 0.4)) -> void:
	flash_label.text = text
	flash_label.add_theme_color_override("font_color", color)
	_flash_t = 1.2


func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 0.01)
	_flash_t = maxf(_flash_t - dt, 0.0)
	flash_label.modulate.a = clampf(_flash_t / 0.4, 0.0, 1.0)
