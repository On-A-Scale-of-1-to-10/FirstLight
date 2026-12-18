class_name KnotGame
extends RefCounted
## A slow, close-up knot. The line is drawn like an instruction diagram come to
## life: you steady the tag end and push it through the hook eye, twist the
## wraps, pass the tag through loops as they ease open, wet the knot, cinch it
## down without letting it bite, and trim the tag. A well-tied knot holds better
## when a big fish leans on it.
##
## Knots: improved clinch (fly to tippet), non-slip loop (streamers), double
## surgeon's (fresh tippet onto the leader).

const W := 480.0
const H := 270.0
const TIPPET := Color(0.86, 0.92, 0.98)
const LEADER := Color(0.90, 0.84, 0.58)
const GOOD := Color(0.55, 0.92, 0.62)

## Hook eye inside each fly sprite (pixels), from the sprite generator's geometry.
const EYES := {"adams": [37.4, 19.8], "bwo_dry": [33.9, 19.8], "sulphur_dry": [35.9, 19.8], "red_quill": [37.4, 19.8],
	"pmd_dry": [35.9, 19.8], "ehc": [35.9, 19.8], "stimi": [39.4, 19.8], "chubby": [40.4, 19.8], "gnat": [33.9, 19.8],
	"pt": [34.9, 16.8], "hares_ear": [37.4, 16.8], "frenchie": [35.9, 16.8], "rockworm": [37.4, 16.8],
	"golden_n": [39.4, 16.8], "rubberlegs": [40.4, 16.8], "zebra": [33.9, 16.8], "bugger": [42.9, 16.8],
	"sculpin_f": [42.9, 16.8], "cray_f": [42.9, 16.8]}

const KNOTS := {
	"clinch": {"name": "IMPROVED CLINCH KNOT", "use": "FLY TO TIPPET. THE OLD STANDBY.", "stages": [
		{"k": "aim", "id": "thread", "t": "THREAD THE EYE", "how": "MOUSE OR ARROWS TO STEADY THE TAG.  SPACE TO PUSH IT THROUGH."},
		{"k": "twist", "id": "wraps", "t": "TWIST FIVE TURNS", "how": "LEFT, RIGHT, LEFT, RIGHT... ROLL THE FLY.  SPACE WHEN THAT'S ENOUGH.", "ok": [5, 6]},
		{"k": "time", "id": "small", "t": "BACK THROUGH THE LITTLE LOOP", "how": "THE LOOP BY THE EYE EASES OPEN AND SHUT.  SPACE WHEN IT'S OPEN."},
		{"k": "time", "id": "big", "t": "THROUGH THE BIG LOOP", "how": "THE 'IMPROVED' PART.  SPACE WHEN IT OPENS."},
		{"k": "wet", "id": "wet", "t": "WET IT", "how": "E TO WET THE KNOT.  DRY LINE BURNS WHEN IT CINCHES.  (SPACE TO SKIP)"},
		{"k": "cinch", "id": "seat", "t": "CINCH IT DOWN", "how": "HOLD SPACE TO PULL, SLOW AND EVEN.  EASE OFF IF IT BITES."},
		{"k": "trim", "id": "trim", "t": "TRIM THE TAG", "how": "SPACE TO SNIP.  CLOSE, BUT NOT INTO THE KNOT."},
	]},
	"loop": {"name": "NON-SLIP LOOP KNOT", "use": "A LITTLE OPEN LOOP SO THE STREAMER SWIMS FREE.", "stages": [
		{"k": "hold", "id": "over", "t": "TIE A LOOSE OVERHAND", "how": "HOLD SPACE TO FORM IT IN THE LINE."},
		{"k": "aim", "id": "thread", "t": "THREAD THE EYE", "how": "MOUSE OR ARROWS TO STEADY THE TAG.  SPACE TO PUSH IT THROUGH."},
		{"k": "time", "id": "back1", "t": "BACK THROUGH THE OVERHAND", "how": "THE SAME WAY IT CAME OUT.  SPACE WHEN IT'S OPEN."},
		{"k": "twist", "id": "wraps", "t": "FOUR TURNS", "how": "LEFT, RIGHT... WRAP THE TAG AROUND THE LINE.  SPACE WHEN DONE.", "ok": [4, 5]},
		{"k": "time", "id": "back2", "t": "BACK INTO THE OVERHAND", "how": "THIS TIME FROM THE OTHER SIDE.  SPACE WHEN IT'S OPEN."},
		{"k": "wet", "id": "wet", "t": "WET IT", "how": "E TO WET THE KNOT.  (SPACE TO SKIP)"},
		{"k": "cinch", "id": "seat", "t": "CINCH IT DOWN", "how": "HOLD SPACE.  LEAVE THE LOOP OPEN.  EASE OFF IF IT BITES."},
		{"k": "trim", "id": "trim", "t": "TRIM THE TAG", "how": "SPACE TO SNIP."},
	]},
	"surgeon": {"name": "DOUBLE SURGEON'S KNOT", "use": "FRESH TIPPET ONTO THE END OF THE LEADER.", "stages": [
		{"k": "aim", "id": "thread", "t": "LAY THEM SIDE BY SIDE", "how": "BRING THE NEW TIPPET'S END ALONG THE LEADER.  SPACE TO SET IT."},
		{"k": "hold", "id": "loopf", "t": "MAKE A LOOP WITH BOTH", "how": "HOLD SPACE TO FORM THE LOOP."},
		{"k": "time", "id": "pass1", "t": "THROUGH THE LOOP: ONCE", "how": "SPACE WHEN THE LOOP IS OPEN."},
		{"k": "time", "id": "pass2", "t": "THROUGH THE LOOP: TWICE", "how": "THAT'S WHAT MAKES IT A DOUBLE.  SPACE WHEN IT'S OPEN."},
		{"k": "wet", "id": "wet", "t": "WET IT", "how": "E TO WET THE KNOT.  (SPACE TO SKIP)"},
		{"k": "cinch", "id": "seat", "t": "PULL ALL FOUR ENDS", "how": "HOLD SPACE TO PULL.  EASE OFF IF IT BITES."},
		{"k": "trim", "id": "trim", "t": "TRIM THE LEADER TAG", "how": "SPACE TO SNIP."},
		{"k": "trim", "id": "trim2", "t": "TRIM THE TIPPET TAG", "how": "SPACE TO SNIP."},
	]},
}

