class_name UiIcon
extends Control
## Small vector icons drawn in code (crisp at any size, no icon font needed):
## back, sound_on, sound_off, lock, check, star, pin, play, close, goal.

var kind := "back"
var color := Color.WHITE
var width := 0.0   # line width; 0 = from size


static func make(kind_: String, px: float = 40.0, col: Color = Color.WHITE) -> UiIcon:
	var i := UiIcon.new()
	i.kind = kind_
	i.color = col
	i.custom_minimum_size = Vector2(px, px)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


func set_kind(k: String) -> void:
	kind = k
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) * 0.5
	var w := width if width > 0.0 else maxf(2.0, s * 0.11)
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	match kind:
		"back":
			draw_polyline(PackedVector2Array([P.call(0.62, 0.2), P.call(0.32, 0.5), P.call(0.62, 0.8)]), color, w, true)
		"close":
			draw_line(P.call(0.25, 0.25), P.call(0.75, 0.75), color, w, true)
			draw_line(P.call(0.75, 0.25), P.call(0.25, 0.75), color, w, true)
		"check":
			draw_polyline(PackedVector2Array([P.call(0.2, 0.52), P.call(0.42, 0.73), P.call(0.8, 0.28)]), color, w, true)
		"play":
			draw_colored_polygon(PackedVector2Array([P.call(0.3, 0.18), P.call(0.82, 0.5), P.call(0.3, 0.82)]), color)
		"sound_on", "sound_off":
			var body := PackedVector2Array([P.call(0.12, 0.38), P.call(0.28, 0.38), P.call(0.5, 0.18),
				P.call(0.5, 0.82), P.call(0.28, 0.62), P.call(0.12, 0.62)])
			draw_colored_polygon(body, color)
			if kind == "sound_on":
				draw_arc(P.call(0.5, 0.5), s * 0.16, -0.9, 0.9, 12, color, w * 0.8, true)
				draw_arc(P.call(0.5, 0.5), s * 0.32, -0.95, 0.95, 16, color, w * 0.8, true)
			else:
				draw_line(P.call(0.62, 0.36), P.call(0.88, 0.64), color, w * 0.8, true)
				draw_line(P.call(0.88, 0.36), P.call(0.62, 0.64), color, w * 0.8, true)
		"lock":
			draw_arc(P.call(0.5, 0.42), s * 0.17, PI, TAU, 14, color, w, true)
			draw_line(P.call(0.33, 0.42), P.call(0.33, 0.5), color, w, true)
			draw_line(P.call(0.67, 0.42), P.call(0.67, 0.5), color, w, true)
			var r := Rect2(P.call(0.22, 0.48), Vector2(0.56, 0.4) * s)
			draw_style_box(UiKit.pill(color, int(s * 0.08)), r)
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI / 2.0 + i * PI / 5.0
				var rr := 0.46 if i % 2 == 0 else 0.2
				pts.append(P.call(0.5 + cos(a) * rr, 0.53 + sin(a) * rr))
			draw_colored_polygon(pts, color)
		"pin":
			draw_circle(P.call(0.5, 0.4), s * 0.26, color, true, -1.0, true)
			draw_colored_polygon(PackedVector2Array([P.call(0.29, 0.52), P.call(0.71, 0.52), P.call(0.5, 0.92)]), color)
			draw_circle(P.call(0.5, 0.4), s * 0.1, Color(0, 0, 0, 0.35), true, -1.0, true)
		"goal":
			draw_arc(P.call(0.5, 0.5), s * 0.38, 0.0, TAU, 28, color, w * 0.8, true)
			draw_arc(P.call(0.5, 0.5), s * 0.2, 0.0, TAU, 20, color, w * 0.8, true)
			draw_circle(P.call(0.5, 0.5), s * 0.06, color, true, -1.0, true)
