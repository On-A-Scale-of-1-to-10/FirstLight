class_name Bugs
extends RefCounted
## Aquatic insects (and a couple of streamer foods), the flies in the fly box,
## how well a fly matches a bug, and procedural pixel art for both.
## Sizes: 0 tiny, 1 small, 2 medium, 3 large, 4 huge.

const BUGS := {
	"bwo": {"name": "BLUE-WINGED OLIVE", "order": "mayfly", "size": 1,
		"nymph": Color(0.42, 0.40, 0.22), "body": Color(0.48, 0.50, 0.28), "wing": Color(0.52, 0.54, 0.62)},
	"sulphur": {"name": "SULPHUR", "order": "mayfly", "size": 1,
		"nymph": Color(0.55, 0.38, 0.20), "body": Color(0.98, 0.82, 0.30), "wing": Color(0.95, 0.92, 0.70)},
	"hendrickson": {"name": "HENDRICKSON", "order": "mayfly", "size": 2,
		"nymph": Color(0.36, 0.24, 0.16), "body": Color(0.78, 0.55, 0.45), "wing": Color(0.50, 0.50, 0.56)},
	"pmd": {"name": "PALE MORNING DUN", "order": "mayfly", "size": 1,
		"nymph": Color(0.44, 0.34, 0.20), "body": Color(0.86, 0.82, 0.48), "wing": Color(0.80, 0.82, 0.80)},
	"caddis": {"name": "CADDIS", "order": "caddis", "size": 2,
		"nymph": Color(0.42, 0.78, 0.30), "body": Color(0.48, 0.44, 0.30), "wing": Color(0.70, 0.58, 0.40)},
	"golden_stone": {"name": "GOLDEN STONEFLY", "order": "stone", "size": 3,
		"nymph": Color(0.70, 0.52, 0.22), "body": Color(0.95, 0.75, 0.25), "wing": Color(0.80, 0.72, 0.50)},
	"salmonfly": {"name": "SALMONFLY", "order": "stone", "size": 4,
		"nymph": Color(0.16, 0.13, 0.12), "body": Color(0.95, 0.45, 0.18), "wing": Color(0.40, 0.34, 0.30)},
	"midge": {"name": "MIDGE", "order": "midge", "size": 0,
		"nymph": Color(0.70, 0.14, 0.14), "body": Color(0.12, 0.10, 0.12), "wing": Color(0.80, 0.82, 0.88)},
	"sculpin": {"name": "SCULPIN", "order": "fish", "size": 3,
		"nymph": Color(0.45, 0.40, 0.28), "body": Color(0.45, 0.40, 0.28), "wing": Color(0, 0, 0)},
	"crayfish": {"name": "CRAYFISH", "order": "crust", "size": 3,
		"nymph": Color(0.62, 0.36, 0.22), "body": Color(0.62, 0.36, 0.22), "wing": Color(0, 0, 0)},
}

## What lives in each river: subsurface food weights, and the hatches that come off.
const RIVER_FOOD := {
	"beaverkill": {"food": {"hendrickson": 3, "sulphur": 3, "caddis": 3, "bwo": 2, "midge": 1, "sculpin": 2, "crayfish": 2},
		"hatches": ["hendrickson", "sulphur", "caddis", "bwo"]},
	"madison": {"food": {"pmd": 3, "caddis": 3, "golden_stone": 2, "salmonfly": 2, "bwo": 2, "midge": 1, "sculpin": 2},
		"hatches": ["pmd", "caddis", "salmonfly", "golden_stone", "bwo"]},
	"deschutes": {"food": {"caddis": 4, "salmonfly": 3, "golden_stone": 2, "pmd": 2, "midge": 1, "sculpin": 2, "crayfish": 1},
		"hatches": ["salmonfly", "caddis", "golden_stone", "pmd"]},
}

## How much each kind of food likes each kind of water.
const HABITAT := {
	"mayfly": {"riffle": 0.8, "run": 1.0, "pool": 0.9, "glassy": 1.2, "pocket": 0.8},
	"caddis": {"riffle": 1.4, "run": 1.1, "pool": 0.6, "glassy": 0.6, "pocket": 1.1},
	"stone": {"riffle": 1.2, "run": 0.9, "pool": 0.3, "glassy": 0.3, "pocket": 1.5},
	"midge": {"riffle": 0.4, "run": 0.8, "pool": 1.3, "glassy": 1.4, "pocket": 0.4},
	"fish": {"riffle": 1.0, "run": 1.0, "pool": 1.0, "glassy": 0.6, "pocket": 1.3},
	"crust": {"riffle": 0.6, "run": 1.0, "pool": 1.3, "glassy": 0.8, "pocket": 1.0},
}