const SIGN_OFFS := ["GIVE IT A TUG. IT HOLDS.", "NEAT. THE WAY YOU WERE SHOWN.", "GOOD ENOUGH FOR A BIG ONE.",
	"SNUG. NO PIGTAIL.", "THE TAG SITS CLEAN."]

var kind := "clinch"
var fly_id := ""
var stages: Array = []
var si := 0
var st_t := 0.0
var t := 0.0
var scores: Array = []
var vis := {}              # stage id -> 0..1 progress of what's been done
var anim := -1.0           # >= 0 while a success is playing out
var anim_score := 0.0
var msg := ""
var msg_t := 0.0
var calm := 0.6
var finished := false
var quality := 0.0
var result := ""

var aim := Vector2.ZERO
var tip := Vector2.ZERO
var misses := 0
var half_turns := 0
var last_dir := 0
var wrap_vis := 0.0
var wet := false
var tension := 0.0
var overs := 0
var snip_d := 0.0
var cut_pieces: Array = []
var drops: Array = []
var rng := RandomNumberGenerator.new()


func _init(k: String, fly := "", steadiness := 0.6) -> void:
	kind = k
	fly_id = fly
	calm = steadiness
	stages = KNOTS[kind]["stages"]
	rng.randomize()
	_enter()


## Test fixture: jump to stage n as if the earlier stages were tied well.
func debug_skip(n: int) -> void:
	for i in mini(n, stages.size()):
		var s: Dictionary = stages[i]
		match s["k"]:
			"twist":
				half_turns = int(s["ok"][0]) * 2
				wrap_vis = half_turns / 2.0
				vis["wraps"] = wrap_vis
			"wet":
				wet = true
			"trim":
				vis[s["id"]] = 1.0
				vis[s["id"] + "_d"] = 3.0
			_:
				vis[s["id"]] = 1.0
		scores.append(1.0)
	si = mini(n, stages.size() - 1)
	_enter()


func knot_name() -> String:
	return KNOTS[kind]["name"]


func stage() -> Dictionary:
	return stages[mini(si, stages.size() - 1)]


func _eye() -> Vector2:
	return Vector2(150, 128) if kind != "surgeon" else Vector2(240, 128)


func _target() -> Vector2:
	if kind == "surgeon":
		return Vector2(176, 131)
	return _eye()


func _enter() -> void:
	st_t = 0.0
	misses = 0
	var s := stage()
	match s["k"]:
		"aim":
			aim = _target() + Vector2(60, 34)
			tip = aim
		"twist":
			half_turns = 0
			last_dir = 0
		"cinch":
			tension = 0.0
			overs = 0
		"trim":
			snip_d = 34.0


