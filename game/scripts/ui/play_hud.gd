class_name PlayHud
extends Control
## The HUD while you play a spot: back, where you are and your level, the goals; the rocks you can pick
## at the bottom; the hint (and a swipe demo for the first throws); after each throw the rank card and
## toasts for what you earned. Everything that isn't a button lets touches through to the throw.

signal back
signal to_map

var play: SpotPlay
var save: JourneySave

var _level: Label
var _xp: ProgressBar
var _goals_btn: Button
var _goals_label: Label
var _goals_panel: Control
var _picker: HBoxContainer
var _picker_box: Control
var _chips := {}
var _hint: Label
var _coach: Control
var _feed: VBoxContainer
var _card: RankCard
var _card_ticket := 0
var _bottom_k := 1.0
var _modal: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var safe := UiKit.safe_top(self)
	var top := UiKit.fade(Color(0.0, 0.03, 0.05, 0.5), Color(0.0, 0.03, 0.05, 0.0))
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = safe + 190
	add_child(top)
	var bottom := UiKit.fade(Color(0.0, 0.03, 0.05, 0.0), Color(0.0, 0.03, 0.05, 0.55))
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -380
	add_child(bottom)

	# top bar
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 18)
	UiKit.pin(bar, Vector2(0, 0), Vector2(24, safe), Vector2(0, 84))
	bar.anchor_right = 1.0
	bar.offset_right = -24
	add_child(bar)
	var b := UiKit.icon_button("back", 84)
	b.pressed.connect(func() -> void: back.emit())
	bar.add_child(b)
	var mid := VBoxContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 4)
	bar.add_child(mid)
	mid.add_child(UiKit.label(JourneySave.SPOTS[0]["name"], 32, 1000))
	var lv := HBoxContainer.new()
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_theme_constant_override("separation", 10)
	mid.add_child(lv)
	_level = UiKit.label("", 20, 900, UiKit.GOLD)
	lv.add_child(_level)
	_xp = UiKit.bar(150.0, 10.0, UiKit.GOLD)
	_xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lv.add_child(_xp)
	_goals_btn = UiKit.round_button("", 84)
	_goals_btn.custom_minimum_size = Vector2(150, 84)
	var gb := HBoxContainer.new()
	gb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gb.alignment = BoxContainer.ALIGNMENT_CENTER
	gb.add_theme_constant_override("separation", 8)
	gb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_goals_btn.add_child(gb)
	gb.add_child(UiIcon.make("goal", 30, UiKit.TEAL))
	_goals_label = UiKit.label("", 28, 900)
	gb.add_child(_goals_label)
	_goals_btn.pressed.connect(_toggle_goals)
	bar.add_child(_goals_btn)

	# the feed: rank card, then toasts
	_feed = VBoxContainer.new()
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feed.add_theme_constant_override("separation", 12)
	UiKit.pin(_feed, Vector2(0, 0), Vector2(24, safe + 104), Vector2(0, 0))
	_feed.anchor_right = 1.0
	_feed.offset_right = -24
	add_child(_feed)

	# bottom: hint, then the rocks
	_picker_box = VBoxContainer.new()
	_picker_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_picker_box as VBoxContainer).add_theme_constant_override("separation", 18)
	(_picker_box as VBoxContainer).alignment = BoxContainer.ALIGNMENT_END
	_picker_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_picker_box.offset_top = -330
	_picker_box.offset_bottom = -36
	add_child(_picker_box)
	_hint = UiKit.label("", 27, 800)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_picker_box.add_child(_hint)
	_picker = HBoxContainer.new()
	_picker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picker.alignment = BoxContainer.ALIGNMENT_CENTER
	_picker.add_theme_constant_override("separation", 14)
	_picker_box.add_child(_picker)
	for r in SpotRocks.LIST:
		var c := _chip(r)
		_chips[r["id"]] = c
		_picker.add_child(c)

	_coach = _Swipe.new()
	_coach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.pin(_coach, Vector2(0.5, 1.0), Vector2(-60, -600), Vector2(120, 260))
	add_child(_coach)
	refresh()


func refresh() -> void:
	_level.text = "Level %d" % save.level()
	_xp.value = save.level_progress()
	_goals_label.text = "%d/%d" % [save.goals_done(), JourneySave.GOALS.size()]
	for id in _chips:
		_style_chip(_chips[id], id)