# method: 0 dry, 1 streamer, 2 nymph (matches Rivers.DRY / STREAMER / NYMPH)
const FLIES := [
	{"id": "adams", "name": "PARACHUTE ADAMS", "hook": 14, "method": 0, "kind": "para", "order": "mayfly", "size": 2, "generic": true,
		"body": Color(0.45, 0.44, 0.46), "post": Color(0.95, 0.95, 0.95), "match": []},
	{"id": "bwo_dry", "name": "PARACHUTE BWO", "hook": 20, "method": 0, "kind": "para", "order": "mayfly", "size": 1,
		"body": Color(0.48, 0.50, 0.28), "post": Color(0.55, 0.56, 0.62), "match": ["bwo"]},
	{"id": "sulphur_dry", "name": "SULPHUR COMPARADUN", "hook": 16, "method": 0, "kind": "compara", "order": "mayfly", "size": 1,
		"body": Color(0.98, 0.80, 0.28), "post": Color(0.85, 0.80, 0.62), "match": ["sulphur"]},
	{"id": "red_quill", "name": "RED QUILL", "hook": 14, "method": 0, "kind": "para", "order": "mayfly", "size": 2,
		"body": Color(0.70, 0.42, 0.36), "post": Color(0.55, 0.55, 0.60), "match": ["hendrickson"]},
	{"id": "pmd_dry", "name": "PMD SPARKLE DUN", "hook": 16, "method": 0, "kind": "compara", "order": "mayfly", "size": 1,
		"body": Color(0.84, 0.80, 0.46), "post": Color(0.80, 0.80, 0.76), "match": ["pmd"]},
	{"id": "ehc", "name": "ELK HAIR CADDIS", "hook": 16, "method": 0, "kind": "caddis", "order": "caddis", "size": 2,
		"body": Color(0.50, 0.44, 0.30), "post": Color(0.78, 0.66, 0.46), "match": ["caddis"]},
	{"id": "stimi", "name": "YELLOW STIMULATOR", "hook": 10, "method": 0, "kind": "stimi", "order": "stone", "size": 3, "attractor": true,
		"body": Color(0.96, 0.80, 0.25), "post": Color(0.80, 0.66, 0.44), "match": ["golden_stone"]},
	{"id": "chubby", "name": "CHUBBY CHERNOBYL", "hook": 8, "method": 0, "kind": "chubby", "order": "stone", "size": 4, "attractor": true,
		"body": Color(0.95, 0.48, 0.18), "post": Color(0.95, 0.95, 0.95), "match": ["salmonfly"]},
	{"id": "gnat", "name": "GRIFFITH'S GNAT", "hook": 20, "method": 0, "kind": "gnat", "order": "midge", "size": 0,
		"body": Color(0.20, 0.30, 0.22), "post": Color(0.6, 0.6, 0.6), "match": ["midge"]},

	{"id": "pt", "name": "PHEASANT TAIL", "hook": 18, "method": 2, "kind": "nymph", "order": "mayfly", "size": 1,
		"body": Color(0.52, 0.30, 0.18), "post": Color(0.85, 0.68, 0.25), "match": ["bwo", "pmd"]},
	{"id": "hares_ear", "name": "HARE'S EAR", "hook": 14, "method": 2, "kind": "nymph", "order": "mayfly", "size": 2, "generic": true,
		"body": Color(0.55, 0.45, 0.32), "post": Color(0.85, 0.68, 0.25), "match": ["hendrickson"]},
	{"id": "frenchie", "name": "FRENCHIE", "hook": 16, "method": 2, "kind": "nymph", "order": "mayfly", "size": 1,
		"body": Color(0.60, 0.40, 0.22), "post": Color(0.95, 0.40, 0.55), "match": ["sulphur"]},
	{"id": "rockworm", "name": "GREEN ROCK WORM", "hook": 14, "method": 2, "kind": "larva", "order": "caddis", "size": 2,
		"body": Color(0.42, 0.80, 0.32), "post": Color(0.20, 0.16, 0.12), "match": ["caddis"]},
	{"id": "golden_n", "name": "GOLDEN STONE NYMPH", "hook": 10, "method": 2, "kind": "stone", "order": "stone", "size": 3,
		"body": Color(0.72, 0.54, 0.24), "post": Color(0.85, 0.68, 0.25), "match": ["golden_stone"]},
	{"id": "rubberlegs", "name": "PAT'S RUBBER LEGS", "hook": 8, "method": 2, "kind": "stone", "order": "stone", "size": 4,
		"body": Color(0.18, 0.15, 0.13), "post": Color(0.85, 0.68, 0.25), "match": ["salmonfly"]},
	{"id": "zebra", "name": "ZEBRA MIDGE", "hook": 20, "method": 2, "kind": "midge", "order": "midge", "size": 0,
		"body": Color(0.10, 0.10, 0.12), "post": Color(0.85, 0.85, 0.90), "match": ["midge"]},
	{"id": "bugger", "name": "OLIVE WOOLLY BUGGER", "hook": 8, "method": 1, "kind": "bugger", "order": "fish", "size": 3, "generic": true,
		"body": Color(0.36, 0.40, 0.20), "post": Color(0.85, 0.68, 0.25), "match": []},
	{"id": "sculpin_f", "name": "SCULPIN", "hook": 4, "method": 1, "kind": "sculpin", "order": "fish", "size": 3,
		"body": Color(0.48, 0.42, 0.28), "post": Color(0.30, 0.26, 0.18), "match": ["sculpin"]},
	{"id": "cray_f", "name": "CRAYFISH", "hook": 6, "method": 1, "kind": "cray", "order": "crust", "size": 3,
		"body": Color(0.66, 0.38, 0.22), "post": Color(0.40, 0.22, 0.14), "match": ["crayfish"]},
]