# =================================================================== update
## Returns "" while tying, "done" when finished and acknowledged, "cancel" or "quick".
func update(delta: float, mouse: Vector2, use_mouse: bool, s: Synth) -> String:
	t += delta
	st_t += delta
	msg_t = maxf(0.0, msg_t - delta)
	for d in drops:
		d["t"] += delta
	drops = drops.filter(func(d): return d["t"] < 1.2)
	for c in cut_pieces:
		c["t"] += delta
	cut_pieces = cut_pieces.filter(func(c): return c["t"] < 1.5)
	if Input.is_action_just_pressed("back"):
		return "cancel"
	if finished:
		if Input.is_action_just_pressed("act") and st_t > 0.6:
			return "done"
		return ""
	if Input.is_action_just_pressed("rig_next"):
		quality = 0.7
		return "quick"
	var st := stage()
	if anim >= 0.0:
		anim = minf(1.0, anim + delta / (1.1 if st["k"] != "trim" else 0.4))
		vis[st["id"]] = _smooth(anim)
		if anim >= 1.0:
			anim = -1.0
			if anim_score >= 0.0:
				scores.append(anim_score)
			_next(s)
		return ""
	var press := Input.is_action_just_pressed("act") and st_t > 0.35
	match st["k"]:
		"aim":
			var wob := (4.6 if kind != "surgeon" else 6.0) * (1.35 - clampf(calm, 0.3, 1.0))
			var n := Vector2(sin(t * 1.7) + 0.6 * sin(t * 3.9 + 1.0), cos(t * 1.3) + 0.5 * sin(t * 4.7)) * wob * 0.6
			if use_mouse:
				aim = aim.lerp(mouse, minf(1.0, delta * 5.0))
			var mv := Vector2(Input.get_axis("left", "right"), Input.get_axis("up", "down"))
			aim += mv * delta * 32.0
			tip = aim + n
			if press:
				var tol := 3.2 if kind != "surgeon" else 7.0
				if tip.distance_to(_target()) <= tol:
					_succeed(clampf(1.0 - misses * 0.15, 0.4, 1.0), s)
				else:
					misses += 1
					_say("BUMPED IT. STEADY..." if kind != "surgeon" else "NOT QUITE ALONGSIDE.")
					aim += (tip - _target()).normalized() * 6.0 + Vector2(4, 3)
					if s:
						s.tick()
		"twist":
			var dir := 0
			if Input.is_action_just_pressed("left"):
				dir = -1
			elif Input.is_action_just_pressed("right"):
				dir = 1
			if dir != 0 and dir != last_dir:
				half_turns += 1
				last_dir = dir
				if s:
					s.plip(0.12)
			wrap_vis = move_toward(wrap_vis, half_turns / 2.0, delta * 1.6)
			vis["wraps"] = wrap_vis
			if press and half_turns >= 4 and absf(wrap_vis - half_turns / 2.0) < 0.05:
				var n := half_turns / 2
				var ok: Array = st["ok"]
				var sc := 1.0 if n >= ok[0] and n <= ok[1] else (0.7 if absf(n - ok[0]) <= 1 or absf(n - ok[1]) <= 1 else 0.45)
				_say("%d TURNS. " % n + ("JUST RIGHT." if sc >= 1.0 else ("A LITTLE FEW. IT MAY SLIP." if n < ok[0] else "A LOT OF TURNS. IT'LL BUNCH UP.")))
				scores.append(sc)
				_next(s)
		"time":
			var o := _openness()
			if press:
				if o > 0.68:
					_succeed(clampf(1.0 - misses * 0.2, 0.4, 1.0), s)
				else:
					misses += 1
					_say("IT CLOSED ON YOU. WAIT FOR IT.")
					if s:
						s.tick()
		"hold":
			if Input.is_action_pressed("act") and st_t > 0.3:
				vis[st["id"]] = minf(1.0, float(vis.get(st["id"], 0.0)) + delta * 0.45)
				if vis[st["id"]] >= 1.0:
					_next(s)
		"wet":
			if Input.is_action_just_pressed("sip"):
				wet = true
				for i in 8:
					drops.append({"x": rng.randf_range(-14, 14), "t": -i * 0.05})
				if s:
					s.plip(0.35)
				_say("A LITTLE SPIT. OLDEST TRICK THERE IS.")
				vis["wet"] = 1.0
				_next(s)
			elif press:
				_say("DRY IT IS.")
				_next(s)
		"cinch":
			if Input.is_action_pressed("act") and st_t > 0.3:
				# a wet knot slides; a dry one grabs and heats up
				var tgt := (0.7 if wet else 1.18) + 0.08 * sin(t * 2.3)
				tension += (tgt - tension) * delta * 1.1
				vis["seat"] = minf(1.0, float(vis.get("seat", 0.0)) + delta * (0.15 if wet else 0.11))
			else:
				tension = maxf(0.0, tension - delta * 1.1)
			if tension > 1.0:
				overs += 1
				tension = 0.45
				_say("IT BIT INTO ITSELF. EASE UP.")
				if s:
					s.tick()
			if float(vis.get("seat", 0.0)) >= 1.0:
				var sc := clampf(1.0 - overs * 0.22 - (0.0 if wet else 0.18), 0.2, 1.0)
				_say("SEATED." + ("" if wet else " A LITTLE CURLY FROM THE HEAT."))
				scores.append(sc)
				scores.append(sc)   # the cinch counts double: it's where knots fail
				if s:
					s.whoosh(0.05, 0.4)
				_next(s)
		"trim":
			snip_d = maxf(0.0, snip_d - delta * 9.0)
			if press or snip_d <= 0.0:
				var sc := 1.0
				var line := "CLEAN TRIM."
				if snip_d < 1.6:
					sc = 0.5
					line = "NICKED THE KNOT. IT'LL PROBABLY HOLD."
				elif snip_d > 5.0:
					sc = clampf(1.0 - (snip_d - 5.0) / 30.0, 0.7, 1.0)
					line = "A LONG TAG. IT'LL CATCH A LITTLE WEED."
				_say(line)
				cut_pieces.append({"id": st["id"], "d": snip_d, "t": 0.0})
				if s:
					s.tick()
				vis[st["id"] + "_d"] = snip_d
				_succeed(sc, s)
	return ""


func _openness() -> float:
	var rate := 1.25 + 0.15 * si
	return 0.5 + 0.5 * sin(st_t * rate - 1.3)


func _succeed(score: float, s: Synth) -> void:
	anim = 0.0
	anim_score = score
	if s:
		s.tick()


func _next(_s: Synth) -> void:
	si += 1
	if si >= stages.size():
		_finish()
		return
	_enter()


func _finish() -> void:
	finished = true
	st_t = 0.0
	var tot := 0.0
	for v: float in scores:
		tot += v
	quality = tot / maxf(1.0, scores.size())
	if quality > 0.85:
		result = SIGN_OFFS[rng.randi() % SIGN_OFFS.size()]
	elif quality > 0.6:
		result = "IT'LL DO."
	else:
		result = "A LITTLE SLOPPY. IT MIGHT GIVE ON A BIG ONE."


func _say(text: String) -> void:
	msg = text
	msg_t = 2.6


