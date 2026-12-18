class_name FlyTying
extends RefCounted
## One fly at his vise, under the lamp, tied with your hands (the mouse):
##
##   WRAP   circle the mouse around the hook. One circle, one wrap, laid where
##          you're circling. Drift along the shank as you go. Circle too fast and
##          the thread breaks; the wrong way unwinds.
##   PLACE  drag a tail or wing out to the ghost's length and angle; let go.
##   DUB    scrub up and down the hanging thread to spin dubbing onto it.
##   STRIP  swipe down the hackle stem to strip the soft fibers off the base.
##   PULL   drag down to snug the whip finish.
##   CEMENT hold on the thread head for a drop. Too long and the eye fills.
##
## Your wraps build up on the hook; when it's done it settles into the fly.

const W := 480.0
const H := 270.0
const SC := 5.0
const EYE := Vector2(318, 120)
const SHANK := {20: 16, 18: 18, 16: 20, 14: 23, 12: 25, 10: 27, 8: 29, 6: 30, 4: 30}
const GOOD := Color(0.55, 0.92, 0.62)

const MATS := {
	"thread": {"c": [Color(0.13, 0.12, 0.12)], "r": 1.6},
	"dub": {"c": [], "r": 3.4, "fuzz": 1.0},
	"chenille": {"c": [], "r": 4.6, "fuzz": 0.6},
	"peacock": {"c": [Color(0.18, 0.32, 0.20), Color(0.35, 0.30, 0.12), Color(0.12, 0.24, 0.26)], "r": 3.2, "fuzz": 0.8},
	"pheasant": {"c": [Color(0.55, 0.30, 0.18), Color(0.42, 0.22, 0.12)], "r": 2.4},
	"wire": {"c": [Color(0.85, 0.55, 0.30)], "r": 0.0, "wire": true},
	"silver": {"c": [Color(0.85, 0.86, 0.90)], "r": 0.0, "wire": true},
	"lead": {"c": [Color(0.42, 0.42, 0.46)], "r": 2.2},
	"hackle": {"c": [Color(0.48, 0.30, 0.16), Color(0.62, 0.40, 0.22), Color(0.36, 0.22, 0.12)], "r": 1.4, "fibers": 14.0},
	"grizzly": {"c": [Color(0.12, 0.11, 0.12), Color(0.95, 0.94, 0.90), Color(0.55, 0.53, 0.52)], "r": 1.4, "fibers": 12.0},
	"wool": {"c": [Color(0.42, 0.38, 0.26), Color(0.30, 0.26, 0.18)], "r": 7.0, "fuzz": 1.4},
	"orange": {"c": [Color(0.92, 0.50, 0.20)], "r": 3.6, "fuzz": 0.8},
}

var fly: Dictionary
var hook := 14
var stages: Array = []
var si := 0
var st_t := 0.0
var t := 0.0
var scores: Array = []
var msg := ""
var msg_t := 0.0
var finished := false
var fin_t := 0.0
var quality := 0.0
var result := ""
var steady := 0.6
var rng := RandomNumberGenerator.new()
var g := {}
var layers: Array = []          # what's on the hook so far
var clamped := false

# shared per-stage state
var mouse := Vector2.ZERO
var lmb := false
var lmb_prev := false
var rmb_prev := false
var theta := 0.0
var theta_ok := false
var acc := 0.0
var omega := 0.0
var strain := 0.0
var snapped := false
var u_cur := 0.0
var laid: Array = []
var drag_from := Vector2.ZERO
var dragging := false
var amount := 0.0
var scrub_dir := 0
var scrub_y := 0.0
var strips := 0
var drop_r := 0.0
var bead_p := Vector2.ZERO


func _init(f: Dictionary, hook_size: int, calm := 0.6) -> void:
	fly = f
	hook = hook_size
	steady = calm
	rng.randomize()
	g = _geom()
	stages = _plan(f["kind"])
	_enter()


