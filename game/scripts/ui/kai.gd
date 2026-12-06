class_name Kai
extends RefCounted
## Kai: your friend with the van, who drives the road trip and has opinions about splashes.
## Lines for the journey map and, now and then, the rank card. Plus a small drawn avatar.

const COLOR := Color("ff8a5c")


## On the map: where we are on the trip.
static func map_line(save: JourneySave) -> String:
	if not save.seen_intro:
		return "Hey! Kai here. I've got the van, you've got the arm. Five spots, one summer. First stop: Blue Hollow, an old quarry with water so clear you can watch your rock sink."
	if save.spot_done():
		return "Blue Hollow: done! Old Bridge is next, but the van's making a noise. Give me a bit. Meanwhile, chase those S ranks."
	var left := JourneySave.GOALS.size() - save.goals_done()
	if save.throws == 0:
		return "Go on, drop one in. Then we'll talk technique."
	return "Blue Hollow: %d goal%s to go, then we hit the road." % [left, "" if left == 1 else "s"]


## After a throw, sometimes. Returns "" when Kai keeps quiet.
static func throw_line(info: Dictionary, rec: Dictionary, save: JourneySave) -> String:
	var rank: String = info["grade"]["rank"]
	var kind: String = info["kind"]
	if save.throws == 1:
		return "Ha! Hear that? Now flick it up, hard. Higher means bigger."
	if kind == "Mini Nuke":
		return "...I felt that one in my chest."
	if rec.get("spot_done", false):
		return "That's Blue Hollow done. Next stop, Old Bridge!"
	if not (rec["unlocked"] as Array).is_empty():
		return "Ooh, new rock. Give it a go."
	if rank == "S":
		return ["Perfect. Straight in, not a drop wasted.", "That's the one. Do it again.", "Textbook."][save.throws % 3]
	if save.throws % 4 == 0:
		if rank == "C":
			return "Higher! Flick straight up and let it come down steep."
		if kind == "Plip":
			return "Cute. Now try something bigger."
		return ["Nice bloop.", "Listen to that echo.", "The quarry likes that one."][save.throws % 3]
	return ""


## A round face: Kai.
static func avatar(px: float = 72.0) -> Control:
	var c := _Avatar.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


class _Avatar extends Control:
	func _draw() -> void:
		var s := minf(size.x, size.y)
		var c := size * 0.5
		var ink := Color("2b1a12")
		draw_circle(c, s * 0.5, Color(1, 1, 1, 0.92), true, -1.0, true)
		draw_circle(c, s * 0.46, Color("1d6f7a"), true, -1.0, true)
		# face
		draw_circle(c + Vector2(0, s * 0.06), s * 0.3, Color("e8b48c"), true, -1.0, true)
		# beanie
		var hat := PackedVector2Array()
		for i in 17:
			var a := PI + PI * i / 16.0
			hat.append(c + Vector2(cos(a) * 0.32, sin(a) * 0.3) * s + Vector2(0, -s * 0.02))
		draw_colored_polygon(hat, Kai.COLOR)
		draw_rect(Rect2(c + Vector2(-s * 0.33, -s * 0.06), Vector2(s * 0.66, s * 0.09)), Kai.COLOR.darkened(0.2))
		draw_circle(c + Vector2(0, -s * 0.34), s * 0.065, Kai.COLOR.darkened(0.2), true, -1.0, true)
		# eyes and a grin
		draw_circle(c + Vector2(-s * 0.1, s * 0.1), s * 0.035, ink, true, -1.0, true)
		draw_circle(c + Vector2(s * 0.1, s * 0.1), s * 0.035, ink, true, -1.0, true)
		draw_arc(c + Vector2(0, s * 0.16), s * 0.1, 0.4, PI - 0.4, 12, ink, maxf(2.0, s * 0.035), true)
