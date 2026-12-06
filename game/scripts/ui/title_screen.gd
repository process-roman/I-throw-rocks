class_name TitleScreen
extends Control
## The title over the live spot: the quarry from up on the rim, rocks going in now and then.

signal play_pressed
signal sound_toggled(on: bool)

var save: JourneySave
var _sound: Button
var _sound_icon: UiIcon


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := UiKit.fade(Color(0.01, 0.04, 0.06, 0.75), Color(0.01, 0.04, 0.06, 0.0))
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 560
	add_child(top)
	var bottom := UiKit.fade(Color(0.01, 0.04, 0.06, 0.0), Color(0.01, 0.04, 0.06, 0.8))
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -520
	add_child(bottom)

	var safe := UiKit.safe_top(self)
	# the wordmark
	var mark := VBoxContainer.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	mark.offset_top = safe + 120
	mark.add_theme_constant_override("separation", -34)
	add_child(mark)
	for w in ["CLIFF", "ROCKS"]:
		var l := UiKit.label(w, 150, 1000)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_shadow_color", Color(0.0, 0.1, 0.14, 0.55))
		l.add_theme_constant_override("shadow_offset_y", 6)
		l.add_theme_constant_override("shadow_outline_size", 22)
		mark.add_child(l)
	var tag := UiKit.label("Drop it.  Hear it.  Rank it.", 32, 800, Color(0.75, 0.97, 0.94))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 52)
	mark.add_child(gap)
	mark.add_child(tag)

	# play, and a line about where you're at
	var foot := VBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -330
	foot.offset_bottom = -110
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 26)
	add_child(foot)
	var play := UiKit.button("Play", 46)
	play.custom_minimum_size = Vector2(420, 112)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(func() -> void: play_pressed.emit())
	foot.add_child(play)
	var info := UiKit.label(_status(), 26, 700, UiKit.TEXT_DIM)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_child(info)

	_sound = UiKit.icon_button("sound_on" if save.sound else "sound_off", 84)
	_sound_icon = _sound.get_node("Icon")
	UiKit.pin(_sound, Vector2(1, 0), Vector2(-112, safe), Vector2(84, 84))
	_sound.pressed.connect(_toggle_sound)
	add_child(_sound)

	UiKit.pop_in(mark, 0.1)
	UiKit.pop_in(play, 0.35)


func _status() -> String:
	if save.throws == 0:
		return "A road trip of satisfying splashes"
	return "Level %d  ·  %d splash%s found  ·  %d throws" % [save.level(), save.kinds.size(),
		"" if save.kinds.size() == 1 else "es", save.throws]


func _toggle_sound() -> void:
	save.sound = not save.sound
	save.save()
	_sound_icon.set_kind("sound_on" if save.sound else "sound_off")
	sound_toggled.emit(save.sound)