func _process(delta: float) -> void:
	if play == null:
		return
	var aiming := play.state == SpotPlay.State.AIM or play.state == SpotPlay.State.HOLD
	_bottom_k = move_toward(_bottom_k, 1.0 if aiming else 0.0, delta * 4.0)
	var e := _bottom_k * _bottom_k * (3.0 - 2.0 * _bottom_k)
	_picker_box.modulate.a = e * (0.45 if play.state == SpotPlay.State.HOLD else 1.0)
	_picker_box.offset_top = -330 + (1.0 - e) * 260.0
	_picker_box.offset_bottom = -36 + (1.0 - e) * 260.0
	_hint.text = play.hint()
	_coach.visible = aiming and save.throws < 2 and _modal == null


# ---------------------------------------------------------------- rocks

func _chip(r: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(136, 150)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := VBoxContainer.new()
	v.name = "V"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(v)
	var img := TextureRect.new()
	img.name = "Img"
	img.texture = load("res://assets/ui/rock_%s.png" % r["id"])
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.custom_minimum_size = Vector2(0, 92)
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(img)
	var l := UiKit.label(r["name"], 22, 900)
	l.name = "Name"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var lock := UiIcon.make("lock", 46, Color(1, 1, 1, 0.9))
	lock.name = "Lock"
	UiKit.pin(lock, Vector2(0.5, 0.0), Vector2(-21, 28), Vector2(42, 42))
	b.add_child(lock)
	UiKit._center_pivot(b)
	b.pressed.connect(_pick.bind(r["id"]))
	return b


func _style_chip(b: Button, id: String) -> void:
	var open := save.is_unlocked(id)
	var sel: bool = open and play != null and play.rock.get("id", "") == id
	var bg := Color(0.02, 0.07, 0.1, 0.62 if sel else 0.42)
	var box := UiKit.pill(bg, 30, UiKit.TEAL if sel else Color(1, 1, 1, 0.16), 4 if sel else 2)
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, box)
	var img: TextureRect = b.get_node("V/Img")
	img.modulate = Color(1, 1, 1) if open else Color(0.3, 0.33, 0.36, 0.75)
	var l: Label = b.get_node("V/Name")
	var r := SpotRocks.get_rock(id)
	l.text = r["name"] if open else save.unlock_hint(id)
	l.add_theme_font_size_override("font_size", 22 if open else 18)
	l.add_theme_color_override("font_color", UiKit.TEAL if sel else (UiKit.TEXT if open else UiKit.TEXT_DIM))
	b.get_node("Lock").visible = not open


func _pick(id: String) -> void:
	if not save.is_unlocked(id):
		var b: Button = _chips[id]
		var tw := b.create_tween()
		for x in [10.0, -8.0, 5.0, 0.0]:
			tw.tween_property(b, "rotation", deg_to_rad(x * 0.4), 0.05)
		toast("lock", "%s: %s" % [SpotRocks.get_rock(id)["name"], save.unlock_hint(id)], UiKit.TEXT_DIM)
		return
	if play.busy():
		return
	play.set_rock(id)
	save.rock = id
	save.save()
	refresh()


# ---------------------------------------------------------------- goals

