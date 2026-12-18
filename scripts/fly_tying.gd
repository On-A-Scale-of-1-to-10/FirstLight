class_name FlyTying
extends RefCounted
## One fly at his vise, under the lamp. The finished fly is a faint ghost on the
## hook; each material you add fills it in, tail to eye. Wraps want an even,
## unhurried rhythm (rush them and the thread breaks). Tails and wings want the
## right length. A whip finish, a drop of cement, and it goes in the box.

const W := 480.0
const H := 270.0
const SC := 5.0
const EYE := Vector2(318, 120)

const PLANS := {
	"para": [["tail", "measure", "TAIL", "HACKLE FIBERS, ONE SHANK LONG."], ["body", "wraps", "DUB THE BODY", "TAPER IT TOWARD THE HEAD.", 6],
		["post", "measure", "WING POST", "UPRIGHT. ABOUT A SHANK TALL."], ["hackle", "wraps", "HACKLE AROUND THE POST", "FOUR OR FIVE TURNS, EACH UNDER THE LAST.", 5]],
	"compara": [["tail", "measure", "SPLIT TAILS", "ONE SHANK LONG."], ["body", "wraps", "DUB THE BODY", "THIN. MAYFLIES ARE SLENDER.", 6],
		["wing", "measure", "DEER HAIR WING", "FAN IT. A SHANK TALL."]],
	"caddis": [["body", "wraps", "DUB THE BODY", "SHAGGY IS FINE.", 6], ["hackle", "wraps", "PALMER THE HACKLE", "OPEN SPIRALS FORWARD.", 5],
		["wing", "measure", "ELK HAIR WING", "TIPS EVEN WITH THE BEND."]],
	"stimi": [["tail", "measure", "ELK TAIL", "SHORT AND STIFF."], ["body", "wraps", "DUB THE BODY", "YELLOW.", 6],
		["hackle", "wraps", "PALMER THE HACKLE", "", 5], ["wing", "measure", "ELK WING", "SWEPT BACK."], ["thorax", "wraps", "ORANGE THORAX", "", 3]],
	"chubby": [["body", "measure", "FOAM BODY", "A LITTLE PAST THE BEND."], ["legs", "measure", "RUBBER LEGS", "LET THEM WIGGLE."],
		["wing", "measure", "POLY WING", "WHITE. SO YOU CAN SEE IT."]],
	"gnat": [["body", "wraps", "PEACOCK HERL BODY", "IT BREAKS IF YOU RUSH.", 6], ["hackle", "wraps", "PALMER THE GRIZZLY", "", 5]],
	"nymph": [["tail", "measure", "TAIL", "SHORT. A THIRD OF THE SHANK."], ["body", "wraps", "THE BODY", "", 6],
		["rib", "wraps", "COUNTER-WRAP THE WIRE", "OPPOSITE DIRECTION. IT LOCKS EVERYTHING DOWN.", 4], ["thorax", "wraps", "THORAX", "PEACOCK. A LITTLE BULKY.", 3]],
	"larva": [["body", "wraps", "GREEN BODY", "SEGMENTED, LIKE A WORM.", 8], ["head", "wraps", "DARK HEAD", "", 3]],
	"stone": [["weight", "wraps", "LEAD WIRE", "THESE NEED TO GET DOWN.", 8], ["legs", "measure", "RUBBER LEGS AND TAILS", ""],
		["body", "wraps", "CHENILLE BODY", "", 6]],
	"midge": [["bead", "hold", "SLIDE THE BEAD ON", "HOLD SPACE."], ["body", "wraps", "THREAD BODY", "THAT'S ALL A MIDGE IS. THREAD.", 8],
		["rib", "wraps", "SILVER WIRE RIB", "", 5]],
	"bugger": [["tail", "measure", "MARABOU TAIL", "ONE SHANK LONG. IT BREATHES IN THE WATER."], ["body", "wraps", "CHENILLE BODY", "", 6],
		["hackle", "wraps", "PALMER THE HACKLE", "BACK TO FRONT. THE FIRST FLY HE TAUGHT YOU.", 5]],
	"sculpin": [["tail", "measure", "RABBIT STRIP", "TWO SHANKS LONG."], ["body", "wraps", "BODY", "", 5],
		["head", "wraps", "SPIN THE WOOL HEAD", "STACK IT, SPIN IT. CLIP IT FLAT LATER.", 6]],
	"cray": [["claws", "measure", "RABBIT CLAWS", ""], ["body", "wraps", "DUB THE BODY", "", 6], ["shell", "hold", "PULL THE SHELL OVER", "HOLD SPACE."]],
}