# ===================================================================== plan
func _plan(kind: String) -> Array:
	var p: Array = [{"k": "jaws", "t": "CLAMP THE HOOK", "how": "DRAG THE VISE LEVER DOWN."}]
	if kind == "midge":
		p.append({"k": "bead", "t": "SLIDE THE BEAD ON", "how": "DRAG THE BEAD ONTO THE HOOK POINT."})
	p.append(_wrap("base", "THREAD BASE", "TOUCHING TURNS, FROM THE EYE BACK TO THE BEND.", 0.9, 0.08, 8, "touch", "thread"))
	match kind:
		"para":
			p.append(_place("tail", "TAIL", "DRAG THE FIBERS OUT TO THE GHOST. ONE SHANK LONG.", "dun", 0.04, 0.6, 180.0, 10))
			p.append(_place("post", "WING POST", "DRAG IT STRAIGHT UP. ABOUT A SHANK TALL.", "post", 0.74, 0.5, 270.0, 8))
			p.append(_dub())
			p.append(_wrap("body", "DUB THE BODY", "TOWARD THE EYE. THIN AT THE TAIL, FULLER FORWARD.", 0.06, 0.68, 6, "touch", "dub", 1, true))
			p.append(_strip())
			p.append(_wrap("hackle", "HACKLE AROUND THE POST", "CIRCLE THE POST. EACH TURN UNDER THE LAST.", 0.74, 0.74, 4, "post", "grizzly"))
		"compara":
			p.append(_place("tail", "SPLIT TAILS", "DRAG THEM BACK. ONE SHANK LONG.", "dun", 0.04, 0.6, 180.0, 6))
			p.append(_dub())
			p.append(_wrap("body", "DUB THE BODY", "THIN. MAYFLIES ARE SLENDER.", 0.06, 0.68, 6, "touch", "dub", 1, true))
			p.append(_place("wing", "DEER HAIR WING", "DRAG IT UP AND A LITTLE FORWARD. A SHANK TALL.", "post", 0.72, 0.55, 280.0, 16))
		"caddis":
			p.append(_dub())
			p.append(_wrap("body", "DUB THE BODY", "SHAGGY IS FINE.", 0.08, 0.74, 6, "touch", "dub", 1, true))
			p.append(_strip())
			p.append(_wrap("hackle", "PALMER THE HACKLE", "OPEN SPIRALS BACK DOWN THE BODY.", 0.74, 0.1, 5, "open", "hackle"))
			p.append(_place("wing", "ELK HAIR WING", "DRAG IT BACK OVER THE BODY, TIPS EVEN WITH THE BEND.", "elk", 0.8, 0.85, 188.0, 18))
		"stimi":
			p.append(_place("tail", "ELK TAIL", "SHORT AND STIFF.", "elk", 0.04, 0.35, 180.0, 10))
			p.append(_dub())
			p.append(_wrap("body", "YELLOW BODY", "TOWARD THE EYE.", 0.06, 0.62, 6, "touch", "dub", 1, true))
			p.append(_strip())
			p.append(_wrap("hackle", "PALMER THE HACKLE", "OPEN SPIRALS.", 0.06, 0.62, 5, "open", "hackle"))
			p.append(_place("wing", "ELK WING", "SWEPT BACK OVER THE BODY.", "elk", 0.66, 0.75, 190.0, 16))
			p.append(_wrap("thorax", "ORANGE THORAX", "A FEW TURNS IN FRONT OF THE WING.", 0.66, 0.86, 3, "touch", "orange"))
		"chubby":
			p.append(_place("foam", "FOAM BODY", "DRAG IT BACK, A LITTLE PAST THE BEND.", "foam", 0.5, 0.85, 180.0, 1))
			p.append(_place("legs", "RUBBER LEGS", "DRAG THEM BACK AND DOWN. LET THEM WIGGLE.", "legs", 0.5, 0.55, 150.0, 4))
			p.append(_place("wing", "POLY WING", "WHITE, SO YOU CAN SEE IT. UP AND BACK.", "white", 0.52, 0.5, 235.0, 8))
		"gnat":
			p.append(_wrap("body", "PEACOCK HERL", "IT BREAKS IF YOU RUSH.", 0.06, 0.86, 6, "touch", "peacock"))
			p.append(_strip())
			p.append(_wrap("hackle", "PALMER THE GRIZZLY", "OPEN SPIRALS BACK TO THE BEND.", 0.86, 0.08, 5, "open", "grizzly"))
		"nymph":
			p.append(_place("tail", "TAIL", "SHORT. A THIRD OF THE SHANK.", "pheasant_f", 0.04, 0.35, 180.0, 6))
			p.append(_wrap("body", "THE BODY", "PHEASANT FIBERS, WOUND FORWARD.", 0.06, 0.6, 6, "touch", "pheasant"))
			p.append(_wrap("rib", "COUNTER-WRAP THE WIRE", "THE OTHER DIRECTION. IT LOCKS EVERYTHING DOWN.", 0.06, 0.6, 4, "open", "wire", -1))
			p.append(_wrap("thorax", "PEACOCK THORAX", "A LITTLE BULKY.", 0.6, 0.86, 3, "touch", "peacock"))
		"larva":
			p.append(_dub())
			p.append(_wrap("body", "GREEN BODY", "SEGMENTED, LIKE A WORM.", 0.06, 0.78, 7, "touch", "dub"))
			p.append(_wrap("head", "DARK HEAD", "TWO TURNS.", 0.78, 0.9, 2, "touch", "pheasant"))
		"stone":
			p.append(_wrap("weight", "LEAD WIRE", "THESE NEED TO GET DOWN.", 0.25, 0.75, 7, "touch", "lead"))
			p.append(_place("legs", "RUBBER TAILS", "DRAG THEM BACK.", "legs", 0.04, 0.4, 175.0, 2))
			p.append(_wrap("body", "CHENILLE BODY", "TOWARD THE EYE.", 0.06, 0.86, 6, "touch", "chenille"))
		"midge":
			p.append(_wrap("body", "THREAD BODY", "THAT'S ALL A MIDGE IS. THREAD. TAPER IT.", 0.06, 0.82, 7, "touch", "dub", 1, true))
			p.append(_wrap("rib", "SILVER WIRE RIB", "OPEN TURNS.", 0.06, 0.82, 5, "open", "silver"))
		"bugger":
			p.append(_place("tail", "MARABOU TAIL", "ONE SHANK LONG. IT BREATHES IN THE WATER.", "marabou", 0.04, 1.0, 180.0, 14))
			p.append(_strip())
			p.append(_wrap("body", "CHENILLE BODY", "THE FIRST FLY YOU EVER LEARNED.", 0.06, 0.86, 6, "touch", "chenille"))
			p.append(_wrap("hackle", "PALMER THE HACKLE", "OPEN SPIRALS BACK TO THE TAIL.", 0.86, 0.08, 5, "open", "hackle"))
		"sculpin":
			p.append(_place("tail", "RABBIT STRIP", "TWO SHANKS LONG.", "rabbit", 0.06, 1.6, 180.0, 1))
			p.append(_wrap("body", "BODY", "TOWARD THE EYE.", 0.08, 0.55, 5, "touch", "chenille"))
			p.append(_wrap("head", "SPIN THE WOOL HEAD", "BIG AND BLOCKY.", 0.55, 0.92, 5, "touch", "wool"))
		"cray":
			p.append(_place("claws", "RABBIT CLAWS", "DRAG THEM BACK, PAST THE BEND.", "rabbit", 0.06, 0.8, 182.0, 2))
			p.append(_dub())
			p.append(_wrap("body", "DUB THE BODY", "TOWARD THE EYE.", 0.08, 0.86, 6, "touch", "dub", 1, true))
		_:
			p.append(_wrap("body", "THE BODY", "", 0.06, 0.86, 6, "touch", "dub"))
	p.append(_wrap("whip", "WHIP FINISH", "FIVE TIGHT TURNS AT THE HEAD.", 0.88, 0.97, 5, "touch", "thread"))
	p.append({"k": "pull", "t": "PULL IT SNUG", "how": "DRAG DOWN. ONE FIRM PULL."})
	p.append({"k": "cement", "t": "A DROP OF CEMENT", "how": "HOLD ON THE THREAD HEAD. LET GO BEFORE IT FILLS THE EYE."})
	return p


func _wrap(id: String, title: String, how: String, u0: float, u1: float, n: int, style: String, mat: String, dir := 1, taper := false) -> Dictionary:
	return {"k": "wrap", "id": id, "t": title, "how": how, "u0": u0, "u1": u1, "n": n, "style": style, "mat": mat, "dir": dir, "taper": taper}


func _place(id: String, title: String, how: String, mat: String, u: float, length: float, ang: float, n: int) -> Dictionary:
	return {"k": "place", "id": id, "t": title, "how": how, "mat": mat, "u": u, "len": length, "ang": ang, "n": n}


