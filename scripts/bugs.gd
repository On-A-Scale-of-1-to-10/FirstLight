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
static func _px(ci: CanvasItem, o: Vector2, x: float, y: float, s: int, c: Color, w := 1.0, h := 1.0) -> void:
	ci.draw_rect(Rect2(o.x + floorf(x) * s, o.y + floorf(y) * s, w * s, h * s), c)


## Draws a fly centered on `c`, head to the right. `s` = pixel scale.
static func draw_fly(ci: CanvasItem, f: Dictionary, c: Vector2, s: int) -> void:
	var L := hook_len(f["hook"])
	var o := c - Vector2(L * s * 0.5, 0)
	var body: Color = f["body"]
	var post: Color = f["post"]
	var steel := Color(0.62, 0.62, 0.68)
	var hackle := Color(0.55, 0.42, 0.30)
	# hook: shank, bend and point
	_px(ci, o, 0, 2, s, steel, L, 1)
	_px(ci, o, -1, 3, s, steel)
	_px(ci, o, 0, 4, s, steel, 2, 1)
	_px(ci, o, 2, 3, s, steel)
	_px(ci, o, L, 1, s, steel)
	match f["kind"]:
		"para", "compara":
			for k in 3:
				_px(ci, o, -2 - k, 1 - k % 2, s, hackle.lightened(0.2))
			for x in L - 3:
				_px(ci, o, x, 1 + (1 if x < 2 else 0), s, body, 1, 1 if x < 2 else 2)
			if f["kind"] == "para":
				_px(ci, o, L - 4, -3, s, post, 1, 4)
				_px(ci, o, L - 6, 0, s, hackle, 5, 1)
				_px(ci, o, L - 5, -1, s, Color(0.75, 0.72, 0.70), 3, 1)
			else:
				for k in 5:
					_px(ci, o, L - 6 + k, -3 + absi(k - 2), s, post, 1, 3 - absi(k - 2) + 1)
		"caddis":
			for x in L - 2:
				_px(ci, o, x, 1, s, body, 1, 2)
				if x % 2 == 0:
					_px(ci, o, x, 0, s, hackle)
			for x in L:
				_px(ci, o, x - 1, -1 + int(x * 0.3), s, post, 1, 2)
			_px(ci, o, L - 2, -1, s, post.darkened(0.2), 2, 2)
		"stimi":
			_px(ci, o, -3, 0, s, post, 3, 1)
			for x in L - 2:
				_px(ci, o, x, 1, s, body, 1, 2)
				_px(ci, o, x, 0 if x % 2 == 0 else 3, s, hackle)
			for x in L - 1:
				_px(ci, o, x, -1, s, post)
			_px(ci, o, L - 3, 0, s, Color(0.95, 0.45, 0.15), 2, 3)
			_px(ci, o, L - 2, -1, s, Color(0.6, 0.6, 0.6), 1, 5)
		"chubby":
			_px(ci, o, -1, -1, s, body, L + 1, 2)
			_px(ci, o, -1, 1, s, Color(0.12, 0.10, 0.10), L + 1, 1)
			_px(ci, o, L - 5, -4, s, post, 2, 3)
			for k in 3:
				_px(ci, o, 1 + k * 3, 2 + k % 2, s, Color(0.15, 0.15, 0.15), 1, 2)
				_px(ci, o, 2 + k * 3, -3, s, Color(0.15, 0.15, 0.15))
		"gnat":
			for x in L - 1:
				_px(ci, o, x, 1, s, body, 1, 2)
				_px(ci, o, x, 0 if x % 2 == 0 else 3, s, Color(0.75, 0.75, 0.75))
		"nymph":
			_px(ci, o, -2, 2, s, body.darkened(0.2), 2, 1)
			for x in L - 2:
				var th := 1 if x < L * 0.5 else 2
				_px(ci, o, x, 2 - (th - 1), s, body, 1, th + 1)
				if x % 2 == 1 and x < L * 0.6:
					_px(ci, o, x, 2, s, Color(0.85, 0.72, 0.35))
			_px(ci, o, L - 4, 0, s, body.darkened(0.45), 2, 1)
			_px(ci, o, L - 2, 0, s, post, 2, 3)   # bead
			if f["id"] == "frenchie":
				_px(ci, o, L - 3, 1, s, Color(0.95, 0.40, 0.55), 1, 2)
		"larva":
			for x in L - 1:
				var dy := 1 if (x > 1 and x < L - 3) else 0
				_px(ci, o, x, 1 + dy, s, body, 1, 2)
			_px(ci, o, L - 2, 1, s, post, 2, 2)
		"stone":
			_px(ci, o, -3, 0, s, body.darkened(0.2))
			_px(ci, o, -3, 4, s, body.darkened(0.2))
			_px(ci, o, -2, 1, s, body.darkened(0.2))
			_px(ci, o, -2, 3, s, body.darkened(0.2))
			for x in L - 1:
				_px(ci, o, x, 0, s, body, 1, 4)
				if x % 2 == 0:
					_px(ci, o, x, 2, s, body.darkened(0.3))
			for k in 3:
				_px(ci, o, 3 + k * 3, -1 - k % 2, s, Color(0.25, 0.2, 0.18), 1, 2)
				_px(ci, o, 3 + k * 3, 4, s, Color(0.25, 0.2, 0.18), 1, 2)
			_px(ci, o, L - 2, 1, s, post, 2, 2)
		"midge":
			for x in L - 1:
				_px(ci, o, x, 1, s, body, 1, 2)
				if x % 2 == 0:
					_px(ci, o, x, 1, s, post)
			_px(ci, o, L - 2, 1, s, Color(0.75, 0.75, 0.8), 2, 2)
		"bugger":
			for k in 7:
				_px(ci, o, -7 + k, 1 + (k % 3) - 1, s, body.darkened(0.2), 1, 2)
			for x in L:
				_px(ci, o, x, 0, s, body, 1, 4)
				_px(ci, o, x, -1 if x % 2 == 0 else 4, s, body.darkened(0.35))
			_px(ci, o, L - 1, 1, s, post, 2, 2)
		"sculpin":
			for k in 6:
				_px(ci, o, -6 + k, 2 + (k % 2), s, body.darkened(0.25), 1, 1)
			for x in L:
				var hh := 2 + int(x * 3.0 / L)
				_px(ci, o, x, 2 - hh / 2, s, body if x % 3 != 0 else post, 1, hh)
			_px(ci, o, L - 3, -1, s, post, 3, 6)
			_px(ci, o, L - 1, 0, s, Color(0.95, 0.85, 0.3))
		"cray":
			for x in L:
				_px(ci, o, x, 1, s, body if x % 2 == 0 else body.darkened(0.2), 1, 3)
			_px(ci, o, -3, 0, s, body.darkened(0.15), 3, 2)
			_px(ci, o, -3, 3, s, body.darkened(0.15), 3, 2)
			for k in 3:
				_px(ci, o, 3 + k * 2, 4, s, post, 1, 2)
			_px(ci, o, L, 1, s, Color(0.1, 0.1, 0.1))