const DEFAULT_FLY := ["adams", "bugger", "hares_ear"]


static func fly(id: String) -> Dictionary:
	for f in FLIES:
		if f["id"] == id:
			return f
	return FLIES[0]


## How convincing a fly is when fish are eating `bug_id`.
static func score(f: Dictionary, bug_id: String) -> float:
	var b: Dictionary = BUGS[bug_id]
	if (f["match"] as Array).has(bug_id):
		return 1.8
	if f["order"] == b["order"]:
		if f.get("generic", false):
			return 1.15
		return 1.05 if f["size"] == b["size"] else 0.75
	if f.get("generic", false) and f["order"] == "fish" and b["order"] in ["fish", "crust"]:
		return 1.0
	return 0.35


## Weighted match against a dictionary of food -> weight.
static func score_food(f: Dictionary, food: Dictionary) -> float:
	var tot := 0.0
	var acc := 0.0
	for k in food:
		var w: float = food[k]
		if f["method"] == 1 and not (BUGS[k]["order"] in ["fish", "crust"]):
			continue  # streamers imitate food that swims, not bugs
		tot += w
		acc += w * score(f, k)
	if tot <= 0.0:
		return 0.9 if f.get("generic", false) else 0.6
	return acc / tot


static func verdict(s: float) -> String:
	if s >= 1.6:
		return "A DEAD RINGER."
	if s >= 1.0:
		return "CLOSE ENOUGH. SIMILAR SHAPE AND SIZE."
	if s >= 0.7:
		return "THE RIGHT IDEA, WRONG SIZE OR COLOR."
	return "NOTHING LIKE WHAT THEY'RE EATING."


static func hook_len(hook: int) -> int:
	return clampi(int(16 - hook * 0.55), 5, 15)


# ---------------------------------------------------------------- drawing
# Sprites are generated by tools/make_sprites.py (vector art -> pixel art).
static var _tex := {}


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load("res://assets/sprites/%s.png" % name)
	return _tex[name]


static func _blit(ci: CanvasItem, t: Texture2D, c: Vector2, flip := 1.0) -> void:
	if t == null:
		return
	var half := (t.get_size() / 2.0).floor()
	if flip < 0.0:
		ci.draw_set_transform(c.floor(), 0.0, Vector2(-1, 1))
		ci.draw_texture(t, -half)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		ci.draw_texture(t, c.floor() - half)


## A fly from the box, centered on `c`, head to the right.
static func draw_fly(ci: CanvasItem, f: Dictionary, c: Vector2, _s := 1) -> void:
	_blit(ci, tex("fly_" + f["id"]), c)


## A critter from under a rock (top-down view). `d` = +1 faces right, -1 left.
static func draw_nymph(ci: CanvasItem, id: String, c: Vector2, _s: int, t: float, d := 1.0, cased := false) -> void:
	var frame := int(t * 4.0) % 2
	var name := "nymph_%s_%d" % [id, frame]
	if id == "caddis" and cased:
		name = "nymph_caddis_cased_%d" % frame
	_blit(ci, tex(name), c, d)


## An adult insect in the air (side view). `flap` is the wing-beat frame.
static func draw_adult(ci: CanvasItem, id: String, c: Vector2, _s: int, flap: int, d := 1.0) -> void:
	_blit(ci, tex("adult_%s_%d" % [id, flap % 2]), c, d)


## The same insect as a speck in the air over the water.
static func draw_tiny(ci: CanvasItem, id: String, c: Vector2, flap: int, d := 1.0) -> void:
	_blit(ci, tex("tiny_%s_%d" % [id, flap % 2]), c, d)
