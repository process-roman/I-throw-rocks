class_name Friend
extends RefCounted
## The friend behind the camera. Text bubbles plus a synthesised grunt for now (voice is an open question).
## mood: 0 unimpressed, 1 fine, 2 impressed, 3 losing it. It picks which grunt plays.

const NAME := "Kai"


static func react(info: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var kind: String = info.get("kind", "Crown")
	var skips: int = info.get("skips", 0)
	var lines: Array[String] = []
	var mood := 1
	if info.get("perfect", false):
		mood = 3
		lines = ["OHHHHH! PERFECT! Did you see that?!", "NO WAY. That's the one. That's the clip!"]
	elif kind == "Rip":
		mood = 3
		lines = ["...where did it go? That was a RIP!", "Zero splash. Like an Olympic diver."]
	elif skips >= 4:
		mood = 3
		lines = ["%d skips! Are you kidding me?" % skips, "%d! It just kept going!" % skips]
	elif kind == "Double Crown":
		mood = 3
		lines = ["OHHH that was HUGE!", "Double crown! It went up twice!"]
	elif kind == "Column":
		mood = 2
		lines = ["Look at that column!", "Big boy. Big splash."]
	elif kind == "Thunk":
		mood = 2
		lines = ["Ha! Right on the pallet!", "Thunk! It's riding lower now.", "Load it up!"]
	elif kind == "Punch-through":
		mood = 2
		lines = ["Straight through the ice!", "Hear that crack?"]
	elif kind == "Ice skitter":
		mood = 2
		lines = ["Pew pew pew! The ice is singing!", "It's still sliding..."]
	elif skips >= 1:
		mood = 2
		lines = ["%d skip%s, nice." % [skips, "" if skips == 1 else "s"], "Skipper!"]
	elif info.get("on_target", false):
		mood = 2
		lines = ["Right in the ring!", "Bullseye."]
	elif kind == "Crown":
		mood = 1
		lines = ["Nice one.", "Solid splash.", "Clean."]
	elif kind == "Bellyflop":
		mood = 0
		lines = ["Oof. That one hurt.", "Belly flop. Brutal."]
	else:
		mood = 0
		lines = ["Kerplunk.", "That was weak, bro.", "Cute."]
	return {"text": lines[rng.randi_range(0, lines.size() - 1)], "mood": mood}
