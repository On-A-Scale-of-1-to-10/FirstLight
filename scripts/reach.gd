class_name Reach
extends RefCounted
## One walkable stretch of river built from a spot's list of water types.
## World space: x runs downstream (0..length), y runs across the river
## (WATER_TOP = far bank edge, WATER_BOT = near bank edge).

const RES := 4.0
const WATER_TOP := 64.0
const WATER_BOT := 204.0
const MAXS := 45.0
const PAD := 220.0
const TYPES := ["riffle", "run", "pool", "glassy", "pocket"]

var length := 1200.0
var segs: Array = []
var spd := PackedFloat32Array()
var base := PackedFloat32Array()
var wid := PackedFloat32Array()
var depth := PackedFloat32Array()
var tidx := PackedInt32Array()
var center := PackedFloat32Array()   # display-only lateral offset of the river
var wscale := PackedFloat32Array()   # display-only width scale
var rocks: Array = []
var logs: Array = []
var buckets := {}
var env := "catskill"


func build(spot: Dictionary, env_name: String, rng: RandomNumberGenerator) -> void:
	env = env_name
	segs.clear()
	var x := 0.0
	for s in spot["reach"]:
		segs.append({"type": s[0], "x0": x, "x1": x + float(s[1])})
		x += float(s[1])
	length = x
	var n := int(ceil((length + PAD * 2.0) / RES)) + 1
	var raw := []
	for k in 4:
		var a := PackedFloat32Array()
		a.resize(n)
		raw.append(a)
	tidx.resize(n)
	for i in n:
		var wx := i * RES - PAD
		var t := type_at_raw(wx)
		var p: Dictionary = Rivers.WATER[t]
		raw[0][i] = p["spd"]
		raw[1][i] = p["base"]
		raw[2][i] = p["w"]
		raw[3][i] = p["depth"]
		tidx[i] = TYPES.find(t)
	# smooth the transitions between water types (~50 units)
	var outs := []
	var rad := 6
	for k in 4:
		var src: PackedFloat32Array = raw[k]
		var o := PackedFloat32Array()
		o.resize(n)
		for i in n:
			var sum := 0.0
			var cnt := 0
			for j in range(maxi(0, i - rad), mini(n, i + rad + 1)):
				sum += src[j]
				cnt += 1
			o[i] = sum / cnt
		outs.append(o)
	spd = outs[0]
	base = outs[1]
	wid = outs[2]
	depth = outs[3]
	# meanders + width: pools and flats spread out, riffles pinch in
	center.resize(n)
	wscale.resize(n)
	var ph1 := rng.randf() * TAU
	var ph2 := rng.randf() * TAU
	var amp1 := rng.randf_range(34.0, 50.0)
	var amp2 := rng.randf_range(10.0, 18.0)
	var wraw := PackedFloat32Array()
	wraw.resize(n)
	var wmap := {"riffle": 0.86, "run": 1.0, "pool": 1.2, "glassy": 1.08, "pocket": 0.95}
	for i in n:
		var wx := i * RES - PAD
		center[i] = sin(wx / 520.0 * TAU + ph1) * amp1 + sin(wx / 210.0 * TAU + ph2) * amp2
		wraw[i] = wmap[TYPES[tidx[i]]]
	for i in n:
		var sum := 0.0
		var cnt := 0
		for j in range(maxi(0, i - 14), mini(n, i + 15)):
			sum += wraw[j]
			cnt += 1
		wscale[i] = sum / cnt
	_make_rocks(rng)
	_make_logs(rng)


func type_at_raw(x: float) -> String:
	if segs.is_empty():
		return "run"
	if x < 0.0:
		return segs[0]["type"]
	for s in segs:
		if x < s["x1"]:
			return s["type"]
	return segs[segs.size() - 1]["type"]


func _i(x: float) -> int:
	return clampi(int((x + PAD) / RES), 0, spd.size() - 1)


func type_at(x: float) -> String:
	return TYPES[tidx[_i(x)]]