func _dub() -> Dictionary:
	return {"k": "dub", "t": "SPIN THE DUBBING", "how": "HOLD THE MOUSE AND SCRUB UP AND DOWN THE THREAD. NOT TOO MUCH."}


func _strip() -> Dictionary:
	return {"k": "strip", "t": "PREP THE HACKLE", "how": "SWIPE DOWN THE STEM THREE TIMES TO STRIP OFF THE FLUFF."}


func stage() -> Dictionary:
	return stages[mini(si, stages.size() - 1)]


# ================================================================ geometry
func _geom() -> Dictionary:
	var tail_room: float = {"bugger": 15, "sculpin": 15, "cray": 11, "stone": 6}.get(fly["kind"], 6)
	var sh: float = minf(SHANK.get(int(fly["hook"]), 23), 44.0 - tail_room - 4.0)
	var gap := sh * 0.26 + 1.6
	var xb := (44.0 - sh - tail_room) / 2.0 + tail_room
	var y := 17.0 if int(fly["method"]) != 0 else 20.0
	var e: Array = KnotGame.EYES.get(fly["id"], [xb + sh + 0.9, y - 0.2])
	var origin := EYE - Vector2(e[0], e[1]) * SC
	return {"origin": origin, "bend": origin + Vector2(xb - gap * 0.5, y + gap * 0.5) * SC,
		"s0": origin + Vector2(xb, y) * SC, "s1": EYE + Vector2(-5, 0),
		"point": origin + Vector2(xb + gap * 0.9, y + gap * 0.55) * SC}


func _at(u: float) -> Vector2:
	return (g["s0"] as Vector2).lerp(g["s1"], u)


func _u_of(x: float) -> float:
	var a: float = (g["s0"] as Vector2).x
	var b: float = (g["s1"] as Vector2).x
	return clampf((x - a) / (b - a), 0.0, 1.0)


func _shank_len() -> float:
	return (g["s1"] as Vector2).x - (g["s0"] as Vector2).x


func _lever() -> Vector2:
	var collar: Vector2 = (g["bend"] as Vector2) + Vector2(-60, 58)
	var dirv: Vector2 = ((g["bend"] as Vector2) - collar).normalized()
	return collar + dirv * 22.0 + Vector2(-34, 22) * (0.35 if clamped else 1.0)


func _colors(mat: String) -> Array:
	var body: Color = fly["body"]
	var post: Color = fly["post"]
	match mat:
		"dub", "chenille": return [body, body.lightened(0.12), body.darkened(0.15)]
		"dun": return [Color(0.50, 0.50, 0.55), Color(0.62, 0.62, 0.66)]
		"post", "white": return [post, post.lightened(0.15)]
		"elk": return [Color(0.80, 0.68, 0.48), Color(0.68, 0.55, 0.36), Color(0.88, 0.78, 0.60)]
		"pheasant_f": return [Color(0.55, 0.30, 0.18), Color(0.70, 0.45, 0.25)]
		"marabou": return [body.darkened(0.1), body, body.lightened(0.1)]
		"rabbit": return [body, body.darkened(0.2)]
		"foam": return [body]
		"legs": return [Color(0.15, 0.13, 0.12), body]
	if MATS.has(mat) and not (MATS[mat]["c"] as Array).is_empty():
		return MATS[mat]["c"]
	return [body]


# =================================================================== update
func _enter() -> void:
	st_t = 0.0
	acc = 0.0
	theta_ok = false
	omega = 0.0
	strain = 0.0
	snapped = false
	laid = []
	dragging = false
	scrub_dir = 0
	strips = 0
	drop_r = 0.0
	var st := stage()
	if st["k"] == "wrap":
		u_cur = st["u0"]
	elif st["k"] == "bead":
		bead_p = Vector2(150, 190)
	elif st["k"] in ["dub", "place"]:
		amount = 0.0


func update(delta: float, m: Vector2, s: Synth) -> String:
	t += delta
	st_t += delta
	msg_t = maxf(0.0, msg_t - delta)
	mouse = m
	lmb = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var click := lmb and not lmb_prev
	var release := lmb_prev and not lmb
	var rclick := rmb and not rmb_prev
	lmb_prev = lmb
	rmb_prev = rmb
	if Input.is_action_just_pressed("back"):
		return "cancel"
	if finished:
		fin_t += delta
		if (Input.is_action_just_pressed("act") or click) and fin_t > 1.2:
			return "done"
		return ""
	var st := stage()
	var enough := (Input.is_action_just_pressed("act") or rclick) and st_t > 0.4
	match st["k"]:
		"jaws":
			if click and mouse.distance_to(_lever()) < 24.0:
				dragging = true
				drag_from = mouse
			if (dragging and lmb and mouse.y - drag_from.y > 20.0) or (Input.is_action_just_pressed("act") and st_t > 0.3):
				clamped = true
				dragging = false
				if s: s.tick()
				_next(-1.0, "CLAMPED.")
			elif release:
				dragging = false
		"bead":
			if click and mouse.distance_to(bead_p) < 14.0:
				dragging = true
			if dragging and lmb:
				bead_p = mouse
			var kb := Input.is_action_just_pressed("act") and st_t > 0.3
			if (dragging and release) or kb:
				dragging = false
				if kb or bead_p.distance_to(g["point"]) < 16.0:
					layers.append({"k": "bead", "u": 0.97})
					if s: s.plip(0.3)
					_next(-1.0, "IT SLIDES DOWN TO THE EYE.")
				else:
					bead_p = Vector2(150, 190)
					_say("IT ROLLED OFF THE DESK. AGAIN.")
		"wrap":
			_wrap_update(delta, st, s, enough)
		"place":
			_place_update(delta, st, s, click, release)
		"dub":
			_dub_update(s, click, release, enough)
		"strip":
			if click:
				dragging = true
				drag_from = mouse
			if dragging and release:
				dragging = false
				if mouse.y - drag_from.y > 30.0 and absf(mouse.x - 420.0) < 28.0:
					strips += 1
					if s: s.whoosh(0.03, 0.25)
			if Input.is_action_just_pressed("down"):
				strips += 1
			if strips >= 3:
				_next(-1.0, "CLEAN STEM.")
		"pull":
			if click:
				dragging = true
				drag_from = mouse
			if (dragging and lmb and mouse.y - drag_from.y > 34.0) or (Input.is_action_just_pressed("act") and st_t > 0.3):
				dragging = false
				if s: s.tick()
				_next(-1.0, "SNUG.")
			elif release:
				dragging = false
		"cement":
			_cement_update(delta, s, release)
	return ""


