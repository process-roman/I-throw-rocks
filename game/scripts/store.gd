class_name Store
extends Node
## The Supporter pack (one purchase: no ads, the Moonstone, extra ambiences) and rewarded ads (watch one
## to double a throw's pebbles, or turn up a rare rock). Ads are only ever offered, never forced, and at
## most once per REWARD_COOLDOWN. Supporters get the same rewards with no ad.
##
## The backend here is a mock: a "TEST AD" screen with a countdown and a "TEST PURCHASE" confirm, so the
## flows can be played and tested. TODO before release, behind the same signals:
##  - iOS: StoreKit 2 (non-consumable "supporter_pack", restore via AppStore.sync)
##  - Android: Play Billing (one-time product "supporter_pack", restore via queryPurchases)
##  - Rewarded ads: one network with a Godot plugin (AdMob or AppLovin MAX), non-personalised by default,
##    with the iOS ATT prompt only if personalised ads are ever turned on.

signal purchased(product: String)
signal reward_granted(kind: String)

const SUPPORTER := "supporter_pack"
const SUPPORTER_PRICE := "$3.99"
const REWARD_COOLDOWN := 300.0     # s between rewarded offers
const AD_SECONDS := 5

var career: Career
var backend := "mock"
var auto_confirm := false          # tests: mock purchases and ads complete at once
var _overlay: CanvasLayer
var _pending := ""


func setup(c: Career) -> void:
	career = c


func owns_supporter() -> bool:
	return bool(career.data.get("supporter", false))


func can_reward(now: float = -1.0) -> bool:
	var t := Time.get_unix_time_from_system() if now < 0.0 else now
	return t - float(career.data["ads"]["last_reward"]) >= REWARD_COOLDOWN


func reward_label(kind: String) -> String:
	var what := "Double pebbles" if kind == "double" else "Find a rare rock"
	return ("★ " if owns_supporter() else "▶ Ad: ") + what


## Plays a rewarded ad (or skips it for supporters); the reward only comes if the ad finishes.
func show_rewarded(kind: String) -> void:
	if owns_supporter() or auto_confirm:
		_grant(kind)
		return
	_pending = kind
	_show_ad()


func buy_supporter() -> void:
	if owns_supporter():
		return
	if auto_confirm:
		_unlock_supporter()
		return
	_show_confirm()


## Mock: nothing to restore beyond what the save already has. Real backends re-query the store.
func restore() -> bool:
	return owns_supporter()


func _grant(kind: String) -> void:
	var ads: Dictionary = career.data["ads"]
	ads["last_reward"] = Time.get_unix_time_from_system()
	ads["rewards"] = int(ads["rewards"]) + 1
	career.save()
	reward_granted.emit(kind)


func _unlock_supporter() -> void:
	career.data["supporter"] = true
	career.save()
	purchased.emit(SUPPORTER)


# ---------------------------------------------------------------- mock screens

func _panel(title: String, body: String) -> VBoxContainer:
	_close_overlay()
	_overlay = CanvasLayer.new()
	_overlay.layer = 50
	_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.07, 0.94)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -260.0
	box.offset_right = 260.0
	box.offset_top = -220.0
	box.offset_bottom = 220.0
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22)
	dim.add_child(box)
	box.add_child(_text(title, 44, Color(1.0, 0.84, 0.35)))
	box.add_child(_text(body, 24, Color(0.85, 0.88, 0.92)))
	return box


func _show_ad() -> void:
	var box := _panel("TEST AD", "A real ad plays here.\nFinish it for the reward.")
	var count := _text("Reward in %d" % AD_SECONDS, 30, Color.WHITE)
	box.add_child(count)
	var skip := _button("Skip (no reward)", func() -> void:
		_pending = ""
		_close_overlay())
	box.add_child(skip)
	var start := Time.get_ticks_msec()
	var tick := Timer.new()
	tick.wait_time = 0.2
	tick.ignore_time_scale = true
	tick.autostart = true
	_overlay.add_child(tick)
	tick.timeout.connect(func() -> void:
		var left := AD_SECONDS - int((Time.get_ticks_msec() - start) / 1000)
		if left > 0:
			count.text = "Reward in %d" % left
			return
		tick.stop()
		count.text = "Done!"
		skip.queue_free()
		box.add_child(_button("Collect", func() -> void:
			var kind := _pending
			_pending = ""
			_close_overlay()
			if kind != "":
				_grant(kind))))


func _show_confirm() -> void:
	var box := _panel("Supporter pack", "No ads, ever\nMoonstone: a rock that glows\nDawn and rain ambiences\n\n%s  ·  TEST PURCHASE\n(no money changes hands)" % SUPPORTER_PRICE)
	box.add_child(_button("Buy", func() -> void:
		_close_overlay()
		_unlock_supporter()))
	box.add_child(_button("Not now", _close_overlay))


func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null


func _text(s: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	return l


func _button(s: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(320.0, 72.0)
	b.add_theme_font_size_override("font_size", 28)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b