func depth_at(x: float) -> float:
	return depth[_i(x)]


func _make_rocks(rng: RandomNumberGenerator) -> void:
	rocks.clear()
	buckets.clear()
	for s in segs:
		var L: float = s["x1"] - s["x0"]
		var count := 0
		var rmin := 3.0
		var rmax := 5.0
		match s["type"]:
			"pocket":
				count = int(L / 32.0)
				rmin = 4.0
				rmax = 7.5
			"riffle":
				count = int(L / 95.0)
			"run":
				count = int(L / 160.0)
				rmax = 6.0
			"pool":
				count = 1
				rmin = 7.0
				rmax = 9.0
		for k in count:
			var rx: float = rng.randf_range(s["x0"] + 10.0, s["x1"] - 10.0)
			if s["type"] == "pool":
				rx = s["x0"] + 30.0
			var u := rng.randf_range(0.18, 0.85)
			add_rock(Vector2(rx, lerpf(WATER_TOP, WATER_BOT, u)), rng.randf_range(rmin, rmax))


func _make_logs(rng: RandomNumberGenerator) -> void:
	logs.clear()
	var x := rng.randf_range(80.0, 220.0)
	while x < length - 60.0:
		var far := rng.randf() < 0.5
		var y0 := WATER_TOP - 3.0 if far else WATER_BOT + 3.0
		var into := 1.0 if far else -1.0
		var L := rng.randf_range(32.0, 58.0)
		var ang := rng.randf_range(0.35, 0.8)   # angled downstream, like a fallen tree
		var p0 := Vector2(x, y0)
		var p1 := p0 + Vector2(cos(ang), sin(ang) * into) * L
		logs.append({"p0": p0, "p1": p1, "r": rng.randf_range(2.2, 3.2), "seed": rng.randi()})
		# the log breaks the current like a row of rocks
		var k := 0.15
		while k <= 1.0:
			var q := p0.lerp(p1, k)
			if q.y > WATER_TOP + 2 and q.y < WATER_BOT - 2:
				add_rock(q, 3.5, true)
			k += 0.15
		x += rng.randf_range(260.0, 420.0)


func log_dist(p: Vector2) -> float:
	var best := 999.0
	for lg in logs:
		var a: Vector2 = lg["p0"]
		var b: Vector2 = lg["p1"]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	return best


func center_at(x: float) -> float:
	var f := (x + PAD) / RES
	var i := clampi(int(f), 0, center.size() - 2)
	return lerpf(center[i], center[i + 1], clampf(f - i, 0.0, 1.0))


func wscale_at(x: float) -> float:
	var f := (x + PAD) / RES
	var i := clampi(int(f), 0, wscale.size() - 2)
	return lerpf(wscale[i], wscale[i + 1], clampf(f - i, 0.0, 1.0))


## River coordinates -> display coordinates (bends + width), x unchanged.
func warp_y(x: float, y: float) -> float:
	var mid := (WATER_TOP + WATER_BOT) * 0.5
	var half := (WATER_BOT - WATER_TOP) * 0.5
	var c := center_at(x)
	var ws := wscale_at(x)
	var top := c + mid - half * ws
	var bot := c + mid + half * ws
	if y <= WATER_TOP:
		return y + (top - WATER_TOP)
	if y >= WATER_BOT:
		return y + (bot - WATER_BOT)
	return lerpf(top, bot, (y - WATER_TOP) / (WATER_BOT - WATER_TOP))


func unwarp_y(x: float, dy: float) -> float:
	var mid := (WATER_TOP + WATER_BOT) * 0.5
	var half := (WATER_BOT - WATER_TOP) * 0.5
	var c := center_at(x)
	var ws := wscale_at(x)
	var top := c + mid - half * ws
	var bot := c + mid + half * ws
	if dy <= top:
		return dy - (top - WATER_TOP)
	if dy >= bot:
		return dy - (bot - WATER_BOT)
	return lerpf(WATER_TOP, WATER_BOT, (dy - top) / (bot - top))