func _cement_update(delta: float, s: Synth, release: bool) -> void:
	var head := _at(0.94)
	var kb_hold := Input.is_action_pressed("act") and st_t > 0.3
	if (lmb and st_t > 0.3) or kb_hold:
		drop_r = minf(9.0, drop_r + delta * 3.2)
		return
	var let_go := release or Input.is_action_just_released("act")
	if not let_go or drop_r < 0.3:
		return
	if release and mouse.distance_to(head) >= 12.0:
		_say("MISSED. A DROP ON THE DESK, BESIDE THE OLDER ONES.")
		drop_r = 0.0
		return
	var sc := 1.0
	var line := "A GOOD DROP. IT SOAKS IN."
	if drop_r > 5.6:
		sc = 0.4
		line = "YOU GLUED THE EYE SHUT. YOU'LL CLEAR IT WITH A FEATHER."
	elif drop_r < 2.2:
		sc = 0.75
		line = "BARELY ANY. IT MAY UNRAVEL BY NOON."
	layers.append({"k": "cement", "r": drop_r})
	if s: s.plip(0.3)
	_next(sc, line)


func _wrap_update(delta: float, st: Dictionary, s: Synth, enough: bool) -> void:
	var post: bool = st["style"] == "post"
	var c := _at(u_cur) + (Vector2(0, -10) if post else Vector2.ZERO)
	if snapped:
		if (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and mouse.distance_to(c) < 18.0) or Input.is_action_just_pressed("act"):
			snapped = false
			theta_ok = false
			strain = 0.0
			_say("THREAD BACK ON.")
		return
	var d := mouse - c
	var dth := 0.0
	if d.length() > 7.0:
		var th := atan2(d.y, d.x * 2.2)
		if theta_ok:
			dth = wrapf(th - theta, -PI, PI)
		theta = th
		theta_ok = true
	# keyboard: hold right to wind, left to unwind; up/down to travel
	var kb := Input.get_axis("left", "right")
	if kb != 0.0:
		dth = kb * delta * 6.0 * float(st["dir"])
	dth *= float(st["dir"])
	acc += dth
	omega = lerpf(omega, absf(dth) / maxf(delta, 0.001), minf(1.0, delta * 6.0))
	# where along the shank you're working follows where you're circling
	if not post:
		var tu := _u_of(mouse.x)
		var ax := Input.get_axis("down", "up")
		if ax != 0.0:
			tu = u_cur + ax * 0.6 * signf(float(st["u1"]) - float(st["u0"]))
		var lo := minf(st["u0"], st["u1"]) - 0.03
		var hi := maxf(st["u0"], st["u1"]) + 0.03
		u_cur = clampf(lerpf(u_cur, tu, minf(1.0, delta * 2.2)), lo, hi)
	# tension: unhurried is fine; frantic is not
	var limit := 15.0 + 4.0 * steady
	if omega > limit:
		strain += delta * 1.4
	else:
		strain = maxf(0.0, strain - delta * 0.8)
	if strain > 1.0 and st["mat"] in ["thread", "peacock", "dub", "pheasant"]:
		snapped = true
		strain = 0.0
		if laid.size() > 0:
			laid.pop_back()
		scores.append(0.6)
		_say("TOO HARD. IT BROKE. CLICK THE HOOK TO TIE BACK ON.")
		if s: s.tick()
		return
	if acc >= TAU:
		acc -= TAU
		laid.append(u_cur)
		if s: s.plip(0.05)
	elif acc <= -TAU:
		acc += TAU
		if laid.size() > 0:
			laid.pop_back()
			_say("WRONG WAY. IT UNWOUND." if float(st["dir"]) > 0 else "WRONG WAY. COUNTER-WRAP: THE OTHER DIRECTION.")
	if laid.size() >= int(st["n"]) or (enough and laid.size() >= 2):
		_finish_wrap(st)


func _finish_wrap(st: Dictionary) -> void:
	var n: int = st["n"]
	var u0: float = minf(st["u0"], st["u1"])
	var u1: float = maxf(st["u0"], st["u1"])
	var sc := 1.0
	var line := ""
	if st["style"] == "post":
		sc = clampf(1.0 - absf(laid.size() - n) * 0.15, 0.4, 1.0)
		line = "%d TURNS AROUND THE POST." % laid.size()
	else:
		# coverage: did the turns spread over the whole stretch?
		var bins := []
		bins.resize(n)
		bins.fill(0)
		for u: float in laid:
			var b := clampi(int((u - u0) / maxf(u1 - u0, 0.001) * n), 0, n - 1)
			bins[b] += 1
		var hit := 0
		var piled := 0
		for b: int in bins:
			if b > 0:
				hit += 1
			if b > 2:
				piled += b - 2
		var cover := float(hit) / n
		sc = clampf(cover - piled * 0.06 - absf(laid.size() - n) * 0.05, 0.3, 1.0)
		if (u1 - u0) * _shank_len() < n * 7.0:
			# a short stretch (the head): just the right number of turns
			piled = 0
			sc = clampf(1.0 - absf(laid.size() - n) * 0.12, 0.4, 1.0)
		if st["style"] == "open":
			line = "EVEN SPIRALS." if sc > 0.82 else ("BUNCHED UP IN PLACES." if piled > 0 else "GAPS. SPREAD THEM OUT.")
		else:
			line = "EVEN AND TIGHT." if sc > 0.82 else ("LUMPY. TOO MANY TURNS IN ONE PLACE." if piled > 0 else "GAPS IN IT. YOU CAN SEE HOOK.")
	layers.append({"k": "wrap", "mat": st["mat"], "us": laid.duplicate(), "style": st["style"], "u0": u0, "u1": u1,
		"taper": st.get("taper", false), "amt": amount, "seed": rng.randi()})
	_next(sc, line)