var fly: Dictionary
var hook := 14
var stages: Array = []
var si := 0
var st_t := 0.0
var t := 0.0
var scores: Array = []
var reveal := 0.0
var reveal_to := 0.0
var wraps := 0
var last_dir := 0
var last_wrap := -1.0
var intervals: Array = []
var measure := 0.0
var hold := 0.0
var msg := ""
var msg_t := 0.0
var finished := false
var quality := 0.0
var result := ""
var steady := 0.6
var snap_t := 0.0
var rng := RandomNumberGenerator.new()


func _init(f: Dictionary, hook_size: int, calm := 0.6) -> void:
	fly = f
	hook = hook_size
	steady = calm
	rng.randomize()
	stages = [["jaws", "hold", "SET THE HOOK IN THE VISE", "HOLD SPACE TO CLOSE THE JAWS."],
		["base", "wraps", "THREAD BASE", "LEFT, RIGHT, LEFT... AN EVEN BED OF THREAD.", 8]]
	for s in PLANS.get(f["kind"], PLANS["nymph"]):
		stages.append(s)
	stages.append(["whip", "wraps", "WHIP FINISH", "FIVE TURNS AT THE HEAD.", 5])
	stages.append(["cement", "cement", "A DROP OF CEMENT", "E TO SEAL THE HEAD."])
	_enter()


func _mat_count() -> int:
	return stages.size() - 4


func _enter() -> void:
	st_t = 0.0
	wraps = 0
	last_dir = 0
	last_wrap = -1.0
	intervals.clear()
	measure = 0.0
	hold = 0.0
	# how much of the fly this stage fills in
	var mats := _mat_count()
	if si <= 1:
		reveal_to = 0.0
	elif si >= stages.size() - 2:
		reveal_to = 1.0
	else:
		reveal_to = float(si - 1) / float(mats) * 0.96


func stage() -> Array:
	return stages[mini(si, stages.size() - 1)]