func add_rock(p: Vector2, r: float, hidden := false) -> void:
	var rock := {"p": p, "r": r, "hidden": hidden}
	rocks.append(rock)
	var b := int(floor(p.x / 64.0))
	for k in [b - 1, b]:
		if not buckets.has(k):
			buckets[k] = []
		buckets[k].append(rock)


var flow := 1.0      # today's gauge: >1 high water, <1 low and clear
var stain := 0.0     # off-color water after rain


func current_at(p: Vector2, time: float) -> Vector2:
	if p.y < WATER_TOP or p.y > WATER_BOT:
		return Vector2.ZERO
	var i := _i(p.x)
	var u := (p.y - WATER_TOP) / (WATER_BOT - WATER_TOP)
	var w := wid[i]
	var b := base[i]
	var s := MAXS * flow * spd[i] * (b + (1.0 - b) * exp(-pow((u - 0.56) / w, 2.0)))
	s *= 0.4 + 0.6 * smoothstep(0.0, 0.1, u)
	s *= 0.4 + 0.6 * (1.0 - smoothstep(0.88, 1.0, u))
	s *= 0.9 + 0.1 * sin(p.x * 0.03 + time * 0.8 + u * 5.0)
	var bk := int(floor(p.x / 64.0))
	if buckets.has(bk):
		for r in buckets[bk]:
			var rp: Vector2 = r["p"]
			var rr: float = r["r"]
			var dx := p.x - rp.x
			var dy := p.y - rp.y
			if dx > -rr and dx < 50.0 and absf(dy) < rr + 5.0:
				var k := (1.0 - clampf(dx / 50.0, 0.0, 1.0)) * (1.0 - absf(dy) / (rr + 5.0))
				s *= 1.0 - 0.85 * k
	return Vector2(s, 0.0)


## Bakes the water colors (2 world units per pixel) for drawing through the iso transform.
func bake() -> ImageTexture:
	var wpx := int((length + PAD * 2.0) / 2.0)
	var hpx := int((WATER_BOT - WATER_TOP) / 2.0)
	var img := Image.create(wpx, hpx, false, Image.FORMAT_RGB8)
	var shallow := Color(0.36, 0.36, 0.50)
	var deep := Color(0.10, 0.12, 0.27)
	var tint := Color(0, 0, 0)
	match env:
		"catskill": tint = Color(0.03, 0.01, -0.02)
		"madison": tint = Color(-0.02, 0.03, 0.03)
		"deschutes": tint = Color(-0.03, 0.04, 0.0)
	for px in wpx:
		var wx := px * 2.0 - PAD
		var i := _i(wx)
		var d := depth[i]
		var t: String = TYPES[tidx[i]]
		for py in hpx:
			var u := (py + 0.5) / hpx
			var dd := d * exp(-pow((u - 0.56) / 0.30, 2.0))
			var c := shallow.lerp(deep, clampf(dd * 1.15, 0.0, 1.0))
			if t == "glassy":
				c = c.lerp(Color(0.78, 0.56, 0.70), 0.22 * (1.0 - u * 0.6))
			elif t == "riffle":
				c = c.lerp(Color(0.46, 0.50, 0.58), 0.25)
				if u > 0.84:
					c = c.lerp(Color(0.52, 0.46, 0.42), (u - 0.84) * 3.0)  # gravel bar showing through
			elif t == "pocket":
				c = c.lerp(Color(0.40, 0.42, 0.52), 0.15)
			c += tint
			c = c.lerp(Color(0.42, 0.36, 0.26), stain * (0.35 + 0.3 * clampf(dd, 0.0, 1.0)))
			c = c.lerp(Color(0.85, 0.55, 0.66), (1.0 - u) * (1.0 - u) * 0.18)
			var n := Paint.h1(px * 13.1 + py * 7.7) - 0.5
			c = Color(c.r + n * 0.025, c.g + n * 0.025, c.b + n * 0.025)
			img.set_pixel(px, py, c)
	return ImageTexture.create_from_image(img)