func _place_update(delta: float, st: Dictionary, s: Synth, click: bool, release: bool) -> void:
	var tie := _at(st["u"])
	var target: float = float(st["len"]) * _shank_len()
	if click:
		dragging = true
	var kb := Input.is_action_pressed("act") and st_t > 0.3
	if kb:
		dragging = true
		amount = minf(1.4, amount + delta * 0.4)
		drag_from = tie + Vector2.from_angle(deg_to_rad(st["ang"])) * amount * target
	elif dragging and lmb:
		drag_from = mouse
	if dragging and (release or (Input.is_action_just_released("act") and not Input.is_action_pressed("act") and amount > 0.05)):
		dragging = false
		var v := drag_from - tie
		var len_err := absf(v.length() - target) / maxf(target, 1.0)
		var ang_err := absf(wrapf(rad_to_deg(v.angle()) - float(st["ang"]), -180.0, 180.0))
		var sc := clampf(1.0 - maxf(0.0, len_err - 0.08) * 1.6 - maxf(0.0, ang_err - 8.0) / 60.0, 0.3, 1.0)
		var line := "RIGHT WHERE IT BELONGS."
		if sc < 0.82:
			line = ("TOO LONG." if v.length() > target else "TOO SHORT.") if len_err > 0.12 else "IT SITS CROOKED."
		layers.append({"k": "bundle", "mat": st["mat"], "from": tie, "to": drag_from, "n": st["n"], "seed": rng.randi()})
		if s: s.tick()
		_next(sc, line + " TWO TIGHT TURNS TO HOLD IT.")


func _dub_update(s: Synth, click: bool, release: bool, enough: bool) -> void:
	var tx := _at(stage_u_start()).x
	if lmb and absf(mouse.x - tx) < 18.0 and mouse.y > EYE.y + 6.0:
		if absf(mouse.y - scrub_y) > 6.0:
			var dir := int(signf(mouse.y - scrub_y))
			if dir != scrub_dir:
				if scrub_dir != 0:
					amount = minf(1.3, amount + 0.06)
					if s: s.plip(0.04)
				scrub_dir = dir
			scrub_y = mouse.y
	if Input.is_action_just_pressed("up") or Input.is_action_just_pressed("down"):
		amount = minf(1.3, amount + 0.06)
	if (release and amount > 0.2) or (enough and amount > 0.2):
		var sc := clampf(1.0 - maxf(0.0, absf(amount - 0.7) - 0.1) * 1.8, 0.35, 1.0)
		_next(sc, "A NICE TIGHT NOODLE." if sc > 0.82 else ("TOO MUCH. IT'LL BE FAT." if amount > 0.7 else "THIN. A SPARSE BODY."))
	elif click and absf(mouse.x - tx) >= 18.0:
		_say("SCRUB ALONG THE HANGING THREAD.")


func stage_u_start() -> float:
	for i in range(si, stages.size()):
		var st: Dictionary = stages[i]
		if st["k"] == "wrap":
			return minf(st["u0"], st["u1"])
	return 0.1


func _next(score: float, line: String) -> void:
	if score >= 0.0:
		scores.append(score)
	if line != "":
		_say(line)
	si += 1
	if si >= stages.size():
		_finish()
	else:
		_enter()


func _finish() -> void:
	finished = true
	fin_t = 0.0
	var tot := 0.0
	for v: float in scores:
		tot += v
	quality = tot / maxf(1.0, scores.size())
	if quality > 0.96:
		result = "CLEAN. IT COULD SIT WITH THE OLD ONES IN THE BOX."
	elif quality > 0.86:
		result = "NOT AS NEAT AS THE OLD ONES IN THE BOX. CLOSE."
	elif quality > 0.65:
		result = "A LITTLE SHAGGY. FISH DON'T MIND."
	else:
		result = "IT'LL FISH. PROBABLY."


func _say(text: String) -> void:
	msg = text
	msg_t = 3.0


## Test fixture: skip ahead n stages as if each were done well.
func debug_skip(n: int) -> void:
	for i in n:
		if finished:
			return
		var st := stage()
		match st["k"]:
			"jaws":
				clamped = true
			"wrap":
				for k in int(st["n"]):
					laid.append(lerpf(st["u0"], st["u1"], (k + 0.5) / float(st["n"])))
				amount = 0.7
				_finish_wrap(st)
				continue
			"place":
				var tie := _at(st["u"])
				layers.append({"k": "bundle", "mat": st["mat"], "from": tie, "n": st["n"], "seed": i,
					"to": tie + Vector2.from_angle(deg_to_rad(st["ang"])) * float(st["len"]) * _shank_len()})
			"dub":
				amount = 0.7
			"bead":
				layers.append({"k": "bead", "u": 0.97})
		_next(1.0, "")


# ================================================================== drawing
func draw(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.045, 0.035, 0.04))
	for i in 24:
		var k := i / 23.0
		ci.draw_circle(Vector2(300, 100), lerpf(260.0, 20.0, k), Color(1.0, 0.74, 0.46, 0.012 + 0.006 * k))
	_draw_vise(ci)
	var tex := Bugs.tex("flyhi_" + fly["id"])
	var hook_tex := Bugs.tex("hookhi_" + fly["id"])
	var origin: Vector2 = g["origin"]
	var done_k := clampf(fin_t / 1.6, 0.0, 1.0) if finished else 0.0
	if tex:
		ci.draw_texture(tex, origin, Color(0.75, 0.72, 0.70, 0.10 * (1.0 - done_k)))   # ghost: what you're making
	if hook_tex:
		ci.draw_texture(hook_tex, origin)
	_draw_layers(ci, 1.0 - done_k)
	if tex and done_k > 0.0:
		ci.draw_texture(tex, origin, Color(1, 1, 1, done_k))
	if not finished:
		_draw_stage(ci)
	_ui(ci)


func _draw_vise(ci: CanvasItem) -> void:
	var bend: Vector2 = g["bend"]
	var steel := Color(0.40, 0.41, 0.45)
	var dark := Color(0.16, 0.16, 0.18)
	var hi := Color(0.78, 0.80, 0.84)
	var jaw_tip := bend + Vector2(2, 1)
	var collar := bend + Vector2(-60, 58)
	ci.draw_rect(Rect2(collar.x - 7, collar.y, 14, H - collar.y), dark)
	ci.draw_rect(Rect2(collar.x - 5, collar.y, 4, H - collar.y), steel)
	ci.draw_rect(Rect2(collar.x - 4, collar.y, 1, H - collar.y), hi)
	Kit.fill(ci, PackedVector2Array([collar + Vector2(-12, -6), collar + Vector2(12, -6), collar + Vector2(12, 8), collar + Vector2(-12, 8)]), steel.darkened(0.2))
	ci.draw_line(collar + Vector2(-12, -6), collar + Vector2(12, -6), hi, 1.0)
	var dirv := (jaw_tip - collar).normalized()
	var nrm := dirv.orthogonal()
	var open := 0.0 if clamped else 3.0
	Kit.fill(ci, PackedVector2Array([collar + nrm * 9.0, collar - nrm * 9.0, jaw_tip - nrm * (2.0 + open), jaw_tip + nrm * (2.0 + open)]), steel)
	Kit.fill(ci, PackedVector2Array([collar + nrm * 9.0, collar + nrm * 3.0, jaw_tip + nrm * open, jaw_tip + nrm * (2.0 + open)]), steel.lightened(0.12))
	ci.draw_line(collar + nrm * 9.0, jaw_tip + nrm * (2.0 + open), hi, 1.0)
	ci.draw_line(collar + dirv * 30.0, jaw_tip, dark, 1.0 + open * 0.5)
	var lever_root := collar + dirv * 22.0
	var lv := _lever()
	ci.draw_line(lever_root, lv, steel.darkened(0.1), 3.0)
	ci.draw_line(lever_root, lv, hi, 1.0)
	ci.draw_circle(lv, 3.0, dark)
	if not clamped:
		var p := 0.5 + 0.5 * sin(t * 4.0)
		ci.draw_arc(lv, 8.0 + p * 3.0, 0, TAU, 18, Color(GOOD.r, GOOD.g, GOOD.b, 0.4 + 0.3 * p), 1.0)