## Underside-of-the-rock critters. `t` animates; `d` is heading (+1 right).
static func draw_nymph(ci: CanvasItem, id: String, c: Vector2, s: int, t: float, d := 1.0) -> void:
	var b: Dictionary = BUGS[id]
	var col: Color = b["nymph"]
	var dark := col.darkened(0.35)
	var leg := col.darkened(0.2)
	var wig := 1.0 if sin(t * 6.0) > 0.0 else 0.0
	var o := c.floor()
	var fx := func(x: float) -> float: return x * d
	match b["order"]:
		"mayfly":
			var L := 9 if b["size"] <= 1 else 12
			for k in 3:   # three tails
				_px(ci, o, fx.call(-L * 0.5 - 2 - k * 0.0), -1 + k, s, dark)
				_px(ci, o, fx.call(-L * 0.5 - 3), -2 + k * 2, s, dark)
			for x in L:
				var xx := -L * 0.5 + x
				var th := 1 if x < L * 0.5 else 2
				_px(ci, o, fx.call(xx), -th * 0.5, s, col, 1, th)
				if x < L * 0.5 and x % 2 == 0:
					_px(ci, o, fx.call(xx), -th * 0.5 - 1, s, col.lightened(0.25))   # gills
			_px(ci, o, fx.call(L * 0.5 - 4), -1, s, dark, 2, 2)   # wing pads
			for k in 3:
				_px(ci, o, fx.call(L * 0.5 - 5 + k * 2), -2 - wig, s, leg)
				_px(ci, o, fx.call(L * 0.5 - 5 + k * 2), 1 + wig, s, leg)
			_px(ci, o, fx.call(L * 0.5 + 1), -2, s, dark)
			_px(ci, o, fx.call(L * 0.5 + 1), 1, s, dark)
		"caddis":
			if int(c.x + c.y) % 3 == 0:
				# cased caddis: a little tube of pebbles
				for x in 7:
					_px(ci, o, fx.call(-4 + x), -1, s, Color(0.45 + Paint.h1(x + c.x) * 0.2, 0.40, 0.36), 1, 2)
				_px(ci, o, fx.call(3), -1, s, Color(0.2, 0.15, 0.1), 1, 2)
			else:
				for x in 9:
					var dy := sin(t * 3.0 + x * 0.8) * 0.6
					_px(ci, o, fx.call(-4 + x), -1 + dy, s, col if x % 2 == 0 else col.darkened(0.1), 1, 2)
				_px(ci, o, fx.call(5), -1, s, Color(0.2, 0.15, 0.1), 1, 2)
		"stone":
			var L := 14 if b["size"] == 3 else 18
			_px(ci, o, fx.call(-L * 0.5 - 3), -2, s, dark)
			_px(ci, o, fx.call(-L * 0.5 - 3), 2, s, dark)
			_px(ci, o, fx.call(-L * 0.5 - 2), -1, s, dark)
			_px(ci, o, fx.call(-L * 0.5 - 2), 1, s, dark)
			for x in L:
				var xx := -L * 0.5 + x
				_px(ci, o, fx.call(xx), -2, s, col if x % 2 == 0 else col.darkened(0.15), 1, 4)
			for k in 2:
				_px(ci, o, fx.call(L * 0.5 - 7 + k * 3), -2, s, dark, 2, 3)
			for k in 3:
				_px(ci, o, fx.call(L * 0.5 - 8 + k * 3), -4 - wig, s, leg, 1, 2)
				_px(ci, o, fx.call(L * 0.5 - 8 + k * 3), 2 + wig, s, leg, 1, 2)
			_px(ci, o, fx.call(L * 0.5 + 1), -3, s, dark)
			_px(ci, o, fx.call(L * 0.5 + 1), 2, s, dark)
		"midge":
			for x in 5:
				_px(ci, o, fx.call(-2 + x), sin(t * 8.0 + x) * 0.8, s, col)
		"fish":
			for x in 14:
				var hh := 1 + int((14 - x) / 4.0)
				_px(ci, o, fx.call(7 - x), -hh * 0.5, s, col if (x + int(c.x)) % 3 != 0 else col.darkened(0.3), 1, hh)
			_px(ci, o, fx.call(5), -1, s, Color(0.9, 0.8, 0.3))
			_px(ci, o, fx.call(-8), -1 + wig, s, col.darkened(0.2), 1, 2)
		"crust":
			for x in 10:
				_px(ci, o, fx.call(-5 + x), -1, s, col if x % 2 == 0 else col.darkened(0.2), 1, 3)
			_px(ci, o, fx.call(6), -3, s, col.darkened(0.1), 3, 2)
			_px(ci, o, fx.call(6), 2, s, col.darkened(0.1), 3, 2)
			for k in 3:
				_px(ci, o, fx.call(-1 + k * 2), -2 - wig, s, dark)
				_px(ci, o, fx.call(-1 + k * 2), 2 + wig, s, dark)


