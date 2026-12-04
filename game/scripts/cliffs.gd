class_name Cliffs
extends RefCounted
## The test cliffs. h = height of the cliff top above the water.
## sidearm: crouched, flat release (for skipping). ice: thin ice covers the lake.
## clear: see-through water with a visible bottom, where sunk rocks stay. chop: how rough the water is.

const LIST := [
	{"name": "Low ledge", "h": 1.5, "sidearm": true, "ice": false, "clear": true, "chop": 0.25, "wind": 0.5},
	{"name": "Old quarry", "h": 12.0, "sidearm": false, "ice": false, "clear": true, "chop": 0.35, "wind": 0.7},
	{"name": "Frozen lake", "h": 25.0, "sidearm": false, "ice": true, "clear": false, "chop": 0.0, "wind": 0.8},
	{"name": "Sea cliff", "h": 35.0, "sidearm": false, "ice": false, "clear": false, "chop": 1.0, "wind": 1.0},
	{"name": "Headland", "h": 120.0, "sidearm": false, "ice": false, "clear": false, "chop": 1.0, "wind": 1.0},
	{"name": "Fjord", "h": 300.0, "sidearm": false, "ice": false, "clear": false, "chop": 0.7, "wind": 1.0},
]
const DEFAULT := 3
const BOTTOM_DEPTH := 3.5
