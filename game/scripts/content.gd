class_name Content
extends RefCounted
## Loads res://content/index.tres once and answers lookups by id.

const INDEX_PATH := "res://content/index.tres"

static var _index: ContentIndex


static func data() -> ContentIndex:
	if _index == null:
		_index = load(INDEX_PATH) as ContentIndex
	return _index


static func rock(id: String) -> RockDef:
	for r in data().rocks:
		if r.id == id:
			return r
	return null


static func cliff(id: String) -> CliffDef:
	for reg in data().regions:
		for c in reg.cliffs:
			if c.id == id:
				return c
	return null


static func region_of(cliff_id: String) -> RegionDef:
	for reg in data().regions:
		for c in reg.cliffs:
			if c.id == cliff_id:
				return reg
	return null


static func upgrade(id: String) -> UpgradeDef:
	for u in data().upgrades:
		if u.id == id:
			return u
	return null


## Every career cliff in play order.
static func all_cliffs() -> Array[CliffDef]:
	var out: Array[CliffDef] = []
	for reg in data().regions:
		out.append_array(reg.cliffs)
	return out


## The cliff that must have a star before this one opens ("" for the first cliff of a region).
static func previous_cliff(cliff_id: String) -> String:
	var reg := region_of(cliff_id)
	if reg == null:
		return ""
	for i in reg.cliffs.size():
		if reg.cliffs[i].id == cliff_id:
			return reg.cliffs[i - 1].id if i > 0 else ""
	return ""
