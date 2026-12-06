class_name App
extends Node
## The game: the spot is always live in the background (SpotPlay); on top of it the title, the road-trip
## map, or the play HUD. Your journey (JourneySave) is booked after every throw.

var save: JourneySave
var play: SpotPlay
var ui: Control
var screen: Control
var hud: PlayHud


func _ready() -> void:
	save = JourneySave.load_or_new()
	AudioServer.set_bus_mute(0, not save.sound)
	play = SpotPlay.new()
	play.attract = true
	add_child(play)
	if save.is_unlocked(save.rock):
		play.set_rock(save.rock)
	play.landed.connect(_on_landed)
	play.thrown.connect(func(_r: Dictionary) -> void:
		if hud != null:
			hud.on_thrown())
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.theme = UiKit.theme()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	show_title()


func _swap(next: Control) -> void:
	if screen != null:
		var old := screen
		old.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for c in old.get_children():
			if c is Control:
				(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.fade_out(old, 0.25)
	hud = null
	screen = next
	ui.add_child(next)
	next.modulate.a = 0.0
	next.create_tween().tween_property(next, "modulate:a", 1.0, 0.3)


func show_title() -> void:
	play.attract = true
	var t := TitleScreen.new()
	t.save = save
	t.play_pressed.connect(show_map)
	t.sound_toggled.connect(func(on: bool) -> void: AudioServer.set_bus_mute(0, not on))
	_swap(t)


func show_map() -> void:
	play.attract = true
	var m := JourneyMap.new()
	m.save = save
	m.back.connect(show_title)
	m.spot_chosen.connect(func(_id: String) -> void: show_play())
	_swap(m)


func show_play() -> void:
	if not save.seen_intro:
		save.seen_intro = true
		save.save()
	play.attract = false
	var h := PlayHud.new()
	h.play = play
	h.save = save
	h.back.connect(show_map)
	h.to_map.connect(show_map)
	_swap(h)
	hud = h


func _on_landed(info: Dictionary) -> void:
	if play.attract:
		return
	var rec := save.record(info)
	if hud != null:
		hud.show_result(info, rec)


## Phone back button / Esc: one screen back.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and (e as InputEventKey).keycode == KEY_ESCAPE:
		_go_back()


func _go_back() -> void:
	if screen is PlayHud:
		show_map()
	elif screen is JourneyMap:
		show_title()
	else:
		get_tree().quit()