## Adult insects in the air (side view). `flap` 0/1 for wing beats.
static func draw_adult(ci: CanvasItem, id: String, c: Vector2, s: int, flap: int) -> void:
	var b: Dictionary = BUGS[id]
	var body: Color = b["body"]
	var wing: Color = b["wing"]
	var o := c.floor()
	match b["order"]:
		"mayfly":
			var L := 6 if b["size"] <= 1 else 8
			for k in 3:
				_px(ci, o, -L * 0.5 - 1 - k, -2 - k, s, body.darkened(0.3))   # long, upswept tails
			for x in L:
				var lift := -1 if x < 2 else 0
				_px(ci, o, -L * 0.5 + x, lift, s, body if x % 2 == 0 else body.darkened(0.12))
			_px(ci, o, L * 0.5, -1, s, body.darkened(0.25))   # head
			# upright sailboat wing, slim and slightly see-through
			var wh := 5 if flap == 0 else 4
			var wc := Color(wing.r, wing.g, wing.b, 0.85)
			_px(ci, o, 0, -wh, s, wc, 1, wh)
			_px(ci, o, 1, -wh + 1, s, wc, 1, wh - 1)
			_px(ci, o, 2, -wh + 3, s, wc, 1, wh - 3)
			_px(ci, o, 0, -wh, s, wing.lightened(0.3), 1, 1)
			for k in 2:
				_px(ci, o, 1 + k * 2, 1, s, body.darkened(0.35))   # legs
		"caddis":
			for x in 7:
				_px(ci, o, -3 + x, -1, s, wing if flap == 0 else wing.lightened(0.15), 1, 2)
			_px(ci, o, 4, -2, s, body)
			for x in 6:
				_px(ci, o, 4 + x, -3 - int(x / 2.0), s, body.darkened(0.2))   # antennae
			if flap == 1:
				_px(ci, o, -2, -3, s, wing.lightened(0.2), 5, 1)
		"stone":
			var L := 10 if b["size"] == 3 else 13
			for x in L:
				_px(ci, o, -L * 0.5 + x, 0, s, body, 1, 2)
			if flap == 0:
				_px(ci, o, -L * 0.5, -1, s, wing, L, 1)
			else:
				for k in 2:
					_px(ci, o, -2 + k * 3, -4, s, wing, 2, 3)
			_px(ci, o, L * 0.5, -1, s, body.darkened(0.3))
		"midge":
			_px(ci, o, 0, 0, s, body, 2, 1)
			_px(ci, o, 0, -1 - flap, s, wing)
