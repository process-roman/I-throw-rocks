class_name RankCard
extends VBoxContainer
## The verdict after a throw: the splash's name, a rank stamped on it (S/A/B/C), what made it (fall,
## speed, entry), the XP it earned, a tip, and sometimes a word from Kai. Taps go through it.


static func make(info: Dictionary, rec: Dictionary, kai_line: String) -> RankCard:
	var c := RankCard.new()
	c._build(info, rec, kai_line)
	return c


func _build(info: Dictionary, rec: Dictionary, kai_line: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 12)
	var g: Dictionary = info["grade"]
	var rank: String = g["rank"]
	var col: Color = SpotRank.COLORS[rank]

	var p := UiKit.glass(30.0, 22)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.content(p).mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.content(p).add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(128, 128)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(holder)
	if rank == "S" or rank == "A":
		var ring := _Ring.new()
		ring.color = col
		UiKit.pin(ring, Vector2(0.5, 0.5), Vector2(-64, -64), Vector2(128, 128))
		holder.add_child(ring)
	var badge := UiKit.badge(rank, 128.0)
	UiKit.pin(badge, Vector2(0.5, 0.5), Vector2(-64, -64), Vector2(128, 128))
	holder.add_child(badge)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 2)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(right)
	var kind := UiKit.label(String(info["kind"]).to_upper(), 46, 1000)
	right.add_child(kind)
	var parts: Array[String] = []
	for line in g["lines"]:
		parts.append("%s %s" % [line[1], String(line[0]).to_lower()] if line[0] == "Fall" else String(line[1]))
	var stats := UiKit.label("  ·  ".join(parts), 23, 800, Color(0.85, 0.95, 0.97, 0.85), false)
	right.add_child(stats)
	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 12)
	xp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(xp_row)
	xp_row.add_child(UiKit.label("+%d XP" % int(rec.get("xp", 0)), 28, 1000, col))
	if rec.get("new_kind", false):
		xp_row.add_child(_chip("NEW SPLASH", UiKit.GOLD))
	elif rec.get("best", false):
		xp_row.add_child(_chip("NEW BEST", UiKit.TEAL))

	var tip: String = g.get("tip", "")
	if tip != "":
		var t := UiKit.label(tip, 22, 700, UiKit.TEXT_DIM, false)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)

	if kai_line != "":
		var k := HBoxContainer.new()
		k.add_theme_constant_override("separation", 12)
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(k)
		var av := Kai.avatar(60.0)
		av.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		k.add_child(av)
		var kp := UiKit.glass(22.0, 16)
		kp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.content(kp).mouse_filter = Control.MOUSE_FILTER_IGNORE
		kp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.add_child(kp)
		var kl := UiKit.label(kai_line, 24, 800, UiKit.TEXT, false)
		kl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiKit.content(kp).add_child(kl)
		UiKit.pop_in(k, 0.7)

	# in: the card drops in, then the rank is stamped on
	modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.18)
	badge.pivot_offset = Vector2(64, 64)
	badge.scale = Vector2.ONE * 2.2
	badge.modulate.a = 0.0
	tw.tween_property(badge, "scale", Vector2.ONE, 0.32).set_delay(0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(badge, "modulate:a", 1.0, 0.1).set_delay(0.22)


func _chip(text: String, col: Color) -> Control:
	var c := PanelContainer.new()
	var sb := UiKit.pill(col)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 3
	sb.content_margin_bottom = 4
	c.add_theme_stylebox_override("panel", sb)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.add_child(UiKit.label(text, 18, 1000, UiKit.INK, false))
	return c


func dismiss() -> void:
	UiKit.fade_out(self, 0.3)


## A ring that bursts out of the badge for a great throw.
class _Ring extends Control:
	var color := Color.WHITE
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		if t > 1.4:
			set_process(false)
			visible = false

	func _draw() -> void:
		var k := clampf((t - 0.4) / 0.9, 0.0, 1.0)
		if k <= 0.0:
			return
		var e := 1.0 - pow(1.0 - k, 3.0)
		var c := size * 0.5
		draw_arc(c, size.x * (0.5 + e * 0.6), 0.0, TAU, 48, Color(color, (1.0 - k) * 0.9), 6.0 * (1.0 - k) + 1.0, true)
