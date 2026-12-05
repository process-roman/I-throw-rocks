class_name RegionDef
extends Resource
## A region: a page of postcards in the album.

@export var id := ""
@export var name := ""
@export var heights := ""               ## e.g. "5–15 m"
@export_multiline var blurb := ""
@export var stars_to_unlock := 0
@export var color := Color(0.4, 0.5, 0.6)
@export var cliffs: Array[CliffDef] = []