func update(delta: float, s: Synth) -> String:
	t += delta
	st_t += delta
	msg_t = maxf(0.0, msg_t - delta)
	snap_t = maxf(0.0, snap_t - delta)
	if Input.is_action_just_pressed("back"):
		return "cancel"
	if finished:
		if Input.is_action_just_pressed("act") and st_t > 0.6:
			return "done"
		return ""
	var st := stage()
	var press := Input.is_action_just_pressed("act") and st_t > 0.3
	var prev := 0.0 if si <= 1 else float(si - 2) / float(_mat_count()) * 0.96
	match st[1]:
		"hold":
			if Input.is_action_pressed("act") and st_t > 0.3:
				hold = minf(1.0, hold + delta * 0.8)
				if hold >= 1.0:
					if s: s.tick()
					_next(-1.0, "")
		"wraps":
			var n: int = st[4]
			var dir := 0
			if Input.is_action_just_pressed("left"):
				dir = -1
			elif Input.is_action_just_pressed("right"):
				dir = 1
			if dir != 0 and dir != last_dir and snap_t <= 0.0:
				if last_wrap >= 0.0:
					var iv := t - last_wrap
					if iv < 0.16:
						# rushed it: the thread parts
						snap_t = 1.2
						wraps = maxi(0, wraps - 2)
						scores.append(0.55)
						_say("TOO QUICK. THE THREAD BROKE. START IT AGAIN.")
						if s: s.tick()
						last_wrap = -1.0
						last_dir = 0
						return ""
					intervals.append(iv)
				last_dir = dir
				last_wrap = t
				wraps += 1
				if s: s.plip(0.06)
			reveal = lerpf(prev, reveal_to, clampf(float(wraps) / n, 0.0, 1.0)) if si > 1 else 0.0
			if (press and wraps >= 2) or wraps >= n + 3:
				var count_sc := clampf(1.0 - absf(wraps - n) * 0.15, 0.3, 1.0)
				var even := 1.0
				if intervals.size() >= 3:
					var mean := 0.0
					for v: float in intervals:
						mean += v
					mean /= intervals.size()
					var dev := 0.0
					for v: float in intervals:
						dev += absf(v - mean)
					dev /= intervals.size()
					even = clampf(1.0 - (dev / maxf(mean, 0.01) - 0.2) * 1.2, 0.4, 1.0)
				var sc := count_sc * 0.6 + even * 0.4
				var line := "EVEN AND TIGHT." if sc > 0.82 else ("A LITTLE LUMPY." if even < 0.7 else ("TOO MANY TURNS. BULKY." if wraps > n else "A BIT THIN."))
				_next(sc, line)
		"measure":
			var target := 0.62
			if Input.is_action_pressed("act") and st_t > 0.3:
				measure = minf(1.2, measure + delta * 0.32)
			if Input.is_action_just_released("act") and measure > 0.05:
				var sc := clampf(1.0 - maxf(0.0, absf(measure - target) - 0.04) / 0.25, 0.3, 1.0)
				reveal = reveal_to
				_next(sc, "RIGHT LENGTH." if sc > 0.82 else ("A LITTLE SHORT." if measure < target else "A LITTLE LONG."))
			else:
				reveal = lerpf(prev, reveal_to, clampf(measure / target, 0.0, 1.0) * 0.5)
		"cement":
			if Input.is_action_just_pressed("sip"):
				if s: s.plip(0.3)
				reveal = 1.0
				_next(-1.0, "DONE.")
			elif press:
				reveal = 1.0
				scores.append(0.8)
				_next(-1.0, "NO CEMENT. IT MAY UNRAVEL BY NOON.")
	return ""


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
	st_t = 0.0
	reveal = 1.0
	var tot := 0.0
	for v: float in scores:
		tot += v
	quality = tot / maxf(1.0, scores.size())
	if quality > 0.86:
		result = "HIS WOULD'VE BEEN NEATER. NOT BY MUCH."
	elif quality > 0.65:
		result = "A LITTLE SHAGGY. FISH DON'T MIND."
	else:
		result = "IT'LL FISH. PROBABLY."


func _say(text: String) -> void:
	msg = text
	msg_t = 2.8


# ================================================================== drawing
const SHANK := {20: 16, 18: 18, 16: 20, 14: 23, 12: 25, 10: 27, 8: 29, 6: 30, 4: 30}


## Where things are on the hook, in screen pixels (same geometry as the sprites).
func _geom() -> Dictionary:
	var tail_room: float = {"bugger": 15, "sculpin": 15, "cray": 11, "stone": 6}.get(fly["kind"], 6)
	var sh: float = minf(SHANK.get(int(fly["hook"]), 23), 44.0 - tail_room - 4.0)
	var gap := sh * 0.26 + 1.6
	var xb := (44.0 - sh - tail_room) / 2.0 + tail_room
	var y := 17.0 if int(fly["method"]) != 0 else 20.0
	var e: Array = KnotGame.EYES.get(fly["id"], [xb + sh + 0.9, y - 0.2])
	var origin := EYE - Vector2(e[0], e[1]) * SC
	return {"origin": origin, "bend": origin + Vector2(xb - gap * 0.5, y + gap * 0.5) * SC,
		"shank0": origin + Vector2(xb, y) * SC, "eye": EYE}


