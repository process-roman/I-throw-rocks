extends CanvasLayer
## The replay studio: a saved throw on a loop, from a choice of angles and speeds, with a watermark, and
## Export to a 30 fps vertical video. Export replays the clip once from the start with the controls
## hidden and grabs every rendered frame (the watermark and the optional phone frame stay in).
## On phones the AVI file isn't the end point: "Clean view" hides the controls for the phone's own screen
## recorder, and a native MP4 + share-sheet export is a TODO for the store build (see STORE.md).

const Hud := preload("res://scripts/hud.gd")

signal closed
signal angle_pressed
signal speed_changed(speed: float)
signal export_pressed

const SPEEDS: Array[float] = [0.45, 0.25, 1.0]
const SPEED_NAMES: Array[String] = ["Slow-mo", "Super slow", "Real time"]
const FPS := 30
const DIR := "user://clips"

var phone_frame := false
var capturing := false
var clip := {}
var _speed_i := 0
var _root: Control
var _controls: Control
var _title: Label
var _angle: Button
var _speed: Button
var _saved: Label
var _show_file: Button
var _frame: Hud.FrameOverlay
var _clean_catcher: Control
var _writer: AviWriter
var _path := ""
var _cap_start := 0
var _cap_written := 0
var _last_jpg := PackedByteArray()


func _ready() -> void:
	layer = 5
	visible = false
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_frame = Hud.FrameOverlay.new()
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_frame)

	_title = _label(30, HORIZONTAL_ALIGNMENT_CENTER)
	_title.offset_top = 40.0
	_root.add_child(_title)
	var mark := _label(34, HORIZONTAL_ALIGNMENT_CENTER)
	mark.text = "CLIFF ROCKS"
	mark.anchor_top = 1.0
	mark.anchor_bottom = 1.0
	mark.offset_top = -132.0
	mark.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	_root.add_child(mark)

	_controls = VBoxContainer.new()
	_controls.anchor_left = 0.0
	_controls.anchor_right = 1.0
	_controls.anchor_top = 1.0
	_controls.anchor_bottom = 1.0
	_controls.offset_left = 20.0
	_controls.offset_right = -20.0
	_controls.offset_top = -330.0
	_controls.offset_bottom = -150.0
	_controls.add_theme_constant_override("separation", 10)
	_root.add_child(_controls)
	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 10)
	_controls.add_child(row1)
	_angle = _button("Water cam", func() -> void: angle_pressed.emit())
	row1.add_child(_angle)
	_speed = _button(SPEED_NAMES[0], _next_speed)
	row1.add_child(_speed)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 10)
	_controls.add_child(row2)
	if _desktop():
		row2.add_child(_button("Export video", func() -> void: export_pressed.emit()))
	row2.add_child(_button("Clean view", _clean_view))
	row2.add_child(_button("Close", func() -> void: closed.emit()))

	_saved = _label(22, HORIZONTAL_ALIGNMENT_CENTER)
	_saved.offset_top = 92.0
	_saved.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	_root.add_child(_saved)
	_show_file = _button("Show file", _reveal)
	_show_file.anchor_left = 0.5
	_show_file.anchor_right = 0.5
	_show_file.offset_left = -110.0
	_show_file.offset_right = 110.0
	_show_file.offset_top = 150.0
	_show_file.offset_bottom = 210.0
	_show_file.visible = false
	_root.add_child(_show_file)

	# in clean view, any tap brings the controls back
	_clean_catcher = Control.new()
	_clean_catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clean_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_clean_catcher.visible = false
	_clean_catcher.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_set_controls(true))
	_root.add_child(_clean_catcher)


func open(c: Dictionary) -> void:
	clip = c
	_speed_i = 0
	_speed.text = SPEED_NAMES[0]
	_title.text = Clips.title(c)
	_saved.text = ""
	_show_file.visible = false
	_frame.visible = phone_frame
	_frame.rec_t = 0.0
	_frame.recording = true
	_set_controls(true)
	visible = true


func close() -> void:
	if capturing:
		end_capture()
	visible = false
	_frame.recording = false


func set_angle(angle_name: String) -> void:
	_angle.text = angle_name
	_frame.rec_t = 0.0


func speed() -> float:
	return SPEEDS[_speed_i]


func _next_speed() -> void:
	_speed_i = (_speed_i + 1) % SPEEDS.size()
	_speed.text = SPEED_NAMES[_speed_i]
	speed_changed.emit(SPEEDS[_speed_i])


func _clean_view() -> void:
	_set_controls(false)
	_clean_catcher.visible = true


func _set_controls(on: bool) -> void:
	_controls.visible = on
	_clean_catcher.visible = false
	if on:
		_saved.visible = true
	else:
		_saved.visible = false
		_show_file.visible = false


# ---------------------------------------------------------------- export

## Starts grabbing frames into user://clips/<clip id>.avi; the replay runs once, then end_capture().
func begin_capture(c: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_path = "%s/cliff-rocks-%s.avi" % [DIR, String(c.get("id", "clip")).replace(".", "-")]
	_writer = null
	_cap_written = 0
	_last_jpg = PackedByteArray()
	_cap_start = Time.get_ticks_msec()
	capturing = true
	_set_controls(false)
	_saved.visible = true
	_saved.text = ""
	_frame.rec_t = 0.0
	if not RenderingServer.frame_post_draw.is_connected(_grab):
		RenderingServer.frame_post_draw.connect(_grab)


## Returns the saved file's path, or "" if nothing was captured.
func end_capture() -> String:
	capturing = false
	if RenderingServer.frame_post_draw.is_connected(_grab):
		RenderingServer.frame_post_draw.disconnect(_grab)
	_set_controls(true)
	if _writer == null:
		return ""
	_writer.close()
	_writer = null
	return _path


func show_saved(path: String) -> void:
	_saved.visible = true
	_saved.text = "Saved: %s" % ProjectSettings.globalize_path(path)
	_show_file.visible = _desktop()


## Grabs the frame just drawn. The game renders at whatever rate it manages, so frames are repeated (or
## dropped) to keep the file at a steady 30 fps of real time.
func _grab() -> void:
	if not capturing:
		return
	var due := int(float(Time.get_ticks_msec() - _cap_start) / 1000.0 * FPS) + 1
	if due <= _cap_written:
		return
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	# even dimensions, and no wider than 1080: plenty for a phone feed and quick to encode
	var w := img.get_width()
	var h := img.get_height()
	if w > 1080:
		h = int(float(h) * 1080.0 / float(w))
		w = 1080
	w -= w % 2
	h -= h % 2
	if w != img.get_width() or h != img.get_height():
		img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	if _writer == null:
		_writer = AviWriter.new()
		if not _writer.open(_path, w, h, FPS):
			_writer = null
			capturing = false
			return
	_last_jpg = img.save_jpg_to_buffer(0.88)
	while _cap_written < due:
		_writer.add_frame(_last_jpg)
		_cap_written += 1


func _reveal() -> void:
	OS.shell_show_in_file_manager(ProjectSettings.globalize_path(_path))


func _desktop() -> bool:
	return OS.has_feature("pc")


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


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200.0, 70.0)
	b.add_theme_font_size_override("font_size", 25)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b