func _draw_layers(ci: CanvasItem, a: float) -> void:
	if a <= 0.01:
		return
	for L in layers:
		match L["k"]:
			"bead":
				var c := _at(L["u"]) + Vector2(2, 0)
				var bc := Color(0.80, 0.80, 0.85) if fly["id"] == "zebra" else Color(0.85, 0.70, 0.30)
				ci.draw_circle(c, 5.0, Color(bc.r, bc.g, bc.b, a))
				ci.draw_circle(c + Vector2(-1.5, -1.5), 1.6, Color(1, 1, 1, 0.8 * a))
			"bundle":
				_draw_bundle(ci, L, a)
			"wrap":
				_draw_wraps(ci, L, a)
			"cement":
				var c := _at(0.94)
				ci.draw_circle(c, float(L["r"]) * 0.7, Color(0.9, 0.95, 1.0, 0.35 * a))


func _draw_bundle(ci: CanvasItem, L: Dictionary, a: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(L["seed"])
	var cols := _colors(L["mat"])
	var from: Vector2 = L["from"]
	var to: Vector2 = L["to"]
	var v := to - from
	if v.length() < 1.0:
		return
	match L["mat"]:
		"foam":
			var nrm := v.normalized().orthogonal()
			var fc: Color = cols[0]
			Kit.fill(ci, PackedVector2Array([from + nrm * 6.0, to + nrm * 5.0, to - nrm * 5.0, from - nrm * 6.0]), Color(fc.r, fc.g, fc.b, a))
			ci.draw_line(from + nrm * 6.0, to + nrm * 5.0, Color(1, 1, 1, 0.3 * a), 1.0)
			return
		"rabbit":
			var nrm := v.normalized().orthogonal()
			for i in 40:
				var k := r.randf()
				var p := from + v * k + nrm * r.randf_range(-3, 3)
				var rc: Color = cols[i % cols.size()]
				ci.draw_line(p, p + Vector2.from_angle(v.angle() + r.randf_range(-0.6, 0.6)) * r.randf_range(4, 9), Color(rc.r, rc.g, rc.b, a), 1.0)
			return
	var n: int = maxi(3, int(L["n"]))
	var spread := 2.5 if L["mat"] in ["marabou", "elk", "post", "white"] else 1.0
	for i in n:
		var ang := v.angle() + r.randf_range(-0.07, 0.07) * spread
		var ln := v.length() * r.randf_range(0.88, 1.04)
		var c: Color = cols[i % cols.size()]
		var sway := sin(t * 2.0 + i) * (1.5 if L["mat"] == "marabou" else 0.0)
		var mid := from + Vector2.from_angle(ang) * ln * 0.5 + Vector2(0, sway)
		ci.draw_polyline(PackedVector2Array([from, mid, from + Vector2.from_angle(ang) * ln + Vector2(0, sway * 2.0)]), Color(c.r, c.g, c.b, a), 1.0)


func _draw_wraps(ci: CanvasItem, L: Dictionary, a: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(L["seed"])
	var mat: String = L["mat"]
	var md: Dictionary = MATS.get(mat, MATS["thread"])
	var cols := _colors(mat)
	var us: Array = L["us"]
	var u0: float = L["u0"]
	var u1: float = L["u1"]
	if L["style"] == "post":
		var base := _at(us[0] if us.size() > 0 else 0.74)
		var nf: int = int(md.get("fibers", 10.0))
		for i in us.size():
			var y := base.y - 4.0 - i * 2.0
			for f in nf:
				var ang := f / float(nf) * TAU + r.randf_range(-0.2, 0.2)
				var ln := r.randf_range(11, 16)
				var c: Color = cols[f % cols.size()]
				ci.draw_line(Vector2(base.x, y), Vector2(base.x + cos(ang) * ln, y + sin(ang) * ln * 0.25), Color(c.r, c.g, c.b, 0.9 * a), 1.0)
		return
	var span := maxf(u1 - u0, 0.05) * _shank_len()
	var w := maxf(3.0, span / maxf(1.0, float(maxi(us.size(), 1))) * 1.15)
	for u: float in us:
		var c0 := _at(u)
		var rad: float = md.get("r", 2.0)
		if L.get("taper", false):
			rad *= lerpf(0.55, 1.25, clampf((u - u0) / maxf(u1 - u0, 0.01), 0.0, 1.0)) * lerpf(0.7, 1.3, float(L.get("amt", 0.7)))
		var c: Color = cols[r.randi() % cols.size()]
		if md.get("wire", false):
			ci.draw_line(c0 + Vector2(-2, -5), c0 + Vector2(2, 5), Color(c.r, c.g, c.b, a), 1.0)
			ci.draw_rect(Rect2(c0 + Vector2(-1, -4), Vector2(1, 1)), Color(1, 1, 1, 0.7 * a))
			continue
		if md.has("fibers"):
			ci.draw_line(c0 + Vector2(-1, -rad - 1), c0 + Vector2(1, rad + 1), Color(c.r * 0.6, c.g * 0.6, c.b * 0.6, a), 2.0)
			for f in int(md["fibers"]):
				var ang := r.randf_range(0.0, TAU)
				var ln := r.randf_range(7, 12)
				var fc: Color = cols[f % cols.size()]
				ci.draw_line(c0, c0 + Vector2(cos(ang) * ln * 0.45, sin(ang) * ln), Color(fc.r, fc.g, fc.b, 0.85 * a), 1.0)
			continue
		var pts := PackedVector2Array([c0 + Vector2(-w * 0.5 + 1.2, -rad), c0 + Vector2(w * 0.5 + 1.2, -rad), c0 + Vector2(w * 0.5 - 1.2, rad), c0 + Vector2(-w * 0.5 - 1.2, rad)])
		Kit.fill(ci, pts, Color(c.r, c.g, c.b, a))
		var cl := c.lightened(0.3)
		var cd := c.darkened(0.4)
		ci.draw_line(pts[0], pts[1], Color(cl.r, cl.g, cl.b, 0.7 * a), 1.0)
		ci.draw_line(pts[1], pts[2], Color(cd.r, cd.g, cd.b, 0.6 * a), 1.0)
		var fz: float = md.get("fuzz", 0.0)
		if fz > 0.0:
			for k in int(6 * fz):
				var side := -1.0 if r.randf() < 0.5 else 1.0
				var p := c0 + Vector2(r.randf_range(-w * 0.5, w * 0.5), side * rad)
				ci.draw_line(p, p + Vector2(r.randf_range(-1.5, 1.5), side * r.randf_range(1.0, 3.0) * fz), Color(c.r, c.g, c.b, 0.7 * a), 1.0)


func _draw_stage(ci: CanvasItem) -> void:
	var st := stage()
	var thread := Color(0.80, 0.16, 0.14)
	match st["k"]:
		"bead":
			ci.draw_rect(Rect2(126, 176, 48, 28), Color(0.20, 0.17, 0.15))
			ci.draw_circle(bead_p, 5.0, Color(0.85, 0.70, 0.30) if fly["id"] != "zebra" else Color(0.80, 0.80, 0.85))
			ci.draw_circle(bead_p + Vector2(-1.5, -1.5), 1.6, Color(1, 1, 1, 0.8))
			var pp: Vector2 = g["point"]
			ci.draw_arc(pp, 9.0 + 2.0 * sin(t * 4.0), 0, TAU, 18, Color(GOOD.r, GOOD.g, GOOD.b, 0.5), 1.0)
		"wrap":
			_draw_wrap_stage(ci, st, thread)
		"place":
			var tie := _at(st["u"])
			var target: float = float(st["len"]) * _shank_len()
			var gt := tie + Vector2.from_angle(deg_to_rad(st["ang"])) * target
			var n := 12
			for i in n:
				var p := tie.lerp(gt, (i + 0.5) / n)
				ci.draw_rect(Rect2(p.floor(), Vector2(1, 1)), Color(GOOD.r, GOOD.g, GOOD.b, 0.45))
			ci.draw_arc(gt, 4.0, 0, TAU, 12, Color(GOOD.r, GOOD.g, GOOD.b, 0.5), 1.0)
			if dragging:
				_draw_bundle(ci, {"mat": st["mat"], "from": tie, "to": drag_from, "n": st["n"], "seed": 7}, 1.0)
			else:
				ci.draw_arc(tie, 5.0 + sin(t * 4.0), 0, TAU, 12, Color(1, 0.94, 0.85, 0.5), 1.0)
		"dub":
			var tp := _at(stage_u_start())
			ci.draw_line(tp, tp + Vector2(0, 70), thread, 1.0)
			var cols := _colors("dub")
			var thick := amount * 5.0
			if thick > 0.2:
				for y in range(8, 52):
					var w := thick * (0.5 + 0.5 * sin(PI * (y - 8) / 44.0)) + (Paint.h1(y) - 0.5) * 0.8
					var c: Color = cols[y % cols.size()]
					ci.draw_line(tp + Vector2(-w, y), tp + Vector2(w, y), c, 1.0)
			ci.draw_rect(Rect2(tp.x - 3, tp.y + 70, 6, 10), Color(0.70, 0.70, 0.74))
			var mx := Rect2(tp.x + 30, tp.y + 10, 6, 40)
			ci.draw_rect(mx, Color(0.15, 0.12, 0.15))
			ci.draw_rect(Rect2(mx.position.x, mx.end.y - 40.0 * 0.8 / 1.3, 6, 40.0 * 0.2 / 1.3), Color(GOOD.r, GOOD.g, GOOD.b, 0.35))
			var fk := clampf(amount / 1.3, 0.0, 1.0)
			ci.draw_rect(Rect2(mx.position.x, mx.end.y - 40 * fk, 6, 40 * fk), Color(0.85, 0.6, 0.4))
			var arrow := 0.5 + 0.5 * sin(t * 5.0)
			ci.draw_line(tp + Vector2(-14, 18), tp + Vector2(-14, 40), Color(1, 0.94, 0.85, 0.25 + 0.25 * arrow), 1.0)
		"strip":
			var sx := 420.0
			ci.draw_line(Vector2(sx, 50), Vector2(sx, 190), Color(0.85, 0.82, 0.70), 1.0)
			var cols := _colors("grizzly" if fly["kind"] in ["para", "gnat"] else "hackle")
			for i in 34:
				var y := 54.0 + i * 4.0
				if y > 190.0 - strips * 22.0:
					continue
				var ln := 14.0 - i * 0.12
				var c: Color = cols[i % cols.size()]
				if y > 150.0:
					c = c.lightened(0.35)
				ci.draw_line(Vector2(sx, y), Vector2(sx - ln, y + 5), c, 1.0)
				ci.draw_line(Vector2(sx, y), Vector2(sx + ln, y + 5), c, 1.0)
			ci.draw_line(Vector2(sx + 30, 130), Vector2(sx + 30, 170), Color(GOOD.r, GOOD.g, GOOD.b, 0.4), 1.0)
			ci.draw_line(Vector2(sx + 30, 170), Vector2(sx + 26, 164), Color(GOOD.r, GOOD.g, GOOD.b, 0.4), 1.0)
			ci.draw_line(Vector2(sx + 30, 170), Vector2(sx + 34, 164), Color(GOOD.r, GOOD.g, GOOD.b, 0.4), 1.0)
		"pull":
			var hp := _at(0.94)
			ci.draw_line(hp, hp + Vector2(0, 36), thread, 1.0)
			var arrow := 0.5 + 0.5 * sin(t * 4.0)
			ci.draw_line(hp + Vector2(10, 14), hp + Vector2(10, 34 + arrow * 4.0), Color(GOOD.r, GOOD.g, GOOD.b, 0.5), 1.0)
		"cement":
			var hp := _at(0.94)
			ci.draw_arc(hp, 7.0 + sin(t * 4.0), 0, TAU, 16, Color(GOOD.r, GOOD.g, GOOD.b, 0.45), 1.0)
			ci.draw_line(mouse, mouse + Vector2(10, -26), Color(0.25, 0.22, 0.18), 2.0)
			if drop_r > 0.0:
				ci.draw_circle(mouse, drop_r, Color(0.85, 0.92, 1.0, 0.55))
				ci.draw_circle(mouse + Vector2(-drop_r * 0.3, -drop_r * 0.3), maxf(0.6, drop_r * 0.25), Color(1, 1, 1, 0.8))
				if drop_r > 5.6:
					ci.draw_arc(hp, 9.0, 0, TAU, 16, Color(0.95, 0.4, 0.3, 0.7), 1.0)


func _draw_wrap_stage(ci: CanvasItem, st: Dictionary, thread: Color) -> void:
	var post: bool = st["style"] == "post"
	var c := _at(u_cur) + (Vector2(0, -10) if post else Vector2.ZERO)
	if not post:
		var a := _at(minf(st["u0"], st["u1"]))
		var b := _at(maxf(st["u0"], st["u1"]))
		ci.draw_rect(Rect2(a.x, a.y + 9, b.x - a.x, 1), Color(GOOD.r, GOOD.g, GOOD.b, 0.35))
		var nk := clampf((laid.size() + 0.5) / float(st["n"]), 0.0, 1.0)
		var nx := _at(lerpf(st["u0"], st["u1"], nk))
		ci.draw_line(nx + Vector2(0, 7), nx + Vector2(0, 12), Color(GOOD.r, GOOD.g, GOOD.b, 0.7), 1.0)
	if laid.size() > 0:
		_draw_wraps(ci, {"mat": st["mat"], "us": laid, "style": st["style"], "u0": minf(st["u0"], st["u1"]), "u1": maxf(st["u0"], st["u1"]),
			"taper": st.get("taper", false), "amt": amount, "seed": 99}, 1.0)
	if snapped:
		ci.draw_line(c, c + Vector2(-4, 16), thread, 1.0)
		ci.draw_arc(c, 10.0 + 2.0 * sin(t * 5.0), 0, TAU, 18, Color(1, 0.6, 0.5, 0.6), 1.0)
		return
	# the orbit guide: a dot running the way you should circle
	var dirs := float(st["dir"])
	ci.draw_arc(c, 24.0, 0, TAU, 32, Color(1, 0.94, 0.85, 0.18), 1.0)
	for k in 3:
		var ga := t * 2.0 * dirs - k * 0.35 * dirs
		ci.draw_circle(c + Vector2(cos(ga) * 24.0 / 2.2, sin(ga) * 24.0), 2.0 - k * 0.5, Color(GOOD.r, GOOD.g, GOOD.b, 0.6 - k * 0.18))
	# thread from the hook to the bobbin, which follows your hand
	var d := mouse - c
	if d.length() > 1.0:
		var bob := c + d.limit_length(46.0)
		var behind := sin(theta) < 0.0
		ci.draw_line(c, bob, thread.darkened(0.45) if behind else thread, 1.0)
		ci.draw_line(bob, bob + d.normalized() * 10.0, Color(0.70, 0.70, 0.74), 2.0)
		ci.draw_circle(bob + d.normalized() * 14.0, 4.0, thread.darkened(0.2))
	# tension
	var gx := 404.0
	var gy := 58.0
	ci.draw_rect(Rect2(gx, gy, 6, 60), Color(0.15, 0.12, 0.15))
	var limit := 15.0 + 4.0 * steady
	var k2 := clampf(omega / (limit * 1.3), 0.0, 1.0)
	ci.draw_rect(Rect2(gx, gy + 60 - 60 * k2, 6, 60 * k2), GOOD if omega < limit else Color(0.95, 0.4, 0.3))
	ci.draw_rect(Rect2(gx - 2, gy + 60 - 60 / 1.3, 10, 1), Color(0.95, 0.4, 0.3))
	PixelFont.draw(ci, Vector2(gx - 10, gy + 64), "TENSION", Color(1, 1, 1, 0.4), 1, false)
	PixelFont.draw(ci, Vector2(c.x - 6, c.y - 36), "%d/%d" % [laid.size(), st["n"]], Color(1, 0.95, 0.85, 0.8))


func _ui(ci: CanvasItem) -> void:
	var cream := Color(1.0, 0.93, 0.84)
	var dim := Color(0.85, 0.78, 0.82, 0.75)
	PixelFont.draw(ci, Vector2(14, 12), "#%d %s" % [hook, fly["name"]], cream, 2)
	for i in stages.size():
		var c := Vector2(W - 16 - (stages.size() - 1 - i) * 8, 16)
		var col := GOOD if i < si or finished else (cream if i == si else Color(1, 1, 1, 0.2))
		ci.draw_circle(c, 2.0, col)
	var r := Rect2(70, 214, 340, 44)
	ci.draw_rect(r, Color(0.05, 0.04, 0.06, 0.82))
	ci.draw_rect(r, Color(1, 0.9, 0.8, 0.15), false, 1.0)
	if finished:
		if fin_t > 1.0:
			PixelFont.draw(ci, r.position + Vector2(10, 8), "%s  -  %d%%" % [result, int(round(quality * 100.0))], cream)
			PixelFont.draw(ci, r.position + Vector2(10, 22), "CLICK - INTO THE BOX", GOOD, 1, false)
		return
	var st := stage()
	PixelFont.draw(ci, r.position + Vector2(10, 7), st["t"], cream)
	PixelFont.draw(ci, r.position + Vector2(10, 18), st["how"], dim, 1, false)
	if st["k"] == "wrap":
		var how := "CIRCLE THE MOUSE THE OTHER WAY." if float(st["dir"]) < 0 else "CIRCLE THE MOUSE AROUND THE HOOK, FOLLOWING THE DOTS."
		PixelFont.draw(ci, r.position + Vector2(10, 27), how + " RIGHT-CLICK IF IT'S ENOUGH.", Color(1, 1, 1, 0.35), 1, false)
	if msg_t > 0.0:
		PixelFont.draw(ci, r.position + Vector2(10, 35), msg, Color(GOOD.r, GOOD.g, GOOD.b, minf(1.0, msg_t)), 1, false)
	PixelFont.draw(ci, Vector2(14, H - 9), "ESC  PUT IT DOWN", Color(1, 1, 1, 0.3), 1, false)