func draw(ci: CanvasItem) -> void:
	# lamp-lit close-up: a warm pool of light on a dark desk
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.045, 0.035, 0.04))
	for i in 24:
		var k := i / 23.0
		ci.draw_circle(Vector2(300, 100), lerpf(260.0, 20.0, k), Color(1.0, 0.74, 0.46, 0.012 + 0.006 * k))
	var g := _geom()
	var origin: Vector2 = g["origin"]
	var bend: Vector2 = g["bend"]
	# the vise: a stem rising from the desk, a collar, jaws tapering to the bend
	var steel := Color(0.40, 0.41, 0.45)
	var dark := Color(0.16, 0.16, 0.18)
	var hi := Color(0.78, 0.80, 0.84)
	var jaw_tip := bend + Vector2(2, 1)
	var collar := Vector2(bend.x - 60, bend.y + 58)
	ci.draw_rect(Rect2(collar.x - 7, collar.y, 14, H - collar.y), dark)
	ci.draw_rect(Rect2(collar.x - 5, collar.y, 4, H - collar.y), steel)
	ci.draw_rect(Rect2(collar.x - 4, collar.y, 1, H - collar.y), hi)
	Kit.fill(ci, PackedVector2Array([collar + Vector2(-12, -6), collar + Vector2(12, -6), collar + Vector2(12, 8), collar + Vector2(-12, 8)]), steel.darkened(0.2))
	ci.draw_line(collar + Vector2(-12, -6), collar + Vector2(12, -6), hi, 1.0)
	var dirv := (jaw_tip - collar).normalized()
	var nrm := dirv.orthogonal()
	var jaw := PackedVector2Array([collar + nrm * 9.0, collar - nrm * 9.0, jaw_tip - nrm * 2.0, jaw_tip + nrm * 2.0])
	Kit.fill(ci, jaw, steel)
	Kit.fill(ci, PackedVector2Array([collar + nrm * 9.0, collar + nrm * 3.0, jaw_tip, jaw_tip + nrm * 2.0]), steel.lightened(0.12))
	ci.draw_line(collar + nrm * 9.0, jaw_tip + nrm * 2.0, hi, 1.0)
	ci.draw_line(collar + dirv * 30.0 + nrm * 6.0, collar + dirv * 30.0 - nrm * 6.0, dark, 1.0)   # the seam between the jaws
	ci.draw_line(collar + dirv * 30.0, jaw_tip, dark, 1.0)
	var lever := collar + dirv * 22.0
	ci.draw_line(lever, lever + Vector2(-34, 22), steel.darkened(0.1), 3.0)
	ci.draw_line(lever, lever + Vector2(-34, 22), hi, 1.0)
	var hook := Bugs.tex("hookhi_" + fly["id"])
	var tex := Bugs.tex("flyhi_" + fly["id"])
	if tex:
		var sz := tex.get_size()
		ci.draw_texture(tex, origin, Color(0.75, 0.72, 0.70, 0.13))   # the ghost of the finished fly
		if hook:
			ci.draw_texture(hook, origin)
		var rw := floorf(clampf(reveal, 0.0, 1.0) * sz.x)
		if rw > 0.5:
			ci.draw_texture_rect_region(tex, Rect2(origin, Vector2(rw, sz.y)), Rect2(0, 0, rw, sz.y))
		# the thread and bobbin, hanging from where you're working
		var st := stage()
		var wx := clampf(origin.x + maxf(reveal, 0.05) * sz.x, (g["shank0"] as Vector2).x, EYE.x - 6)
		if st[0] == "whip":
			wx = EYE.x - 8
		var swing := sin(t * 1.1) * 3.0
		if st[1] == "wraps" and last_wrap >= 0.0:
			swing += sin(minf(1.0, (t - last_wrap) * 4.0) * PI) * 9.0 * last_dir
		var top := Vector2(wx, EYE.y + 1)
		var bob := Vector2(wx + swing, EYE.y + 46)
		var thread := Color(0.80, 0.16, 0.14)
		if snap_t <= 0.0:
			ci.draw_line(top, bob, thread, 1.0)
			# bobbin: a steel tube and the spool behind it
			ci.draw_line(bob, bob + Vector2(swing * 0.05, 16), Color(0.70, 0.70, 0.74), 2.0)
			Kit.fill(ci, PackedVector2Array([bob + Vector2(-6, 16), bob + Vector2(6, 16), bob + Vector2(6, 26), bob + Vector2(-6, 26)]), thread.darkened(0.25))
			ci.draw_line(bob + Vector2(-6, 18), bob + Vector2(6, 18), thread.lightened(0.2), 1.0)
			ci.draw_line(bob + Vector2(-8, 15), bob + Vector2(-8, 28), Color(0.60, 0.60, 0.64), 1.0)
			ci.draw_line(bob + Vector2(8, 15), bob + Vector2(8, 28), Color(0.60, 0.60, 0.64), 1.0)
		else:
			ci.draw_line(top, top + Vector2(-3, 14), thread, 1.0)
		if st[1] == "measure":
			var mlen := measure * 90.0
			var target := 0.62 * 90.0
			var up: bool = st[0] in ["post", "wing"]
			var from := Vector2(wx, EYE.y - (10.0 if up else 0.0))
			var mdir := Vector2(-0.35, -1).normalized() if up else Vector2(-1, 0)
			for k in 5:
				var off := mdir.orthogonal() * (k - 2) * 0.8
				ci.draw_line(from + off, from + off + mdir * mlen * (0.92 + 0.02 * k), Color(0.86, 0.80, 0.68, 0.8), 1.0)
			var tp := from + mdir * target
			ci.draw_line(tp + mdir.orthogonal() * 6.0, tp - mdir.orthogonal() * 6.0, Color(0.55, 0.92, 0.62, 0.7), 1.0)
	_ui(ci)


