class_name UiKit
extends RefCounted
## The look of the UI: Nunito (rounded, friendly, very readable on a phone), frosted-glass panels over the
## 3D scene, pill buttons, and small motion (pop-ins, presses). Everything is built in code from here so
## the screens stay consistent.

const FONT := "res://assets/fonts/Nunito.ttf"
const TEAL := Color("3fd8c4")
const TEAL_DARK := Color("0f7f78")
const GOLD := Color("ffcb47")
const INK := Color("0b1a22")
const TEXT := Color(1, 1, 1)
const TEXT_DIM := Color(1, 1, 1, 0.72)
const GLASS := Color(0.03, 0.08, 0.11, 0.55)

static var _fonts := {}
static var _glass_shader: Shader


## Nunito at a weight from 200 (thin) to 1000 (black).
static func font(weight: int = 700) -> FontVariation:
	if not _fonts.has(weight):
		var fv := FontVariation.new()
		fv.base_font = load(FONT)
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = fv
	return _fonts[weight]


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font(700)
	t.default_font_size = 30
	return t


static func label(text: String, size: int = 30, weight: int = 700, color: Color = TEXT, shadow: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", maxi(2, size / 16))
		l.add_theme_constant_override("shadow_outline_size", maxi(4, size / 6))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A frosted-glass panel. Put content in the returned panel's "Content" margin container.
static func glass(radius: float = 28.0, pad: int = 24, tint: Color = GLASS) -> PanelContainer:
	if _glass_shader == null:
		_glass_shader = load("res://shaders/ui_glass.gdshader")
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	pc.mouse_filter = Control.MOUSE_FILTER_PASS
	var bg := ColorRect.new()
	bg.name = "Glass"
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = _glass_shader
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("tint", tint)
	bg.material = m
	pc.add_child(bg)
	bg.resized.connect(func() -> void: m.set_shader_parameter("size", bg.size))
	var mc := MarginContainer.new()
	mc.name = "Content"
	mc.mouse_filter = Control.MOUSE_FILTER_PASS
	for side in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, pad)
	pc.add_child(mc)
	return pc


static func content(panel: PanelContainer) -> MarginContainer:
	return panel.get_node("Content")


