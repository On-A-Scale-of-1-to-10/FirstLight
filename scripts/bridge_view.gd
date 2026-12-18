class_name BridgeView
extends RefCounted
## Looking down from the bridge. Clear water over cobble, light wobbling on the
## bottom, trout holding in the seams and sliding sideways to eat. What they do
## tells you what to tie on: hugging the bottom, flashing at nymphs, or tipping
## up to sip bugs off the top. Your shadow lies on the water among theirs.
##
## SPACE count them, the way he did   ESC back down to the water

const W := 480.0
const H := 270.0
const RAIL := 232.0

var t := 0.0
var stones: Array = []
var fish: Array = []
var specks: Array = []
var rings: Array = []
var name := ""
var hatch_bug := ""
var hatch_k := 0.0
var pre_k := 0.0
var counting := -1.0
var count_line := ""
var thought := 0
var thought_t := 5.0
var rng := RandomNumberGenerator.new()


func _init(ctx: Dictionary) -> void:
	rng.randomize()
	name = ctx.get("bridge", "THE BRIDGE")
	for i in 260:
		stones.append({"p": Vector2(rng.randf_range(-10, W + 10), rng.randf_range(-10, RAIL + 10)),
			"r": rng.randf_range(3, 11) * (1.6 if rng.randf() < 0.12 else 1.0), "c": rng.randf(), "a": rng.randf_range(0.5, 0.85)})
	var n := rng.randi_range(5, 8)
	for i in n:
		var home := Vector2(rng.randf_range(80, 400), rng.randf_range(50, 200))
		fish.append({"home": home, "p": home, "len": rng.randf_range(22, 40), "ph": rng.randf() * TAU,
			"eat": 0.0, "dx": 0.0, "rise": 0.0, "hidden": i == n - 1})
	thought = rng.randi() % Thoughts.BRIDGE.size()
	set_hatch(ctx.get("bug", ""), float(ctx.get("k", 0.0)), float(ctx.get("pre", 0.0)))


func set_hatch(bug: String, k: float, pre: float) -> void:
	hatch_bug = bug
	hatch_k = k
	pre_k = pre


func behavior() -> String:
	if hatch_k > 0.3:
		return "TIPPING UP TO SIP %sS OFF THE TOP." % Bugs.BUGS[hatch_bug]["name"] if hatch_bug != "" else "RISING."
	if pre_k > 0.25:
		return "FLASHING SIDEWAYS. EATING NYMPHS IN THE DRIFT."
	return "HOLDING TIGHT TO THE BOTTOM. NOT MUCH MOVING."


func update(delta: float, s: Synth) -> String:
	t += delta
	var drift_rate := 2.0 + 10.0 * maxf(hatch_k, pre_k)
	if rng.randf() < delta * drift_rate:
		specks.append({"p": Vector2(rng.randf_range(40, 440), -4), "top": hatch_k > 0.3 and rng.randf() < 0.7})
	for sp in specks:
		sp["p"] += Vector2(sin(t + (sp["p"] as Vector2).x) * 4.0, 34.0) * delta
	specks = specks.filter(func(sp): return (sp["p"] as Vector2).y < RAIL)
	for f in fish:
		var home: Vector2 = f["home"]
		f["ph"] += delta * (5.0 + f["eat"] * 6.0)
		f["eat"] = maxf(0.0, float(f["eat"]) - delta * 1.5)
		f["rise"] = maxf(0.0, float(f["rise"]) - delta * 0.8)
		# slide over to take something drifting into its lane
		for sp in specks:
			var d: Vector2 = (sp["p"] as Vector2) - (f["p"] as Vector2)
			if d.y > -40.0 and d.y < -6.0 and absf(d.x) < 18.0 and f["eat"] <= 0.0 and rng.randf() < delta * 3.0:
				f["dx"] = d.x
				f["eat"] = 1.0
				if sp["top"]:
					f["rise"] = 1.0
					rings.append({"p": sp["p"], "t": 0.0})
					if s:
						s.plip(0.12)
				sp["p"] = Vector2(-99, RAIL + 9)
		f["dx"] = lerpf(float(f["dx"]), 0.0, delta * 0.8)
		var want := home + Vector2(f["dx"] + sin(t * 0.3 + f["ph"] * 0.05) * 4.0, sin(t * 0.21 + home.x) * 3.0)
		f["p"] = (f["p"] as Vector2).lerp(want, minf(1.0, delta * 2.0))
	for r in rings:
		r["t"] += delta
	rings = rings.filter(func(r): return r["t"] < 2.5)
	thought_t -= delta
	if thought_t <= -10.0:
		thought = (thought + 1) % Thoughts.BRIDGE.size()
		thought_t = rng.randf_range(10.0, 16.0)
	if counting >= 0.0:
		counting += delta
		var seen := 0
		for f in fish:
			if not f["hidden"]:
				seen += 1
		if counting > seen * 1.4 + 3.5:
			counting = -1.0
	if Input.is_action_just_pressed("act") and counting < 0.0 and t > 0.5:
		counting = 0.0
		var seen := 0
		for f in fish:
			if not f["hidden"]:
				seen += 1
		count_line = "%s. %s, IF YOU COUNT IT THE OLD WAY. THERE'S ALWAYS ONE YOU DON'T SEE." % [_word(seen), _word(seen + 1)]
	if Input.is_action_just_pressed("back") and t > 0.8:
		return "done"
	return ""