func _ui(ci: CanvasItem) -> void:
	var cream := Color(1.0, 0.93, 0.84)
	var dim := Color(0.85, 0.78, 0.82, 0.75)
	PixelFont.draw(ci, Vector2(14, 12), "#%d %s" % [hook, fly["name"]], cream, 2)
	for i in stages.size():
		var c := Vector2(W - 16 - (stages.size() - 1 - i) * 9, 16)
		var col := Color(0.55, 0.92, 0.62) if i < si or finished else (cream if i == si else Color(1, 1, 1, 0.2))
		ci.draw_circle(c, 2.0, col)
	var r := Rect2(70, 210, 340, 48)
	ci.draw_rect(r, Color(0.05, 0.04, 0.06, 0.82))
	ci.draw_rect(r, Color(1, 0.9, 0.8, 0.15), false, 1.0)
	if finished:
		PixelFont.draw(ci, r.position + Vector2(10, 8), "%s  -  %d%%" % [result, int(round(quality * 100.0))], cream)
		PixelFont.draw(ci, r.position + Vector2(10, 22), "SPACE - INTO THE BOX", Color(0.55, 0.92, 0.62), 1, false)
		return
	var st := stage()
	PixelFont.draw(ci, r.position + Vector2(10, 7), st[2], cream)
	PixelFont.draw(ci, r.position + Vector2(10, 18), st[3], dim, 1, false)
	match st[1]:
		"wraps":
			PixelFont.draw(ci, r.position + Vector2(10, 29), "< > ALTERNATE, UNHURRIED.  %d / %d  .  SPACE WHEN DONE" % [wraps, st[4]], dim, 1, false)
		"measure":
			PixelFont.draw(ci, r.position + Vector2(10, 29), "HOLD SPACE TO LAY IT IN. LET GO AT THE MARK.", dim, 1, false)
		"hold":
			ci.draw_rect(Rect2(r.position.x + 10, r.position.y + 30, 120.0 * hold, 4), Color(0.85, 0.6, 0.4))
	if msg_t > 0.0:
		PixelFont.draw(ci, r.position + Vector2(10, 38), msg, Color(0.55, 0.92, 0.62, minf(1.0, msg_t)), 1, false)
	PixelFont.draw(ci, Vector2(14, H - 9), "ESC  PUT IT DOWN", Color(1, 1, 1, 0.3), 1, false)
