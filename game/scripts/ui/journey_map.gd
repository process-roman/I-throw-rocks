class_name JourneyMap
extends Control
## The road trip: where you are (Blue Hollow, with its goals), the stops still ahead, and Kai.

signal spot_chosen(id: String)
signal back

var save: JourneySave


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.05, 0.07, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var safe := UiKit.safe_top(self)

	# header: back, title, level
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 20)
	UiKit.pin(head, Vector2(0, 0), Vector2(28, safe), Vector2(0, 84))
	head.anchor_right = 1.0
	head.offset_right = -28
	add_child(head)
	var b := UiKit.icon_button("back", 84)
	b.pressed.connect(func() -> void: back.emit())
	head.add_child(b)
	var title := UiKit.label("Road Trip", 46, 900)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_level_chip())

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = safe + 108
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 28)
	pad.add_theme_constant_override("margin_bottom", 60)
	scroll.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	pad.add_child(col)

	var kai := _kai_bubble(Kai.map_line(save))
	col.add_child(kai)
	var hero := _hero_card()
	col.add_child(hero)
	var next := UiKit.label("Next on the road", 30, 900, UiKit.TEXT_DIM)
	col.add_child(next)
	var stops := VBoxContainer.new()
	stops.add_theme_constant_override("separation", 0)
	col.add_child(stops)
	for i in range(1, JourneySave.SPOTS.size()):
		stops.add_child(_stop_row(i))

	UiKit.pop_in(kai, 0.05)
	UiKit.pop_in(hero, 0.15)


func _level_chip() -> Control:
	var p := UiKit.glass(42.0, 14)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.content(p).add_child(v)
	var l := UiKit.label("Level %d" % save.level(), 24, 900, UiKit.GOLD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var bar := UiKit.bar(130.0, 10.0, UiKit.GOLD)
	bar.value = save.level_progress()
	v.add_child(bar)
	return p


func _kai_bubble(text: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var av := Kai.avatar(84.0)
	av.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(av)
	var p := UiKit.glass(26.0, 22)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	UiKit.content(p).add_child(v)
	v.add_child(UiKit.label("Kai", 24, 900, Kai.COLOR))
	var l := UiKit.label(text, 27, 700, UiKit.TEXT, false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(440, 0)
	v.add_child(l)
	return h


func _hero_card() -> Control:
	var spot: Dictionary = JourneySave.SPOTS[0]
	var p := UiKit.glass(34.0, 18)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	UiKit.content(p).add_child(v)
	# the picture, with the name over it
	var pic := UiKit.picture(load("res://assets/ui/spot_blue_hollow.png"), Vector2(0, 330), 24)
	v.add_child(pic)
	var shade := UiKit.fade(Color(0, 0, 0, 0), Color(0, 0.03, 0.05, 0.7))
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.anchor_top = 0.45
	pic.add_child(shade)
	var here := UiKit.label("YOU ARE HERE", 20, 900, UiKit.INK, false)
	var chip := PanelContainer.new()
	var sb := UiKit.pill(UiKit.TEAL)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	chip.add_theme_stylebox_override("panel", sb)
	chip.add_child(here)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.pin(chip, Vector2(0, 0), Vector2(18, 18), Vector2(0, 0))
	pic.add_child(chip)
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", -4)
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.pin(name_box, Vector2(0, 1), Vector2(22, -112), Vector2(560, 100))
	pic.add_child(name_box)
	name_box.add_child(UiKit.label(spot["name"], 52, 1000))
	name_box.add_child(UiKit.label(spot["where"], 24, 800, Color(0.85, 0.97, 0.96)))

	# goals
	var done := save.goals_done()
	var total := JourneySave.GOALS.size()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	row.add_child(UiIcon.make("goal", 34, UiKit.TEAL))
	var gl := UiKit.label("Goals  %d / %d" % [done, total], 28, 900)
	gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gl)
	var kinds := UiKit.label("%d / 5 splashes" % save.kinds.size(), 24, 800, UiKit.TEXT_DIM)
	row.add_child(kinds)
	var bar := UiKit.bar(0.0, 12.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.value = float(done) / float(total)
	v.add_child(bar)
	var list := GridContainer.new()
	list.columns = 2
	list.add_theme_constant_override("h_separation", 18)
	list.add_theme_constant_override("v_separation", 8)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(list)
	for g in JourneySave.GOALS:
		var ok := save.goals.has(g["id"])
		var gr := HBoxContainer.new()
		gr.add_theme_constant_override("separation", 8)
		gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gr.add_child(UiIcon.make("check" if ok else "goal", 24, UiKit.TEAL if ok else Color(1, 1, 1, 0.4)))
		var t := UiKit.label(g["text"], 21, 800, UiKit.TEXT if ok else UiKit.TEXT_DIM, false)
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gr.add_child(t)
		list.add_child(gr)

	var go := UiKit.button("Throw here" if save.throws == 0 else "Keep throwing", 36)
	go.custom_minimum_size = Vector2(0, 96)
	go.pressed.connect(func() -> void: spot_chosen.emit(spot["id"]))
	v.add_child(go)
	return p


## A stop still ahead: a numbered marker on the road, its name and a teaser, locked.
func _stop_row(i: int) -> Control:
	var spot: Dictionary = JourneySave.SPOTS[i]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.custom_minimum_size = Vector2(0, 128)
	var road := _Road.new()
	road.number = i + 1
	road.last = i == JourneySave.SPOTS.size() - 1
	road.custom_minimum_size = Vector2(64, 0)
	road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(road)
	var p := UiKit.glass(24.0, 18, Color(0.03, 0.08, 0.11, 0.42))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.content(p).add_child(row)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	v.add_child(UiKit.label(spot["name"], 32, 900))
	v.add_child(UiKit.label(spot["where"], 21, 800, Color(0.7, 0.92, 0.9, 0.85)))
	var t := UiKit.label(spot["teaser"], 21, 700, UiKit.TEXT_DIM, false)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(380, 0)
	v.add_child(t)
	var lock := UiIcon.make("lock", 40, Color(1, 1, 1, 0.55))
	lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(lock)
	return h


## The road between the stops: a dashed line with a numbered marker.
class _Road extends Control:
	var number := 2
	var last := false

	func _draw() -> void:
		var x := size.x * 0.5
		var y := size.y * 0.5
		var col := Color(1, 1, 1, 0.35)
		var dash := 12.0
		var yy := 0.0
		var end := y if last else size.y
		while yy < end:
			draw_line(Vector2(x, yy), Vector2(x, minf(yy + dash, end)), col, 4.0, true)
			yy += dash * 2.0
		draw_circle(Vector2(x, y), 26.0, Color(0.03, 0.1, 0.13, 0.9), true, -1.0, true)
		draw_arc(Vector2(x, y), 26.0, 0.0, TAU, 32, Color(1, 1, 1, 0.5), 3.0, true)
		var f := UiKit.font(900)
		var s := str(number)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_string(f, Vector2(x - w * 0.5, y + 9.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1, 0.8))