func _word(n: int) -> String:
	var w := ["NONE", "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE", "TEN"]
	return w[clampi(n, 0, 10)]


func draw(ci: CanvasItem, glow: float) -> void:
	var deep := Color(0.10, 0.20, 0.22).lerp(Color(0.18, 0.34, 0.34), glow)
	ci.draw_rect(Rect2(0, 0, W, H), deep)
	# the bottom: cobble in olive and rust, softened by depth
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.26, 0.26, 0.20).lerp(deep, 0.45))
	for st in stones:
		var c := Color(0.32, 0.31, 0.24).lerp(Color(0.38, 0.30, 0.22), float(st["c"])).lerp(Color(0.24, 0.26, 0.22), Paint.h1(float(st["c"]) * 50.0)).lerp(deep, 0.5)
		var p: Vector2 = st["p"]
		var r: float = st["r"]
		Paint.ellipse(ci, p + Vector2(1.5, 1.5), r, r * float(st["a"]), Color(0, 0, 0, 0.12))
		Paint.ellipse(ci, p, r, r * float(st["a"]), c)
		Paint.ellipse(ci, p + Vector2(-r * 0.25, -r * 0.2), r * 0.45, r * float(st["a"]) * 0.35, c.lightened(0.06))
	# light through moving water, wobbling across the stones
	for i in 70:
		var y := fposmod(Paint.h1(i * 2.3) * (RAIL + 20) + t * 18.0, RAIL + 20) - 10
		var x := Paint.h1(i * 5.1) * W + sin(t * 1.3 + i) * 6.0
		var w := 6.0 + Paint.h1(i) * 14.0
		ci.draw_line(Vector2(x, y), Vector2(x + w, y + sin(t * 2.0 + i) * 2.0), Color(0.85, 0.95, 0.80, 0.10 + 0.05 * glow), 1.0)
	# fish, from above
	for f in fish:
		_trout(ci, f)
	for sp in specks:
		var p: Vector2 = sp["p"]
		ci.draw_rect(Rect2(p.floor(), Vector2(1, 1)), Color(0.95, 0.92, 0.80, 0.8) if sp["top"] else Color(0.3, 0.25, 0.15, 0.8))
	for r in rings:
		var k: float = r["t"] / 2.5
		ci.draw_arc(r["p"], 2.0 + k * 16.0, 0, TAU, 20, Color(1, 1, 1, 0.45 * (1.0 - k)), 1.0)
	# the bridge's shadow on the water, and one figure in it
	var sh := Color(0, 0.02, 0.03, 0.32)
	ci.draw_rect(Rect2(0, 186, W, 40), sh)
	var fx := 300.0
	Paint.ellipse(ci, Vector2(fx, 182), 6, 7, sh)
	ci.draw_rect(Rect2(fx - 10, 186, 20, 8), sh)
	# surface glare
	for i in 24:
		var x := fposmod(Paint.h1(i * 7.0) * W + t * 3.0, W)
		ci.draw_rect(Rect2(x, Paint.h1(i * 3.0) * RAIL, 10 + Paint.h1(i) * 20.0, 1), Color(1, 1, 1, 0.06 + 0.04 * sin(t + i)))
	# the railing
	var rail := Color(0.20, 0.18, 0.16).lerp(Color(0.40, 0.36, 0.32), glow)
	ci.draw_rect(Rect2(0, RAIL, W, H - RAIL), Color(0.12, 0.11, 0.10))
	ci.draw_rect(Rect2(0, RAIL, W, 6), rail)
	ci.draw_rect(Rect2(0, RAIL, W, 1), rail.lightened(0.4))
	for x in range(10, int(W), 60):
		ci.draw_rect(Rect2(x, RAIL + 6, 6, H - RAIL), rail.darkened(0.3))
	PixelFont.draw(ci, Vector2(12, 12), name, Color(1, 0.95, 0.88), 2)
	PixelFont.draw(ci, Vector2(12, 28), behavior(), Color(0.85, 0.95, 0.88, 0.85), 1, false)
	if counting >= 0.0:
		var i := 0
		for f in fish:
			if f["hidden"]:
				continue
			if counting > i * 1.4 + 0.3:
				PixelFont.draw(ci, (f["p"] as Vector2) + Vector2(16, -10), str(i + 1), Color(1, 1, 1, 0.8))
			i += 1
		if counting > i * 1.4 + 0.6:
			PixelFont.draw_centered(ci, W / 2.0, RAIL + 14, count_line, Color(1, 0.95, 0.88, minf(1.0, counting - i * 1.4)), 1, false)
	elif thought_t < 0.0:
		var a := clampf(-thought_t / 2.0, 0.0, 1.0) * clampf((10.0 + thought_t) / 2.0, 0.0, 1.0)
		PixelFont.draw_centered(ci, W / 2.0, RAIL + 14, Thoughts.BRIDGE[thought], Color(1.0, 0.96, 0.90, 0.9 * a), 1, false)
	var ha := 0.45 * (1.0 - smoothstep(8.0, 12.0, t))
	PixelFont.draw_centered(ci, W / 2.0, H - 10, "SPACE COUNT THEM   ESC BACK DOWN TO THE WATER", Color(1, 1, 1, ha), 1, false)


