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
func draw(ci: CanvasItem) -> void:
	# lamp-lit close-up
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.06, 0.045, 0.05))
	Paint.glow(ci, Vector2(300, 110), 220, Color(1.0, 0.75, 0.45, 0.16), 8)
	# the vise: jaws come in from the lower left, holding the hook at the bend
	var e: Array = KnotGame.EYES.get(fly["id"], [36.0, 17.0])
	var origin := EYE - Vector2(e[0], e[1]) * SC
	var tex := Bugs.tex("fly_" + fly["id"])
	var steel := Color(0.36, 0.36, 0.40)
	Kit.fill(ci, PackedVector2Array([Vector2(60, 270), Vector2(110, 270), origin + Vector2(70, 120), origin + Vector2(58, 112)]), steel.darkened(0.3))
	Kit.fill(ci, PackedVector2Array([origin + Vector2(40, 110), origin + Vector2(74, 110), origin + Vector2(80, 128), origin + Vector2(44, 132)]), steel)
	ci.draw_line(origin + Vector2(40, 110), origin + Vector2(74, 110), Color(0.8, 0.8, 0.85), 1.0)
	if tex:
		var sz := tex.get_size()
		ci.draw_set_transform(origin, 0.0, Vector2(SC, SC))
		# the ghost of the finished fly
		ci.draw_texture(tex, Vector2.ZERO, Color(0.55, 0.55, 0.60, 0.16))
		# what's been tied so far, tail to eye
		var rw := clampf(reveal, 0.0, 1.0) * sz.x
		if rw > 0.5:
			ci.draw_texture_rect_region(tex, Rect2(0, 0, rw, sz.y), Rect2(0, 0, rw, sz.y))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# bare steel where nothing's tied yet
		var shank_x0 := origin.x + reveal * sz.x * SC
		if shank_x0 < EYE.x - 2:
			ci.draw_line(Vector2(shank_x0, EYE.y + 2), EYE + Vector2(-3, 2), Color(0.70, 0.70, 0.75), 2.0)
		ci.draw_arc(EYE, 4, 0, TAU, 16, Color(0.75, 0.75, 0.80), 1.5)
		# the thread and bobbin, hanging from where you're working
		var st := stage()
		var wx := clampf(origin.x + maxf(reveal, 0.05) * sz.x * SC, origin.x + 40, EYE.x - 6)
		if st[0] == "whip":
			wx = EYE.x - 10
		var swing := sin(t * 1.1) * 4.0
		if st[1] == "wraps" and last_wrap >= 0.0:
			swing += sin(minf(1.0, (t - last_wrap) * 4.0) * PI) * 10.0 * last_dir
		var bob := Vector2(wx + swing, EYE.y + 80)
		if snap_t <= 0.0:
			ci.draw_line(Vector2(wx, EYE.y + 4), bob, Color(0.85, 0.20, 0.18, 0.9), 1.0)
			ci.draw_rect(Rect2(bob.x - 3, bob.y, 6, 10), Color(0.80, 0.80, 0.84))
			ci.draw_rect(Rect2(bob.x - 1, bob.y + 10, 2, 18), Color(0.55, 0.55, 0.60))
		else:
			ci.draw_line(Vector2(wx, EYE.y + 4), Vector2(wx - 4, EYE.y + 20), Color(0.85, 0.20, 0.18, 0.9), 1.0)
		if st[1] == "measure":
			var mlen := measure * 90.0
			var target := 0.62 * 90.0
			var y := EYE.y - (18.0 if st[0] in ["post", "wing"] else -2.0)
			var from := Vector2(wx, y)
			var dirv := Vector2(-1, 0) if not st[0] in ["post", "wing"] else Vector2(-0.4, -1).normalized()
			ci.draw_line(from, from + dirv * mlen, Color(0.85, 0.80, 0.70), 2.0)
			var tp := from + dirv * target
			ci.draw_line(tp + dirv.orthogonal() * 5.0, tp - dirv.orthogonal() * 5.0, Color(0.55, 0.92, 0.62, 0.6), 1.0)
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