func _smooth(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func v(id: String) -> float:
	return float(vis.get(id, 0.0))


# ================================================================== drawing
func draw(ci: CanvasItem, sky_glow: float) -> void:
	_backdrop(ci, sky_glow)
	match kind:
		"clinch": _draw_clinch(ci)
		"loop": _draw_loop(ci)
		"surgeon": _draw_surgeon(ci)
	for d in drops:
		var dt: float = d["t"]
		if dt > 0.0:
			var c := _knot_center() + Vector2(d["x"], -40.0 + dt * 70.0)
			ci.draw_rect(Rect2(c.floor(), Vector2(1, 2)), Color(0.75, 0.85, 1.0, 0.8 * (1.0 - dt / 1.2)))
	_ui(ci)


func _knot_center() -> Vector2:
	match kind:
		"loop": return _eye() + Vector2(70, 0)
		"surgeon": return _eye()
	return _eye() + Vector2(30, 0)


func _backdrop(ci: CanvasItem, glow: float) -> void:
	var top := Color(0.06, 0.05, 0.10).lerp(Color(0.16, 0.12, 0.20), glow)
	var bot := Color(0.10, 0.07, 0.12).lerp(Color(0.30, 0.22, 0.24), glow)
	for y in range(0, int(H), 6):
		ci.draw_rect(Rect2(0, y, W, 6), top.lerp(bot, y / H))
	# out-of-focus river light behind your hands
	for i in 16:
		var p := Vector2(fposmod(Paint.h1(i * 2.1) * W + sin(t * 0.07 + i) * 12.0, W), 40.0 + Paint.h1(i * 5.3) * 190.0)
		var r := 8.0 + Paint.h1(i * 1.7) * 22.0
		var c := [Color(1.0, 0.7, 0.6), Color(1.0, 0.85, 0.55), Color(0.7, 0.6, 0.9)][i % 3] as Color
		var a := (0.035 + 0.03 * sin(t * 0.4 + i)) * (0.6 + glow)
		ci.draw_circle(p, r, Color(c.r, c.g, c.b, a))
		ci.draw_circle(p, r * 0.7, Color(c.r, c.g, c.b, a * 0.8))


func _rope(ci: CanvasItem, pts: PackedVector2Array, col: Color, w := 2.0) -> void:
	if pts.size() < 2:
		return
	ci.draw_polyline(pts, col.darkened(0.6), w + 1.0)
	ci.draw_polyline(pts, col, w)
	if wet:
		var hl := PackedVector2Array()
		for p in pts:
			hl.append(p + Vector2(0, -0.6))
		ci.draw_polyline(hl, Color(1, 1, 1, 0.35), 1.0)


func _bez(a: Vector2, b: Vector2, c: Vector2, d: Vector2, n := 16) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var k := i / float(n)
		var u := 1.0 - k
		out.append(a * u * u * u + b * 3.0 * u * u * k + c * 3.0 * u * k * k + d * k * k * k)
	return out


func _cat(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var out := a.duplicate()
	for i in b.size():
		if i == 0 and out.size() > 0 and out[out.size() - 1].distance_to(b[0]) < 0.01:
			continue
		out.append(b[i])
	return out


## The first fraction k of a polyline, by length.
func _part(pts: PackedVector2Array, k: float) -> PackedVector2Array:
	if k >= 1.0 or pts.size() < 2:
		return pts
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	var want := total * maxf(0.0, k)
	var out := PackedVector2Array([pts[0]])
	var acc := 0.0
	for i in range(1, pts.size()):
		var seg := pts[i - 1].distance_to(pts[i])
		if acc + seg >= want:
			out.append(pts[i - 1].lerp(pts[i], (want - acc) / maxf(seg, 0.001)))
			return out
		acc += seg
		out.append(pts[i])
	return out


## Trim a polyline's end by `d` pixels of length.
func _trim_end(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	return _part(pts, (total - d) / maxf(total, 0.001))


func _squash(pts: PackedVector2Array, c: Vector2, sx: float, sy: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + Vector2((p.x - c.x) * sx, (p.y - c.y) * sy))
	return out


## Wraps of a tag around a straight line at height y, from x0 going right.
## Returns [back segments, front segments, end point].
func _helix(x0: float, y: float, turns: float, sp: float, amp: float) -> Array:
	var back: Array = []
	var front: Array = []
	var cur := PackedVector2Array()
	var cur_front := true
	var n := int(ceil(turns * 14.0))
	var endp := Vector2(x0, y + amp)
	for i in n + 1:
		var th := minf(turns, i / 14.0) * TAU
		var p := Vector2(x0 + th / TAU * sp, y + amp * cos(th))
		var f := sin(th) >= 0.0
		if i == 0:
			cur_front = f
		if f != cur_front:
			cur.append(p)
			(front if cur_front else back).append(cur)
			cur = PackedVector2Array([p])
			cur_front = f
		else:
			cur.append(p)
		endp = p
	if cur.size() > 1:
		(front if cur_front else back).append(cur)
	return [back, front, endp]


func _loop_cue(ci: CanvasItem, c: Vector2, r: float) -> void:
	var o := _openness()
	var col := GOOD if o > 0.68 else Color(1, 0.92, 0.8)
	var rr := r * (0.5 + 0.5 * o)
	ci.draw_arc(c, rr, 0, TAU, 28, Color(col.r, col.g, col.b, 0.45 + 0.45 * o), 1.0)
	if o > 0.68:
		ci.draw_circle(c, rr * 0.6, Color(GOOD.r, GOOD.g, GOOD.b, 0.12))


## A faint dotted path from the trembling tag end to where it needs to go.
func _aim_cue(ci: CanvasItem) -> void:
	var tg := _target()
	var close := tip.distance_to(tg) <= (3.2 if kind != "surgeon" else 7.0)
	var col := GOOD if close else Color(1, 0.94, 0.85)
	var n := int(tip.distance_to(tg) / 5.0)
	for i in n:
		var k := (i + fmod(t * 1.5, 1.0)) / maxf(1.0, n)
		ci.draw_rect(Rect2(tip.lerp(tg, k).floor(), Vector2(1, 1)), Color(col.r, col.g, col.b, 0.35))
	var pulse := 0.5 + 0.5 * sin(t * 3.0)
	ci.draw_arc(tg, 6.0 + pulse * 2.0, 0, TAU, 24, Color(col.r, col.g, col.b, 0.35 + 0.35 * (1.0 if close else pulse)), 1.0)


func _fly(ci: CanvasItem, eye: Vector2) -> void:
	if fly_id == "" or not EYES.has(fly_id):
		ci.draw_arc(eye, 3.5, 0, TAU, 16, Color(0.6, 0.6, 0.65), 1.5)
		return
	var e: Array = EYES[fly_id]
	var tex := Bugs.tex("fly_" + fly_id)
	if tex == null:
		return
	var sc := 3.0
	ci.draw_set_transform(eye - Vector2(e[0], e[1]) * sc, 0.0, Vector2(sc, sc))
	ci.draw_texture(tex, Vector2.ZERO)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	ci.draw_arc(eye, 3.2, 0, TAU, 16, Color(0.75, 0.75, 0.80), 1.0)


# ------------------------------------------------------------------ clinch
func _draw_clinch(ci: CanvasItem) -> void:
	var e := _eye()
	var st: Dictionary = stage()
	var seat := v("seat")
	_fly(ci, e)
	var thread := v("thread")
	if si == 0 and anim < 0.0:
		# the tag end hangs in the air, trembling a little
		_rope(ci, _bez(Vector2(W + 4, e.y + 40), Vector2(e.x + 160, e.y + 40), tip + Vector2(50, 10), tip), TIPPET)
		ci.draw_circle(tip, 1.2, TIPPET)
		_aim_cue(ci)
		return
	if si == 0:
		# pushing through, then the tag swings back along the line
		var k := thread
		var before := _bez(Vector2(W + 4, e.y + 40), Vector2(e.x + 160, e.y + 40), e + Vector2(50, 10), e)
		var after := PackedVector2Array([Vector2(W + 4, e.y), e])
		var line := PackedVector2Array()
		for i in before.size():
			line.append(before[i].lerp(after[0].lerp(after[1], i / float(before.size() - 1)), _smooth(clampf(k * 1.6, 0.0, 1.0))))
		_rope(ci, line, TIPPET)
		var curl := _bez(e, e + Vector2(-10, 2), e + Vector2(-10, 13), e + Vector2(4, 14))
		var tail := PackedVector2Array([e + Vector2(4, 14), e + Vector2(150, 14)])
		_rope(ci, _part(_cat(curl, tail), clampf(k * 1.2, 0.05, 1.0)), TIPPET)
		return
	# threaded: the standing line, the curl, the wraps, the loops
	var sx := lerpf(1.0, 0.42, seat)
	var sy := lerpf(1.0, 0.55, seat)
	var x0 := e.x + 26.0
	var turns := v("wraps") if st["k"] == "twist" or si > 1 else 0.0
	if si > 1:
		turns = half_turns / 2.0
	var sp := 9.0
	var amp := 7.0
	var hx: Array = _helix(x0, e.y, turns, sp, amp)
	var curl := _bez(e, e + Vector2(-10, 2), e + Vector2(-10, 13), e + Vector2(4, 13))
	var lead := _bez(e + Vector2(4, 13), e + Vector2(14, 13), Vector2(x0 - 8, e.y + amp + 1), Vector2(x0, e.y + amp))
	var h1: Vector2 = hx[2]
	var small_c := e + Vector2(13, 6)
	var big_c := Vector2((e.x + 30 + h1.x) * 0.5, e.y - 13)
	# the tag beyond the wraps, depending on how far along we are
	var free := PackedVector2Array([h1, h1 + Vector2(40, 4)])
	var arc := _bez(h1, h1 + Vector2(16, -24), Vector2(e.x + 34, e.y - 26), small_c + Vector2(0, -2))
	var poke := _bez(small_c + Vector2(0, -2), small_c + Vector2(1, 4), small_c + Vector2(2, 10), small_c + Vector2(2, 16))
	var through := _bez(small_c + Vector2(2, 16), small_c + Vector2(14, 22), big_c + Vector2(-6, 6), big_c)
	var out := _bez(big_c, big_c + Vector2(6, -8), big_c + Vector2(20, -20), big_c + Vector2(34, -30))
	var small := v("small")
	var big := v("big")
	var tag := PackedVector2Array()
	var free_end := PackedVector2Array()
	var base := _cat(arc, poke)
	if small <= 0.0 and st["id"] != "small":
		tag = free
	elif small < 1.0:
		tag = _part(base, lerpf(0.35, 1.0, small))
	elif big <= 0.0:
		tag = _cat(base, _part(through, 0.3))
	elif big < 1.0:
		tag = _cat(base, _part(_cat(through, out), lerpf(0.2, 1.0, big)))
	else:
		tag = _cat(base, through)
		free_end = out
	# cinching pulls everything toward the eye
	var c := e
	var standing := PackedVector2Array([Vector2(W + 4, e.y), e])
	var back_segs: Array = []
	var front_segs: Array = []
	for seg: PackedVector2Array in hx[0]:
		back_segs.append(_squash(seg, c, sx, sy))
	for seg: PackedVector2Array in hx[1]:
		front_segs.append(_squash(seg, c, sx, sy))
	var curl_s := _squash(_cat(curl, lead), c, sx, sy)
	var tag_s := _squash(tag, c, sx, sy)
	var end_s := _squash(free_end, c, sx, sy)
	if v("trim") > 0.0 and end_s.size() > 1:
		end_s = _upto(end_s, float(vis.get("trim_d", 4.0)))
	var warm := clampf(tension - 0.6, 0.0, 1.0) * (0.0 if wet else 1.0)
	var col := TIPPET.lerp(Color(1.0, 0.6, 0.45), warm * 0.6)
	for seg: PackedVector2Array in back_segs:
		_rope(ci, seg, col.darkened(0.35), 1.6)
	_rope(ci, standing, TIPPET)
	_rope(ci, curl_s, col)
	for seg: PackedVector2Array in front_segs:
		_rope(ci, seg, col)
	_rope(ci, tag_s, col)
	_rope(ci, end_s, col)
	if st["k"] == "time" and anim < 0.0:
		_loop_cue(ci, small_c if st["id"] == "small" else big_c, 9.0 if st["id"] == "small" else 13.0)
	if st["k"] == "twist":
		_twist_cue(ci, Vector2(h1.x + 18, e.y))
	if st["k"] == "trim" and anim < 0.0:
		_snip_cue(ci, end_s)
	_cut_draw(ci, end_s)


func _len(pts: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	return total


## The first d pixels of a polyline.
func _upto(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	return _part(pts, d / maxf(_len(pts), 0.001))


func _snip_cue(ci: CanvasItem, free_end: PackedVector2Array) -> void:
	if free_end.size() < 2:
		return
	var at := _upto(free_end, snip_d)
	var p := at[at.size() - 1]
	var good := snip_d >= 1.6 and snip_d <= 5.0
	var c := GOOD if good else Color(1, 0.9, 0.8)
	ci.draw_line(p + Vector2(-4, -6), p + Vector2(4, 6), c, 1.0)
	ci.draw_line(p + Vector2(4, -6), p + Vector2(-4, 6), c, 1.0)


func _cut_draw(ci: CanvasItem, free_end: PackedVector2Array) -> void:
	if free_end.size() < 2:
		return
	var anchor := free_end[free_end.size() - 1]
	for cp in cut_pieces:
		var k: float = cp["t"] / 1.5
		var p := anchor + Vector2(k * 10.0, k * k * 120.0)
		ci.draw_line(p, p + Vector2(12, -10 + k * 10), Color(TIPPET.r, TIPPET.g, TIPPET.b, 1.0 - k), 1.0)


func _twist_cue(ci: CanvasItem, c: Vector2) -> void:
	var a := t * 2.0
	ci.draw_arc(c, 9, a, a + PI * 1.3, 18, Color(1, 0.92, 0.8, 0.35), 1.0)
	var tipp := c + Vector2.from_angle(a + PI * 1.3) * 9.0
	ci.draw_line(tipp, tipp + Vector2.from_angle(a + PI * 1.3 - 2.3) * 4.0, Color(1, 0.92, 0.8, 0.35))
	PixelFont.draw(ci, c + Vector2(14, -3), "%d" % (half_turns / 2), Color(1, 0.95, 0.85, 0.8), 2)


# --------------------------------------------------------------- loop knot
func _draw_loop(ci: CanvasItem) -> void:
	var e := _eye()
	var st: Dictionary = stage()
	var seat := v("seat")
	_fly(ci, e)
	var o := e + Vector2(lerpf(70.0, 46.0, seat), 0)
	var orad := lerpf(8.0, 2.6, seat) * maxf(0.15, v("over"))
	var standing := PackedVector2Array([Vector2(W + 4, e.y), o + Vector2(orad, 0)])
	var ov := PackedVector2Array()
	for i in 21:
		var a := -PI * 0.5 + i / 20.0 * TAU * 0.9
		ov.append(o + Vector2(cos(a) * orad, -orad + sin(a) * orad + orad))
	var warm := clampf(tension - 0.6, 0.0, 1.0) * (0.0 if wet else 1.0)
	var col := TIPPET.lerp(Color(1.0, 0.6, 0.45), warm * 0.6)
	if si == 0:
		_rope(ci, standing, TIPPET)
		_rope(ci, ov, TIPPET)
		_rope(ci, _bez(o, o + Vector2(-20, 10), e + Vector2(50, 40), e + Vector2(60, 34)), TIPPET)
		return
	if si == 1 and anim < 0.0:
		_rope(ci, standing, TIPPET)
		_rope(ci, ov, TIPPET)
		_rope(ci, _bez(o + Vector2(-orad, 0), o + Vector2(-24, 6), tip + Vector2(30, 6), tip), TIPPET)
		ci.draw_circle(tip, 1.2, TIPPET)
		_aim_cue(ci)
		return
	# threaded: top line overhand -> eye, curl, back toward the overhand
	var top := PackedVector2Array([o + Vector2(-orad, 0), e])
	var curl := _bez(e, e + Vector2(-10, 2), e + Vector2(-10, 13), e + Vector2(6, 12))
	var back := _bez(e + Vector2(6, 12), e + Vector2(30, 12), o + Vector2(-14, 8), o + Vector2(0, 2))
	var thread := v("thread")
	if si == 1:
		_rope(ci, standing, TIPPET)
		_rope(ci, ov, TIPPET)
		_rope(ci, top, TIPPET)
		_rope(ci, _part(_cat(curl, back), clampf(thread, 0.05, 0.7)), TIPPET)
		return
	var b1 := v("back1")
	var through1 := _bez(o + Vector2(0, 2), o + Vector2(4, -4), o + Vector2(10, -6), Vector2(o.x + 14, e.y + 7))
	var x0 := o.x + 14.0
	var turns := v("wraps") if st["k"] == "twist" else (half_turns / 2.0 if si > 3 else 0.0)
	var sp := lerpf(9.0, 3.4, seat)
	var amp := lerpf(7.0, 3.6, seat)
	var hx: Array = _helix(x0, e.y, turns, sp, amp)
	var h1: Vector2 = hx[2]
	var b2 := v("back2")
	var ret := _bez(h1, h1 + Vector2(12, -22), o + Vector2(14, -22), o + Vector2(2, -2))
	var exitp := _bez(o + Vector2(2, -2), o + Vector2(-4, 6), o + Vector2(-8, 16), o + Vector2(-14, 26))
	var tag := PackedVector2Array()
	if si == 2:
		tag = _part(_cat(_cat(curl, back), through1), lerpf(0.75, 1.0, b1))
	var tail := PackedVector2Array()
	var free_end := PackedVector2Array()
	if si >= 3:
		tag = _cat(_cat(curl, back), through1)
		if si == 3:
			tail = PackedVector2Array([h1, h1 + Vector2(36, 6)])
		elif b2 <= 0.0:
			tail = _part(ret, 0.3)
		elif b2 < 1.0:
			tail = _part(_cat(ret, exitp), lerpf(0.2, 1.0, b2))
		else:
			tail = ret
			free_end = exitp
	var sx := lerpf(1.0, 0.75, seat)
	tail = _squash(tail, o, sx, lerpf(1.0, 0.6, seat))
	free_end = _squash(free_end, o, sx, lerpf(1.0, 0.6, seat))
	if v("trim") > 0.0 and free_end.size() > 1:
		free_end = _upto(free_end, float(vis.get("trim_d", 4.0)))
	for seg: PackedVector2Array in hx[0]:
		_rope(ci, _squash(seg, o, sx, 1.0), col.darkened(0.35), 1.6)
	_rope(ci, standing, TIPPET)
	_rope(ci, ov, col)
	_rope(ci, top, TIPPET)
	_rope(ci, tag, col)
	for seg: PackedVector2Array in hx[1]:
		_rope(ci, _squash(seg, o, sx, 1.0), col)
	_rope(ci, tail, col)
	_rope(ci, free_end, col)
	if st["k"] == "time" and anim < 0.0:
		_loop_cue(ci, o + Vector2(0, 0), 10.0)
	if st["k"] == "twist":
		_twist_cue(ci, Vector2(h1.x + 18, e.y))
	if st["k"] == "trim" and anim < 0.0:
		_snip_cue(ci, free_end)
	_cut_draw(ci, free_end)


# ---------------------------------------------------------- surgeon's knot
func _draw_surgeon(ci: CanvasItem) -> void:
	var c := _eye()
	var st: Dictionary = stage()
	var seat := v("seat")
	var half := lerpf(64.0, 12.0, seat)
	var leader := PackedVector2Array([Vector2(-4, c.y - 1), Vector2(c.x + half, c.y - 1)])
	var warm := clampf(tension - 0.6, 0.0, 1.0) * (0.0 if wet else 1.0)
	var tcol := TIPPET.lerp(Color(1.0, 0.6, 0.45), warm * 0.6)
	var lcol := LEADER.lerp(Color(1.0, 0.6, 0.45), warm * 0.6)
	if si == 0:
		_rope(ci, leader, LEADER)
		var tp := tip if anim < 0.0 else tip.lerp(_target(), _smooth(v("thread")))
		var tip_line := _bez(Vector2(W + 4, c.y + 30), Vector2(c.x + 140, c.y + 30), tp + Vector2(60, 10), tp)
		if anim >= 0.0:
			var flat := PackedVector2Array([Vector2(W + 4, c.y + 2), _target()])
			for i in tip_line.size():
				tip_line[i] = tip_line[i].lerp(flat[0].lerp(flat[1], i / float(tip_line.size() - 1)), _smooth(v("thread")))
		_rope(ci, tip_line, TIPPET)
		if anim < 0.0:
			ci.draw_circle(tip, 1.2, TIPPET)
			_aim_cue(ci)
		return
	var tippet := PackedVector2Array([Vector2(W + 4, c.y + 2), Vector2(c.x - half, c.y + 2)])
	var lf := v("loopf") * (1.0 - seat)
	var r := 13.0 * lf
	_rope(ci, leader, lcol)
	_rope(ci, tippet, tcol)
	if r > 0.5:
		var arc_l := PackedVector2Array()
		var arc_t := PackedVector2Array()
		for i in 25:
			var a := PI + i / 24.0 * TAU
			arc_l.append(c + Vector2(cos(a) * r, -r + sin(a) * r - 1))
			arc_t.append(c + Vector2(cos(a) * (r + 2), -r + sin(a) * (r + 2) + 1))
		_rope(ci, arc_t, tcol, 1.6)
		_rope(ci, arc_l, lcol, 1.6)
	# the passes: twists through the loop, which become the knot's barrel
	var passes := v("pass1") + v("pass2")
	for k in 2:
		var p := clampf(passes - k, 0.0, 1.0)
		if p <= 0.0:
			continue
		var off := (k - 0.5) * lerpf(10.0, 4.0, seat)
		var h := maxf(r, 4.0)
		var tw := _bez(c + Vector2(off - 6, 2), c + Vector2(off - 2, -h * 1.6), c + Vector2(off + 2, -h * 1.6), c + Vector2(off + 6, 2))
		_rope(ci, _part(tw, p), tcol, 1.6)
		_rope(ci, _part(_squash(tw, c + Vector2(off, 0), 0.9, 0.85), p), lcol, 1.4)
	# tags: the leader's out to the right, the tippet's out to the left
	var tag_a := _bez(Vector2(c.x + half, c.y - 1), Vector2(c.x + half + 8, c.y - 6), Vector2(c.x + half + 20, c.y - 14), Vector2(c.x + half + 30, c.y - 22))
	var tag_b := _bez(Vector2(c.x - half, c.y + 2), Vector2(c.x - half - 8, c.y + 7), Vector2(c.x - half - 20, c.y + 15), Vector2(c.x - half - 30, c.y + 23))
	if seat > 0.0:
		if v("trim") > 0.0:
			tag_a = _trim_end(tag_a, maxf(0.0, _len(tag_a) - float(vis.get("trim_d", 4.0))))
		if v("trim2") > 0.0:
			tag_b = _trim_end(tag_b, maxf(0.0, _len(tag_b) - float(vis.get("trim2_d", 4.0))))
		_rope(ci, _part(tag_a, minf(1.0, seat * 2.0)), lcol, 1.6)
		_rope(ci, _part(tag_b, minf(1.0, seat * 2.0)), tcol, 1.6)
		if seat > 0.5:
			Paint.ellipse(ci, c + Vector2(0, 0), half + 2, 3.5, Color(lcol.r, lcol.g, lcol.b, 0.25))
	if st["k"] == "time" and anim < 0.0:
		_loop_cue(ci, c + Vector2(0, -r), r + 3.0)
	if st["k"] == "trim" and anim < 0.0:
		var tg := tag_a if st["id"] == "trim" else tag_b
		var at := _part(tg, snip_d / maxf(_len(tg), 0.001))
		var p := at[at.size() - 1]
		var good := snip_d >= 1.6 and snip_d <= 5.0
		var cc := GOOD if good else Color(1, 0.9, 0.8)
		ci.draw_line(p + Vector2(-4, -6), p + Vector2(4, 6), cc, 1.0)
		ci.draw_line(p + Vector2(4, -6), p + Vector2(-4, 6), cc, 1.0)


# ---------------------------------------------------------------------- UI
func _ui(ci: CanvasItem) -> void:
	var cream := Color(1.0, 0.93, 0.84)
	var dim := Color(0.85, 0.78, 0.82, 0.75)
	PixelFont.draw(ci, Vector2(14, 12), KNOTS[kind]["name"], cream, 2)
	PixelFont.draw(ci, Vector2(14, 27), KNOTS[kind]["use"], dim, 1, false)
	# stage dots
	for i in stages.size():
		var c := Vector2(W - 16 - (stages.size() - 1 - i) * 9, 16)
		var col := GOOD if i < si or finished else (cream if i == si else Color(1, 1, 1, 0.2))
		ci.draw_circle(c, 2.5 if i == si and not finished else 2.0, col)
	var r := Rect2(70, 208, 340, 50)
	var p := Rect2(r.position, r.size)
	ci.draw_rect(p, Color(0.05, 0.04, 0.08, 0.78))
	ci.draw_rect(p, Color(1, 0.9, 0.8, 0.15), false, 1.0)
	if finished:
		PixelFont.draw(ci, r.position + Vector2(10, 8), "%s  -  %d%%" % [result, int(round(quality * 100.0))], cream)
		PixelFont.draw(ci, r.position + Vector2(10, 22), "SPACE - BACK TO THE WATER", GOOD, 1, false)
		return
	var st := stage()
	PixelFont.draw(ci, r.position + Vector2(10, 7), st["t"], cream)
	PixelFont.draw(ci, r.position + Vector2(10, 18), st["how"], dim, 1, false)
	if st["k"] == "cinch":
		var b := Rect2(r.position.x + 10, r.position.y + 30, 150, 5)
		ci.draw_rect(b, Color(0.2, 0.15, 0.25))
		ci.draw_rect(Rect2(b.position, Vector2(b.size.x * clampf(tension, 0.0, 1.0), b.size.y)), Color(0.85, 0.6, 0.4) if tension < 0.8 else Color(0.95, 0.4, 0.3))
		ci.draw_rect(Rect2(b.position.x + b.size.x * 0.8, b.position.y - 1, 1, 7), Color(0.95, 0.4, 0.3))
		PixelFont.draw(ci, Vector2(b.end.x + 8, b.position.y - 1), "SEATED %d%%" % int(v("seat") * 100.0), dim, 1, false)
	if msg_t > 0.0:
		PixelFont.draw(ci, r.position + Vector2(10, 39), msg, Color(GOOD.r, GOOD.g, GOOD.b, minf(1.0, msg_t)), 1, false)
	PixelFont.draw(ci, Vector2(14, H - 9), "TAB QUICK TIE    ESC LATER", Color(1, 1, 1, 0.3), 1, false)