func _trout(ci: CanvasItem, f: Dictionary) -> void:
	var p: Vector2 = f["p"]
	var L: float = f["len"] * (1.0 + 0.12 * float(f["rise"]))
	var wag := sin(float(f["ph"])) * (0.10 + 0.15 * float(f["eat"]))
	var flash := float(f["eat"]) * (0.5 + 0.5 * sin(float(f["ph"]) * 2.0))
	var back := Color(0.16, 0.18, 0.12).lerp(Color(0.62, 0.62, 0.55), flash * 0.6)
	if f["hidden"]:
		back.a = 0.35
	# shadow on the bottom, offset from the fish
	var shp := p + Vector2(10, 14)
	Paint.ellipse(ci, shp, L * 0.15, L * 0.5, Color(0, 0, 0, 0.18))
	# body: head upstream (up the screen), tail swinging
	var pts := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var k := i / float(n)
		var w := sin(pow(k, 0.8) * PI) * L * 0.2 * (1.15 - k * 0.6)
		var bend := sin(k * PI * 0.9) * wag * L * 0.35 * k
		pts.append(p + Vector2(w + bend, -L * 0.5 + k * L))
	for i in range(n, -1, -1):
		var k := i / float(n)
		var w := sin(pow(k, 0.8) * PI) * L * 0.2 * (1.15 - k * 0.6)
		var bend := sin(k * PI * 0.9) * wag * L * 0.35 * k
		pts.append(p + Vector2(-w + bend, -L * 0.5 + k * L))
	Kit.fill(ci, _fan_order(pts), back)
	# pectoral fins, and the darker line down the back
	var pf := p + Vector2(0, -L * 0.18)
	Kit.fill(ci, PackedVector2Array([pf + Vector2(L * 0.1, 0), pf + Vector2(L * 0.24, L * 0.08 + wag * 3.0), pf + Vector2(L * 0.1, L * 0.06)]), back.darkened(0.15))
	Kit.fill(ci, PackedVector2Array([pf + Vector2(-L * 0.1, 0), pf + Vector2(-L * 0.24, L * 0.08 - wag * 3.0), pf + Vector2(-L * 0.1, L * 0.06)]), back.darkened(0.15))
	var tail := p + Vector2(wag * L * 0.4, L * 0.5)
	Kit.fill(ci, PackedVector2Array([tail, tail + Vector2(-L * 0.12 + wag * 6.0, L * 0.18), tail + Vector2(L * 0.12 + wag * 6.0, L * 0.18)]), back)
	ci.draw_line(p + Vector2(0, -L * 0.45), p + Vector2(wag * L * 0.2, L * 0.35), back.darkened(0.3), 1.0)


## Convex-ish outline as a fan from its centroid.
func _fan_order(pts: PackedVector2Array) -> PackedVector2Array:
	var c := Vector2.ZERO
	for q in pts:
		c += q
	c /= pts.size()
	var out := PackedVector2Array([c])
	out.append_array(pts)
	return out