static func pill(color: Color, radius: int = 999, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 12
	sb.anti_aliasing = true
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(bw)
	return sb


## A pill button. primary: teal with dark text; otherwise translucent white with white text.
static func button(text: String, size: int = 34, primary: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font(900 if primary else 800))
	b.add_theme_font_size_override("font_size", size)
	var base := TEAL if primary else Color(1, 1, 1, 0.16)
	var fg := INK if primary else TEXT
	b.add_theme_stylebox_override("normal", _btn_box(base))
	b.add_theme_stylebox_override("hover", _btn_box(base.lightened(0.08)))
	b.add_theme_stylebox_override("pressed", _btn_box(base.darkened(0.12)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", _btn_box(Color(1, 1, 1, 0.08)))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))
	b.focus_mode = Control.FOCUS_NONE
	_center_pivot(b)
	b.button_down.connect(func() -> void: _scale_to(b, 0.94, 0.06))
	b.button_up.connect(func() -> void: _scale_to(b, 1.0, 0.12))
	return b


static func _btn_box(c: Color) -> StyleBoxFlat:
	var sb := pill(c)
	sb.content_margin_left = 44
	sb.content_margin_right = 44
	sb.content_margin_top = 18
	sb.content_margin_bottom = 20
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	return sb


## A round icon button (back, sound...).
static func round_button(text: String, size: int = 84) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(size, size)
	b.add_theme_font_override("font", font(900))
	b.add_theme_font_size_override("font_size", int(size * 0.5))
	for k in ["normal", "hover"]:
		b.add_theme_stylebox_override(k, pill(Color(0.02, 0.07, 0.1, 0.45), 999, Color(1, 1, 1, 0.25), 2))
	b.add_theme_stylebox_override("pressed", pill(Color(0.02, 0.07, 0.1, 0.65), 999, Color(1, 1, 1, 0.4), 2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, TEXT)
	b.focus_mode = Control.FOCUS_NONE
	_center_pivot(b)
	b.button_down.connect(func() -> void: _scale_to(b, 0.9, 0.06))
	b.button_up.connect(func() -> void: _scale_to(b, 1.0, 0.12))
	return b


## A thin progress bar.
static func bar(width: float, height: float = 12.0, fill: Color = TEAL) -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(width, height)
	p.show_percentage = false
	p.min_value = 0.0
	p.max_value = 1.0
	p.step = 0.0
	p.add_theme_stylebox_override("background", pill(Color(1, 1, 1, 0.18)))
	p.add_theme_stylebox_override("fill", pill(fill))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## A vertical fade (for legibility over the 3D scene), from `top` colour to `bottom` colour.
static func fade(top: Color, bottom: Color) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, top)
	g.set_color(1, bottom)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 256
	var tr := TextureRect.new()
	tr.texture = gt
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func _scale_to(c: Control, s: float, t: float) -> void:
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE * s, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Springs a control in (scale + fade).
static func pop_in(c: Control, delay: float = 0.0) -> void:
	_center_pivot(c)
	c.scale = Vector2.ONE * 0.85
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, 0.42).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(delay)


static func fade_out(c: Control, t: float = 0.25, free_after: bool = true) -> void:
	var tw := c.create_tween()
	tw.tween_property(c, "modulate:a", 0.0, t)
	if free_after:
		tw.tween_callback(c.queue_free)


## Rounded picture (thumbnail): the texture clipped to a rounded rectangle.
static func picture(tex: Texture2D, size: Vector2, radius: int = 22) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = size
	p.add_theme_stylebox_override("panel", pill(Color.WHITE, radius))
	p.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(tr)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func _center_pivot(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	if not c.resized.is_connected(_recenter.bind(c)):
		c.resized.connect(_recenter.bind(c))


static func _recenter(c: Control) -> void:
	c.pivot_offset = c.size * 0.5


## Space to leave at the top for the status bar / notch, in UI pixels.
static func safe_top(c: Control) -> float:
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.y <= 0:
		return 36.0
	var k := c.get_viewport_rect().size.y / float(win.y)
	return maxf(36.0, float(safe.position.y) * k + 12.0)


## A rank badge: a coloured disc with the letter, like a stamp.
static func badge(rank: String, px: float = 120.0) -> Control:
	var b := _Badge.new()
	b.rank = rank
	b.custom_minimum_size = Vector2(px, px)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


class _Badge extends Control:
	var rank := "B"

	func _draw() -> void:
		var s := minf(size.x, size.y)
		var c := size * 0.5
		var col: Color = SpotRank.COLORS.get(rank, Color.WHITE)
		draw_circle(c + Vector2(0, s * 0.03), s * 0.5, Color(0, 0, 0, 0.25), true, -1.0, true)
		draw_circle(c, s * 0.5, col.darkened(0.25), true, -1.0, true)
		draw_circle(c, s * 0.44, col, true, -1.0, true)
		draw_arc(c, s * 0.38, PI * 1.1, PI * 1.6, 12, Color(1, 1, 1, 0.45), s * 0.04, true)
		var f := UiKit.font(1000)
		var fs := int(s * 0.62)
		var w := f.get_string_size(rank, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var asc := f.get_ascent(fs)
		var desc := f.get_descent(fs)
		var base := Vector2(c.x - w * 0.5, c.y + (asc - desc) * 0.5 - s * 0.02)
		draw_string(f, base, rank, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.INK)


## Pins a control to a corner/edge of its parent: anchor (0..1, 0..1), offset of its top-left from that
## anchor point, and its size.
static func pin(c: Control, anchor: Vector2, at: Vector2, sz: Vector2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = at.x
	c.offset_top = at.y
	c.offset_right = at.x + sz.x
	c.offset_bottom = at.y + sz.y


## A round button with a drawn icon in the middle.
static func icon_button(kind: String, px: float = 84.0) -> Button:
	var b := round_button("", int(px))
	var i := UiIcon.make(kind, px * 0.46)
	i.name = "Icon"
	pin(i, Vector2(0.5, 0.5), Vector2(-px * 0.23, -px * 0.23), Vector2(px * 0.46, px * 0.46))
	b.add_child(i)
	return b
