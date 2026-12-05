extends CanvasLayer
## The menu over the game: the map (a postcard album of regions and cliffs), the splash journal and
## records, the upgrades shop and the settings. Built in code, rebuilt each time a tab opens.

const Hud := preload("res://scripts/hud.gd")

signal travel(cliff_id: String)
signal sandbox_pressed
signal setting_changed(key: String, value: Variant)
signal bought(upgrade_id: String)
signal reset_done
signal closed

const GOLD := Color(1.0, 0.84, 0.35)
const DIM := Color(0.7, 0.74, 0.78)
const TABS: Array[String] = ["Map", "Journal", "Upgrades", "Settings"]
const SPLASH_HOWTO := {
	"Kerplunk": "Small or slow: a light stone, a soft throw.",
	"Crown": "The everyday splash.",
	"Column": "Heavy rock, steep entry.",
	"Double Crown": "Huge energy: a boulder from very high up.",
	"Bellyflop": "A flat stone hitting at an angle.",
	"Rip": "Fast, near-vertical, no spin. Almost no splash.",
	"Punch-through": "A heavy rock through thin ice.",
	"Ice skitter": "A light stone skidding across the ice.",
}

var career: Career
var current_id := ""
var tab := "Map"
var _content: VBoxContainer
var _scroll: ScrollContainer
var _header: Label
var _tab_buttons := {}
var _reset_armed := 0.0


func _ready() -> void:
	layer = 10
	visible = false
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.09, 0.11, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	bg.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	col.add_child(bar)
	for t in TABS:
		var b := _button(t, _open_tab.bind(t))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0.0, 64.0)
		_tab_buttons[t] = b
		bar.add_child(b)
	var x := _button("✕", close)
	x.custom_minimum_size = Vector2(70.0, 64.0)
	bar.add_child(x)

	_header = _label("", 26, GOLD)
	col.add_child(_header)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 14)
	_scroll.add_child(_content)


func setup(c: Career) -> void:
	career = c


func open(which: String, cliff_id: String) -> void:
	current_id = cliff_id
	visible = true
	_open_tab(which)


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func _open_tab(t: String) -> void:
	tab = t
	for k in _tab_buttons:
		(_tab_buttons[k] as Button).set_pressed_no_signal(k == t)
	refresh()
	_scroll.scroll_vertical = 0


func refresh() -> void:
	for c in _content.get_children():
		c.queue_free()
	_header.text = "★ %d / %d      ● %d pebbles" % [career.total_stars(), career.max_stars(), career.pebbles()]
	match tab:
		"Map":
			_build_map()
		"Journal":
			_build_journal()
		"Upgrades":
			_build_upgrades()
		"Settings":
			_build_settings()


func _process(delta: float) -> void:
	_reset_armed = maxf(_reset_armed - delta, 0.0)


# ---------------------------------------------------------------- map: the postcard album

func _build_map() -> void:
	for reg in Content.data().regions:
		var open := career.region_unlocked(reg)
		var got := 0
		for c in reg.cliffs:
			got += career.star_count(c.id)
		_content.add_child(_label(reg.name, 36, Color.WHITE if open else DIM))
		_content.add_child(_label("%s · ★ %d / %d" % [reg.heights, got, reg.cliffs.size() * 3], 22, GOLD if open else DIM))
		_content.add_child(_label(reg.blurb, 22, DIM))
		if not open:
			_content.add_child(_label("Locked: needs %d ★ in all (you have %d)." % [reg.stars_to_unlock, career.total_stars()], 22, Color(1.0, 0.7, 0.5)))
		for c in reg.cliffs:
			_content.add_child(_postcard(c, open and career.cliff_unlocked(c.id)))
		_content.add_child(_gap(10))
	if career.setting("sandbox"):
		_content.add_child(_label("Test cliffs", 30))
		_content.add_child(_label("The Phase 1–2 test cliffs from a 1.5 m ledge to a 300 m fjord. No goals, no pebbles.", 21, DIM))
		_content.add_child(_button("Throw from the test cliffs  ▶", func() -> void: sandbox_pressed.emit()))


func _postcard(c: CliffDef, open: bool) -> Control:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = c.water_shallow.lerp(c.sky_top, 0.35).darkened(0.35) if open else Color(0.18, 0.2, 0.22)
	sb.set_corner_radius_all(18)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		sb.set_content_margin(side, 18.0)
	if c.id == current_id:
		sb.set_border_width_all(4)
		sb.border_color = GOLD
	card.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var n := _label(c.name, 30, Color.WHITE if open else DIM)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(n)
	var st := _label(Hud.stars_text(career.stars_of(c.id)), 30, GOLD)
	st.size_flags_horizontal = Control.SIZE_SHRINK_END
	st.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(st)
	var what := PackedStringArray([Hud.height_text(c.height)])
	if c.ice:
		what.append("thin ice")
	elif c.clear:
		what.append("clear water")
	if c.sidearm:
		what.append("low ledge")
	if c.finale:
		what.append("FINALE")
	v.add_child(_label(" · ".join(what), 20, DIM))
	if not open:
		var prev := Content.cliff(Content.previous_cliff(c.id))
		if prev != null and career.region_unlocked(Content.region_of(c.id)):
			v.add_child(_label("Get a star on %s to open this one." % prev.name, 21, Color(1.0, 0.7, 0.5)))
		return card
	v.add_child(_label(c.postcard, 21, Color(0.9, 0.93, 0.95)))
	var stars := career.stars_of(c.id)
	for i in c.goals.size():
		v.add_child(_label("%s %s" % ["✓" if stars[i] else "○", c.goals[i].text], 21, GOLD if stars[i] else Color.WHITE))
	var go := _button("You're here" if c.id == current_id else "Throw here  ▶", func() -> void: travel.emit(c.id))
	go.disabled = c.id == current_id
	v.add_child(go)
	return card


