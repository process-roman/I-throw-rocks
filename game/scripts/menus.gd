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
signal play_clip(index: int)

const GOLD := Color(1.0, 0.84, 0.35)
const DIM := Color(0.7, 0.74, 0.78)
const TABS: Array[String] = ["Map", "Journal", "Upgrades", "Studio", "Settings"]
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
var store: Store
var analytics: Analytics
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
		b.add_theme_font_size_override("font_size", 21)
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
		"Studio":
			_build_studio()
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


# ---------------------------------------------------------------- studio: saved throws

func _build_studio() -> void:
	var list: Array = career.data["clips"]
	_content.add_child(_label("Your last %d throws are saved here. Keep the good ones (up to %d), then replay them from any angle, in slow motion, and export a video." % [
		Clips.RECENT, Clips.KEPT], 21, DIM))
	if list.is_empty():
		_content.add_child(_label("Nothing yet: throw a rock!", 26))
		return
	for i in list.size():
		var c: Dictionary = list[i]
		var card := _card()
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		var top := HBoxContainer.new()
		v.add_child(top)
		var n := _label(Clips.title(c), 26)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(n)
		if c.get("kept", false):
			top.add_child(_right("Kept", 22, GOLD))
		var bits: Array[String] = ["%s ago" % _ago(float(c.get("t", 0.0)))]
		if c.get("perfect", false):
			bits.append("perfect")
		if int(c.get("skips", 0)) > 0:
			bits.append("%d skips" % int(c["skips"]))
		if float(c.get("fall", 0.0)) > 0.0:
			bits.append("%.0f m fall" % float(c["fall"]))
		v.add_child(_label("  ·  ".join(bits), 20, DIM))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var play := _button("▶ Play", func() -> void: play_clip.emit(i))
		play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(play)
		var id: String = c.get("id", "")
		if not c.get("kept", false):
			var keep := _button("Keep", func() -> void:
				if Clips.keep(career.data, id):
					career.save()
				refresh())
			keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			keep.disabled = Clips.kept_count(career.data) >= Clips.KEPT
			row.add_child(keep)
		var del := _button("Delete", func() -> void:
			Clips.remove(career.data, id)
			career.save()
			refresh())
		del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(del)
		_content.add_child(card)


func _ago(t: float) -> String:
	var d := maxf(Time.get_unix_time_from_system() - t, 0.0)
	if d < 90.0:
		return "%d s" % int(d)
	if d < 5400.0:
		return "%d min" % int(d / 60.0)
	if d < 129600.0:
		return "%d h" % int(d / 3600.0)
	return "%d days" % int(d / 86400.0)


func _card() -> PanelContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.15, 0.18, 0.21)
	sb.set_corner_radius_all(18)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		sb.set_content_margin(side, 18.0)
	card.add_theme_stylebox_override("panel", sb)
	return card


# ---------------------------------------------------------------- settings

func _build_settings() -> void:
	_section("Play")
	_toggles([["haptics", "Haptics"], ["left_handed", "Left-handed"], ["assist", "Assist arc (shows where the rock will land)"]])
	_section("Sound")
	_slider("sfx_volume", "Effects")
	_slider("ambience_volume", "Ambience")
	_ambiences()
	_section("Seeing")
	_toggles([["big_text", "Bigger text"], ["shake", "Screen shake"], ["camera_frame", "Phone-camera frame (for recording)"]])
	_quality()
	_section("Supporter pack")
	_supporter()
	_section("Play stats")
	_toggles([["share_stats", "Share anonymous play stats (off: nothing leaves this phone)"]])
	if analytics != null:
		_content.add_child(_label(analytics.summary_text(), 20, DIM))
	_section("Testing")
	_toggles([["debug", "Debug overlay"], ["sandbox", "Test cliffs (the Phase 1–2 sandbox)"]])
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
	_content.add_child(_label("Erases stars, pebbles, upgrades, the journal and records. Settings, kept clips and the Supporter pack stay.", 20, DIM))


# ---------------------------------------------------------------- settings parts

func _section(title: String) -> void:
	_content.add_child(_gap(8))
	_content.add_child(_label(title, 28, GOLD))


func _toggles(list: Array) -> void:
	for s in list:
		var key: String = s[0]
		var cb := CheckButton.new()
		cb.text = s[1]
		cb.button_pressed = bool(career.setting(key))
		cb.add_theme_font_size_override("font_size", 24)
		cb.custom_minimum_size = Vector2(0.0, 64.0)
		cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cb.focus_mode = Control.FOCUS_NONE
		cb.toggled.connect(func(on: bool) -> void:
			career.set_setting(key, on)
			setting_changed.emit(key, on))
		_content.add_child(cb)


func _slider(key: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var l := _label(text, 24)
	l.size_flags_horizontal = Control.SIZE_FILL
	l.custom_minimum_size = Vector2(170.0, 0.0)
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = float(career.setting(key))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size = Vector2(0.0, 48.0)
	sl.focus_mode = Control.FOCUS_NONE
	sl.value_changed.connect(func(x: float) -> void:
		career.data["settings"][key] = x
		setting_changed.emit(key, x))
	sl.drag_ended.connect(func(_changed: bool) -> void: career.save())
	row.add_child(sl)
	_content.add_child(row)


## Lake is free; dawn and rain come with the Supporter pack.
func _ambiences() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var owns := store != null and store.owns_supporter()
	var now: String = career.setting("ambience")
	for a in [["lake", "Lake"], ["dawn", "Dawn birds"], ["rain", "Rain"]]:
		var key: String = a[0]
		var b := _button(a[1] if owns or key == "lake" else a[1] + " ★", func() -> void:
			career.set_setting("ambience", key)
			setting_changed.emit("ambience", key)
			refresh())
		b.toggle_mode = true
		b.set_pressed_no_signal(now == key)
		b.disabled = not owns and key != "lake"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_content.add_child(row)


func _quality() -> void:
	var row := HBoxContainer.new()
	var l := _label("Graphics", 24)
	row.add_child(l)
	var ob := OptionButton.new()
	ob.add_theme_font_size_override("font_size", 24)
	ob.custom_minimum_size = Vector2(260.0, 60.0)
	ob.focus_mode = Control.FOCUS_NONE
	var modes: Array[String] = ["auto", "high", "low"]
	for m in ["Auto (keeps 60 fps)", "High", "Battery saver"]:
		ob.add_item(m)
	ob.select(maxi(modes.find(String(career.setting("quality"))), 0))
	ob.item_selected.connect(func(i: int) -> void:
		career.set_setting("quality", modes[i])
		setting_changed.emit("quality", modes[i]))
	row.add_child(ob)
	_content.add_child(row)


func _supporter() -> void:
	if store == null:
		return
	if store.owns_supporter():
		_content.add_child(_label("Thank you! No ads, the Moonstone, and the dawn and rain ambiences are yours.", 22, Color(0.75, 0.95, 0.8)))
		return
	_content.add_child(_label("No ads ever, Moonstone (a rock that glows), dawn and rain ambiences. One purchase, %s." % Store.SUPPORTER_PRICE, 21, DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var buy := _button("Get it  ·  %s" % Store.SUPPORTER_PRICE, store.buy_supporter)
	buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(buy)
	var restore := _button("Restore", func() -> void:
		store.restore()
		refresh())
	restore.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(restore)
	_content.add_child(row)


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