func _toggle_goals() -> void:
	if _goals_panel != null:
		UiKit.fade_out(_goals_panel, 0.15)
		_goals_panel = null
		return
	var p := UiKit.glass(28.0, 26)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var safe := UiKit.safe_top(self)
	UiKit.pin(p, Vector2(1, 0), Vector2(-24 - 520, safe + 100), Vector2(520, 0))
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	UiKit.content(p).add_child(v)
	v.add_child(UiKit.label("Blue Hollow goals", 30, 1000))
	for g in JourneySave.GOALS:
		var ok := save.goals.has(g["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(UiIcon.make("check" if ok else "goal", 30, UiKit.TEAL if ok else Color(1, 1, 1, 0.45)))
		var l := UiKit.label(g["text"], 24, 800, UiKit.TEXT if ok else UiKit.TEXT_DIM, false)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		v.add_child(row)
	var unl := UiKit.label("Finish them all to open the road to Old Bridge.", 21, 700, Kai.COLOR, false)
	unl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(unl)
	UiKit.pop_in(p)
	_goals_panel = p


# ---------------------------------------------------------------- after a throw

## The rank card and the toasts. rec: what JourneySave.record() returned.
func show_result(info: Dictionary, rec: Dictionary) -> void:
	_clear_card()
	if _goals_panel != null:
		_toggle_goals()
	_card_ticket += 1
	var ticket := _card_ticket
	var kai := Kai.throw_line(info, rec, save)
	await get_tree().create_timer(0.45).timeout
	if ticket != _card_ticket:
		return
	_card = RankCard.make(info, rec, kai)
	_feed.add_child(_card)
	_feed.move_child(_card, 0)
	refresh()
	var d := 0.9
	if rec.get("new_kind", false):
		_later(d, "star", "New splash: %s" % info["kind"], UiKit.GOLD)
		d += 0.4
	for g in rec["goals"]:
		_later(d, "check", "Goal done: %s   +40 XP" % g, UiKit.TEAL)
		d += 0.4
	for id in rec["unlocked"]:
		_later(d, "star", "New rock: %s" % SpotRocks.get_rock(id)["name"], UiKit.GOLD)
		d += 0.4
	if rec.get("level_up", false):
		_later(d, "star", "Level %d!" % save.level(), UiKit.GOLD)
		d += 0.4
	if rec.get("spot_done", false):
		await get_tree().create_timer(d + 1.2).timeout
		if ticket == _card_ticket:
			_spot_complete()
	await get_tree().create_timer(7.0).timeout
	if ticket == _card_ticket:
		_clear_card()


func _later(delay: float, icon: String, text: String, col: Color) -> void:
	var ticket := _card_ticket
	await get_tree().create_timer(delay).timeout
	if ticket == _card_ticket:
		toast(icon, text, col)


## The next throw is on its way: clear the last verdict.
func on_thrown() -> void:
	_card_ticket += 1
	_clear_card()


func _clear_card() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_card = null
	for c in _feed.get_children():
		if c is RankCard:
			continue
		UiKit.fade_out(c, 0.2)


## A small glass pill under the rank card, for a few seconds.
func toast(icon: String, text: String, col: Color) -> void:
	var p := UiKit.glass(999.0, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.content(p).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := UiKit.content(p)
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_right", 26)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)
	var ic := UiIcon.make(icon, 30, col)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	h.add_child(UiKit.label(text, 25, 900, UiKit.TEXT, false))
	_feed.add_child(p)
	UiKit.pop_in(p)
	var tw := p.create_tween()
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(p.queue_free)


func _spot_complete() -> void:
	if _modal != null:
		return
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.03, 0.05, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	_modal = shade
	var p := UiKit.glass(36.0, 34)
	UiKit.pin(p, Vector2(0.5, 0.5), Vector2(-310, -300), Vector2(620, 0))
	shade.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	UiKit.content(p).add_child(v)
	var star := UiIcon.make("star", 120.0, UiKit.GOLD)
	star.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(star)
	var t := UiKit.label("Blue Hollow done!", 48, 1000)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := UiKit.label("All %d goals. Next stop on the road: Old Bridge." % JourneySave.GOALS.size(), 26, 800, UiKit.TEXT_DIM, false)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var keep := UiKit.button("Keep throwing", 28, false)
	keep.pressed.connect(func() -> void:
		UiKit.fade_out(shade, 0.2)
		_modal = null)
	row.add_child(keep)
	var go := UiKit.button("Road trip", 28)
	go.pressed.connect(func() -> void: to_map.emit())
	row.add_child(go)
	UiKit.pop_in(p)


## A finger swiping up, for the first throws.
class _Swipe extends Control:
	var t := 0.0

	func _process(delta: float) -> void:
		if visible:
			t += delta
			queue_redraw()

	func _draw() -> void:
		var k := fmod(t, 1.8) / 1.8
		var up := smoothstep(0.15, 0.6, k)
		var a := smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.65, 0.85, k))
		var x := size.x * 0.5
		var y0 := size.y - 40.0
		var y := lerpf(y0, 40.0, up)
		# trail
		for i in 10:
			var f := float(i) / 10.0
			var yy := lerpf(y, y0, f * up)
			draw_circle(Vector2(x, yy), 18.0 * (1.0 - f * 0.7), Color(1, 1, 1, a * 0.12 * (1.0 - f)), true, -1.0, true)
		draw_circle(Vector2(x, y), 30.0, Color(1, 1, 1, a * 0.25), true, -1.0, true)
		draw_circle(Vector2(x, y), 20.0, Color(1, 1, 1, a * 0.9), true, -1.0, true)