# ---------------------------------------------------------------- journal

func _build_journal() -> void:
	var journal: Dictionary = career.data["journal"]
	var seen := 0
	for k in Career.JOURNAL_KINDS:
		if journal.has(k):
			seen += 1
	_content.add_child(_label("Splashes  %d / %d" % [seen, Career.JOURNAL_KINDS.size()], 32))
	for k in Career.JOURNAL_KINDS:
		var has := journal.has(k)
		var row := HBoxContainer.new()
		var n := _label(k if has else "???", 26, SplashClassifier.COLORS.get(k, Color.WHITE) if has else DIM)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		row.add_child(_right("× %d" % int(journal[k]) if has else "not seen yet", 22, Color.WHITE if has else DIM))
		_content.add_child(row)
		_content.add_child(_label(SPLASH_HOWTO.get(k, ""), 19, DIM))

	_content.add_child(_gap(8))
	_content.add_child(_label("Records", 32))
	var r: Dictionary = career.data["records"]
	for line in [
		["Longest throw", "%.1f m" % float(r["distance"])],
		["Longest fall", "%.2f s" % float(r["fall"])],
		["Biggest splash", "%.1f m" % float(r["splash"])],
		["Most skips", "%d" % int(r["skips"])],
		["Perfect throws", "%d" % int(r["perfects"])],
		["Ice cells broken", "%d" % int(r["cells"])],
		["Rocks thrown", "%d" % int(r["throws"])],
	]:
		var row := HBoxContainer.new()
		var a := _label(line[0], 24, DIM)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(a)
		row.add_child(_right(line[1], 24))
		_content.add_child(row)

	_content.add_child(_gap(8))
	_content.add_child(_label("Rocks", 32))
	for rock in Content.data().rocks:
		var open := career.rock_unlocked(rock)
		_content.add_child(_label(("%s%s" % [rock.name, "  ✦ rare" if rock.glint else ""]) if open else "???", 26, rock.color.lightened(0.35) if open else DIM))
		_content.add_child(_label(rock.blurb if open else "Turns up once you have %d ★." % rock.unlock_stars, 20, DIM))


# ---------------------------------------------------------------- upgrades

func _build_upgrades() -> void:
	_content.add_child(_label("Pebbles come from every throw, +%d per goal, +%d for a new splash, +%d for a perfect and +%d for clearing a cliff." % [
		Career.PEBBLES_GOAL, Career.PEBBLES_NEW_SPLASH, Career.PEBBLES_PERFECT, Career.PEBBLES_FIRST_CLEAR], 21, DIM))
	for u in Content.data().upgrades:
		var lvl := career.upgrade_level(u.id)
		var card := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.15, 0.18, 0.21)
		sb.set_corner_radius_all(18)
		for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			sb.set_content_margin(side, 18.0)
		card.add_theme_stylebox_override("panel", sb)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		var top := HBoxContainer.new()
		v.add_child(top)
		var n := _label(u.name, 32)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(n)
		var pips := ""
		for i in u.max_level():
			pips += "■" if i < lvl else "□"
		top.add_child(_right(pips, 30, GOLD))
		v.add_child(_label(u.blurb, 21, DIM))
		v.add_child(_label("Now: %s" % (career.upgrade_effect(u.id, lvl) if lvl > 0 else "nothing yet"), 22))
		var cost := career.upgrade_cost(u.id)
		if cost < 0:
			v.add_child(_label("Maxed out", 24, GOLD))
		else:
			v.add_child(_label("Next: %s" % career.upgrade_effect(u.id, lvl + 1), 22, Color(0.75, 0.95, 0.8)))
			var b := _button("Buy  ·  %d ●" % cost, func() -> void:
				if career.buy(u.id):
					bought.emit(u.id)
					refresh())
			b.disabled = career.pebbles() < cost
			v.add_child(b)
		_content.add_child(card)


# ---------------------------------------------------------------- settings

func _build_settings() -> void:
	for s in [["haptics", "Haptics"], ["left_handed", "Left-handed"], ["assist", "Assist arc (shows where the rock will land)"],
			["debug", "Debug overlay"], ["sandbox", "Test cliffs (the Phase 1–2 sandbox)"]]:
		var key: String = s[0]
		var cb := CheckButton.new()
		cb.text = s[1]
		cb.button_pressed = bool(career.setting(key))
		cb.add_theme_font_size_override("font_size", 26)
		cb.custom_minimum_size = Vector2(0.0, 64.0)
		cb.focus_mode = Control.FOCUS_NONE
		cb.toggled.connect(func(on: bool) -> void:
			career.set_setting(key, on)
			setting_changed.emit(key, on))
		_content.add_child(cb)
	_content.add_child(_gap(30))
	var reset := _button("Reset progress", Callable())
	reset.pressed.connect(func() -> void:
		if _reset_armed > 0.0:
			_reset_armed = 0.0
			career.reset()
			reset_done.emit()
			refresh()
		else:
			_reset_armed = 3.0
			reset.text = "Tap again to erase all progress")
	_content.add_child(reset)
	_content.add_child(_label("Erases stars, pebbles, upgrades, the journal and records. Settings stay.", 20, DIM))


# ---------------------------------------------------------------- helpers

func _label(text: String, size: int = 24, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0.0, 64.0)
	b.add_theme_font_size_override("font_size", 24)
	b.focus_mode = Control.FOCUS_NONE
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0.0, h)
	return c


## A label that sits at the right end of a row and never wraps.
func _right(text: String, size: int = 24, color: Color = Color.WHITE) -> Label:
	var l := _label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	return l
