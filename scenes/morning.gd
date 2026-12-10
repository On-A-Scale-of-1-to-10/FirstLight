extends GameScene
## 5:12 AM. Wake up, pull a shot. Each step is a gentle timing beat; the
## espresso quality becomes "calm", which widens the casting window later.

enum P { WAKE, OPEN, GRIND, TAMP, PULL, RESULT, SIP }

const WIN := Rect2(52, 44, 120, 88)

var phase := P.WAKE
var phase_t := 0.0
var dose := 0.0
var tamp_pos := 0.0
var grind_score := -1.0
var tamp_score := -1.0
var pull_score := -1.0
var shot_s := 0.0
var pulling := false
var feedback := ""
var result_text := ""
var espresso := 0.0
var sky: ColorRect


func _ready() -> void:
	make_bg()
	sky = make_sky(WIN, 0.82, 0.22)
	make_fg()
	if synth():
		synth().set_mode(Synth.Mode.KITCHEN)


func _set_phase(p: int) -> void:
	phase = p
	phase_t = 0.0


func _process(delta: float) -> void:
	time += delta
	phase_t += delta
	set_sky(sky, 0.22 + time * 0.002)
	var pressed := Input.is_action_just_pressed("act")
	var held := Input.is_action_pressed("act")
	var released := Input.is_action_just_released("act")
	var s := synth()

	match phase:
		P.WAKE:
			if pressed:
				_set_phase(P.OPEN)
		P.OPEN:
			if phase_t > 2.4:
				_set_phase(P.GRIND)
		P.GRIND:
			if held and phase_t > 0.2:
				dose = minf(24.0, dose + delta * 4.2)
			if s:
				s.grinder = 1.0 if held and dose < 24.0 else 0.0
			if (released and dose > 3.0) or dose >= 24.0:
				var err := absf(dose - 18.0)
				grind_score = clampf(1.0 - maxf(0.0, err - 0.4) / 3.0, 0.0, 1.0)
				feedback = "%.1f G. %s" % [dose, _grade(grind_score, "DIALED IN.", "CLOSE ENOUGH.", "HM. THAT'LL DO.")]
				if s:
					s.grinder = 0.0
				_set_phase(P.TAMP)
		P.TAMP:
			tamp_pos = sin(phase_t * 2.4)
			if pressed and phase_t > 0.3:
				tamp_score = clampf(1.0 - maxf(0.0, absf(tamp_pos) - 0.12) / 0.6, 0.0, 1.0)
				feedback = "TAMP: " + _grade(tamp_score, "LEVEL AND FIRM.", "A LITTLE UNEVEN.", "CHANNELING, PROBABLY.")
				_set_phase(P.PULL)
		P.PULL:
			if held and phase_t > 0.2:
				pulling = true
			if pulling:
				shot_s += delta * 3.5
				if s:
					s.machine = 1.0
			if pulling and (not held or shot_s > 45.0) and shot_s > 2.0:
				pulling = false
				if s:
					s.machine = 0.0
				var off := 0.0
				if shot_s < 25.0:
					off = 25.0 - shot_s
				elif shot_s > 30.0:
					off = shot_s - 30.0
				pull_score = clampf(1.0 - off / 10.0, 0.0, 1.0)
				espresso = (grind_score + tamp_score + pull_score * 1.5) / 3.5
				if espresso > 0.85:
					result_text = "SYRUPY. BRIGHT. A PERFECT SHOT."
				elif espresso > 0.65:
					result_text = "BALANCED. A GOOD WAY TO START."
				elif espresso > 0.4:
					result_text = "A LITTLE SOUR. STILL, IT'S COFFEE."
				else:
					result_text = "BITTER AND THIN. THE CREEK WON'T MIND."
				var st := game_state()
				st["espresso"] = espresso
				st["calm"] = 0.45 + 0.55 * espresso
				feedback = "%d SECONDS. " % int(shot_s) + _grade(pull_score, "RIGHT ON TIME.", "CLOSE.", "OFF THE MARK.")
				_set_phase(P.RESULT)
		P.RESULT:
			if pressed and phase_t > 0.6:
				_set_phase(P.SIP)
		P.SIP:
			if pressed and phase_t > 1.0:
				done.emit("drive")
	bg.queue_redraw()
	fg.queue_redraw()


func _grade(v: float, a: String, b: String, c: String) -> String:
	if v > 0.8:
		return a
	if v > 0.45:
		return b
	return c


# ------------------------------------------------------------------ drawing
func _draw_bg() -> void:
	var ci := bg
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.12, 0.09, 0.19))
	for x in range(0, W, 24):
		ci.draw_rect(Rect2(x, 0, 1, 180), Color(0.08, 0.06, 0.13))
	# warm pool from the pendant lamp
	Paint.glow(ci, Vector2(300, 60), 190, Color(1.0, 0.62, 0.35, 0.35), 8)


func _draw_fg() -> void:
	var ci := fg
	var flick := 0.95 + 0.05 * sin(time * 9.0) * sin(time * 3.3)

	# --- window: distant ridges & a frame
	var wr := Rect2(WIN.position, WIN.size)
	Paint.hills(ci, int(wr.position.x), int(wr.end.x), 30.0, 118, 22, 0.05, 2.0, Color(0.16, 0.10, 0.26), wr.end.y)
	Paint.hills(ci, int(wr.position.x), int(wr.end.x), 90.0, 128, 10, 0.08, 5.0, Color(0.09, 0.06, 0.15), wr.end.y)
	for i in 12:
		Paint.pine(ci, wr.position.x + 6 + i * 10 + Paint.h1(i) * 4, wr.end.y, 8 + Paint.h1(i + 3) * 8, Color(0.06, 0.04, 0.10), Color(0, 0, 0, 0))
	var wood := Color(0.30, 0.19, 0.18)
	ci.draw_rect(Rect2(wr.position.x - 4, wr.position.y - 4, wr.size.x + 8, 4), wood)
	ci.draw_rect(Rect2(wr.position.x - 4, wr.end.y, wr.size.x + 8, 5), wood.lightened(0.1))
	ci.draw_rect(Rect2(wr.position.x - 4, wr.position.y, 4, wr.size.y), wood)
	ci.draw_rect(Rect2(wr.end.x, wr.position.y, 4, wr.size.y), wood)
	ci.draw_rect(Rect2(wr.position.x + wr.size.x / 2 - 1, wr.position.y, 3, wr.size.y), wood)
	ci.draw_rect(Rect2(wr.position.x, wr.position.y + 40, wr.size.x, 2), wood)
	# plant on the sill
	ci.draw_rect(Rect2(68, 128, 10, 8), Color(0.55, 0.30, 0.22))
	for i in 7:
		var a := -PI * 0.5 + (i - 3) * 0.35 + sin(time * 0.8 + i) * 0.04
		ci.draw_line(Vector2(73, 128), Vector2(73, 128) + Vector2.from_angle(a) * (8 + (i % 3) * 3), Color(0.30, 0.45, 0.28))

	# --- shelf with mugs
	ci.draw_rect(Rect2(386, 70, 80, 3), wood)
	for i in 3:
		var mx := 394 + i * 22
		ci.draw_rect(Rect2(mx, 60, 10, 10), [Color(0.80, 0.50, 0.40), Color(0.45, 0.55, 0.65), Color(0.85, 0.80, 0.70)][i])
		ci.draw_rect(Rect2(mx + 10, 62, 2, 5), Color(0.2, 0.15, 0.2))

	# --- counter
	ci.draw_rect(Rect2(0, 178, W, 92), Color(0.15, 0.10, 0.18))
	ci.draw_rect(Rect2(0, 178, W, 5), Color(0.50, 0.32, 0.24))
	ci.draw_rect(Rect2(0, 178, W, 1), Color(0.85, 0.60, 0.42))
	for x in range(10, W, 80):
		ci.draw_rect(Rect2(x, 192, 70, 70), Color(0.11, 0.08, 0.14))
		ci.draw_rect(Rect2(x + 58, 222, 6, 2), Color(0.55, 0.45, 0.40))

	_draw_cat(ci)
	_draw_grinder(ci)
	_draw_machine(ci)

	# --- lamp
	ci.draw_line(Vector2(300, 0), Vector2(300, 30), Color(0.08, 0.06, 0.1))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(292, 30), Vector2(308, 30), Vector2(314, 40), Vector2(286, 40)]), Color(0.18, 0.14, 0.12))
	ci.draw_rect(Rect2(296, 40, 8, 2), Color(1.0, 0.85, 0.55))
	Paint.glow(ci, Vector2(300, 44), 26, Color(1.0, 0.8, 0.5, 0.5 * flick), 5)

	_draw_ui(ci)

	# --- waking up
	if phase == P.WAKE:
		ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.04))
		if fmod(time, 1.0) < 0.6:
			PixelFont.draw_centered(ci, W / 2.0, 110, "5:12 AM", Color(1.0, 0.35, 0.3), 4)
		PixelFont.draw_centered(ci, W / 2.0, 160, "SPACE - WAKE UP", Color(1, 1, 1, 0.6))
	elif phase == P.OPEN:
		var k := Paint.ease_out(phase_t / 2.2)
		var lid := (H / 2.0) * (1.0 - k)
		# a sleepy blink halfway through
		if phase_t > 0.7 and phase_t < 1.0:
			lid = H / 2.0 * 0.8
		ci.draw_rect(Rect2(0, 0, W, lid), Color(0.02, 0.01, 0.04))
		ci.draw_rect(Rect2(0, H - lid, W, lid), Color(0.02, 0.01, 0.04))


func _draw_cat(ci: CanvasItem) -> void:
	var b := 1.0 + 0.6 * sin(time * 1.6)
	var c := Color(0.42, 0.36, 0.44)
	var rim := Color(0.95, 0.70, 0.55)
	Paint.ellipse(ci, Vector2(208, 172 - b * 0.5), 13, 6 + b * 0.5, c)
	Paint.ellipse(ci, Vector2(194, 170), 5, 4, c)
	ci.draw_rect(Rect2(190, 165, 2, 2), c)
	ci.draw_rect(Rect2(196, 165, 2, 2), c)
	ci.draw_rect(Rect2(192, 170, 2, 1), Color(0.15, 0.1, 0.15))
	ci.draw_rect(Rect2(196, 170, 2, 1), Color(0.15, 0.1, 0.15))
	ci.draw_rect(Rect2(203, 166 - b * 0.5, 14, 1), rim)
	ci.draw_rect(Rect2(218, 176, 6, 2), c)


func _draw_grinder(ci: CanvasItem) -> void:
	var shake := 1.0 if phase == P.GRIND and Input.is_action_pressed("act") and int(time * 30.0) % 2 == 0 else 0.0
	var o := Vector2(372 + shake, 112)
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(2, 0), o + Vector2(28, 0), o + Vector2(24, 20), o + Vector2(6, 20)]), Color(0.55, 0.45, 0.50, 0.55))
	var beans := clampf(1.0 - dose / 40.0, 0.4, 1.0)
	for i in 30:
		var bx := 6 + Paint.h1(i) * 18
		var by := 20 - Paint.h1(i + 40) * 16 * beans
		ci.draw_rect(Rect2(o.x + bx, o.y + by, 2, 1), Color(0.35, 0.20, 0.12))
	ci.draw_rect(Rect2(o.x, o.y + 20, 30, 46), Color(0.13, 0.11, 0.14))
	ci.draw_rect(Rect2(o.x, o.y + 20, 1, 46), Color(0.85, 0.60, 0.45))
	ci.draw_rect(Rect2(o.x + 12, o.y + 40, 8, 4), Color(0.25, 0.22, 0.25))
	# dosing cup
	ci.draw_rect(Rect2(o.x + 9, o.y + 54, 12, 10), Color(0.55, 0.55, 0.60))
	var fill := clampf(dose / 24.0, 0.0, 1.0) * 8.0
	ci.draw_rect(Rect2(o.x + 10, o.y + 63 - fill, 10, fill), Color(0.28, 0.16, 0.10))
	if shake > 0.0 or (phase == P.GRIND and Input.is_action_pressed("act")):
		for i in 4:
			ci.draw_rect(Rect2(o.x + 14 + Paint.h1(i + time) * 3, o.y + 45 + fmod(time * 40.0 + i * 3, 9), 1, 1), Color(0.35, 0.2, 0.12))


func _draw_machine(ci: CanvasItem) -> void:
	var o := Vector2(262, 104)
	var steel := Color(0.46, 0.46, 0.56)
	ci.draw_rect(Rect2(o.x, o.y, 92, 74), steel.darkened(0.25))
	ci.draw_rect(Rect2(o.x + 2, o.y + 2, 88, 40), steel)
	ci.draw_rect(Rect2(o.x + 2, o.y + 2, 1, 70), Color(0.95, 0.80, 0.70))
	ci.draw_rect(Rect2(o.x, o.y - 4, 92, 4), steel.darkened(0.45))
	# gauges
	for gi in 2:
		var gc := o + Vector2(24 + gi * 20, 16)
		ci.draw_circle(gc, 6, Color(0.9, 0.88, 0.82))
		ci.draw_circle(gc, 6, Color(0.2, 0.2, 0.25), false, 1.0)
		var pr := 0.15
		if gi == 1:
			pr = 0.75 if pulling else 0.1
		else:
			pr = 0.55 + 0.03 * sin(time)
		var a := PI * 0.75 + pr * PI * 1.5
		ci.draw_line(gc, gc + Vector2.from_angle(a) * 5, Color(0.7, 0.15, 0.15))
	# lever light
	ci.draw_rect(Rect2(o.x + 70, o.y + 12, 4, 4), Color(1.0, 0.45, 0.3) if pulling else Color(0.4, 0.2, 0.2))
	# group + portafilter
	ci.draw_rect(Rect2(o.x + 38, o.y + 42, 16, 10), Color(0.70, 0.70, 0.78))
	ci.draw_rect(Rect2(o.x + 36, o.y + 52, 20, 4), Color(0.60, 0.60, 0.68))
	ci.draw_rect(Rect2(o.x + 56, o.y + 53, 22, 3), Color(0.10, 0.08, 0.10))
	# drip tray + glass
	ci.draw_rect(Rect2(o.x + 20, o.y + 70, 56, 4), Color(0.30, 0.30, 0.36))
	var g := Rect2(o.x + 40, o.y + 60, 12, 10)
	var fill := clampf(shot_s / 30.0, 0.0, 1.1) * 8.0
	if fill > 0.0:
		ci.draw_rect(Rect2(g.position.x + 1, g.end.y - fill, 10, fill), Color(0.24, 0.12, 0.06))
		ci.draw_rect(Rect2(g.position.x + 1, g.end.y - fill, 10, 1), Color(0.80, 0.55, 0.32))
	ci.draw_rect(g, Color(0.85, 0.90, 1.0, 0.45), false, 1.0)
	if pulling and shot_s > 3.0:
		var top := o.y + 56
		var wob := 1.0 if int(time * 20.0) % 3 == 0 else 0.0
		ci.draw_rect(Rect2(o.x + 45 + wob, top, 1, g.end.y - fill - top), Color(0.45, 0.25, 0.12))
		ci.draw_rect(Rect2(o.x + 47, top, 1, g.end.y - fill - top), Color(0.55, 0.32, 0.15))
	# steam in the SIP phase
	if phase == P.RESULT or phase == P.SIP:
		for i in 5:
			var k := fmod(time * 0.4 + i * 0.2, 1.0)
			var sx := g.position.x + 5 + sin(time * 2.0 + i * 2.0) * 3.0 * k
			ci.draw_rect(Rect2(sx, g.position.y - 2 - k * 22, 1, 2), Color(1, 1, 1, 0.35 * (1.0 - k)))


func _draw_ui(ci: CanvasItem) -> void:
	if phase == P.WAKE or phase == P.OPEN:
		return
	var r := Rect2(103, 198, 274, 52)
	panel(ci, r)
	var x := r.position.x + 8
	var y := r.position.y + 7
	var cream := Color(1.0, 0.9, 0.8)
	var dim := Color(0.85, 0.75, 0.85, 0.75)
	var good := Color(0.6, 0.9, 0.7)
	match phase:
		P.GRIND:
			PixelFont.draw(ci, Vector2(x, y), "1. GRIND", cream)
			PixelFont.draw(ci, Vector2(x, y + 10), "HOLD SPACE. RELEASE AT 18 GRAMS.", dim)
			_bar(ci, Rect2(x, y + 24, 200, 5), dose / 24.0, 18.0 / 24.0, 0.6 / 24.0)
			PixelFont.draw(ci, Vector2(x + 208, y + 23), "%.1fG" % dose, cream)
		P.TAMP:
			PixelFont.draw(ci, Vector2(x, y), "2. TAMP", cream)
			PixelFont.draw(ci, Vector2(x, y + 10), "PRESS SPACE WHEN IT'S LEVEL.", dim)
			ci.draw_rect(Rect2(x, y + 24, 200, 5), Color(0.2, 0.15, 0.25))
			ci.draw_rect(Rect2(x + 100 - 12, y + 24, 24, 5), Color(0.35, 0.6, 0.45))
			ci.draw_rect(Rect2(x + 100 + tamp_pos * 96 - 1, y + 22, 2, 9), cream)
		P.PULL:
			PixelFont.draw(ci, Vector2(x, y), "3. PULL THE SHOT", cream)
			PixelFont.draw(ci, Vector2(x, y + 10), "HOLD SPACE. LET GO AT 25-30 SECONDS.", dim)
			_bar(ci, Rect2(x, y + 24, 200, 5), shot_s / 45.0, 27.5 / 45.0, 2.5 / 45.0)
			PixelFont.draw(ci, Vector2(x + 208, y + 23), "0:%02d" % int(shot_s), cream)
		P.RESULT:
			PixelFont.draw(ci, Vector2(x, y), result_text, cream)
			PixelFont.draw(ci, Vector2(x, y + 10), feedback, dim)
			PixelFont.draw(ci, Vector2(x, y + 26), "SPACE - SIP", good)
		P.SIP:
			PixelFont.draw(ci, Vector2(x, y), "WARM HANDS. STEADY HANDS.", cream)
			PixelFont.draw(ci, Vector2(x, y + 10), "THE SKY IS GOING PURPLE.", dim)
			PixelFont.draw(ci, Vector2(x, y + 26), "SPACE - GRAB THE KEYS", good)
	if feedback != "" and phase in [P.TAMP, P.PULL]:
		PixelFont.draw(ci, Vector2(x, y + 36), feedback, good)


func _bar(ci: CanvasItem, r: Rect2, v: float, mark: float, tol: float) -> void:
	ci.draw_rect(r, Color(0.2, 0.15, 0.25))
	ci.draw_rect(Rect2(r.position.x + (mark - tol) * r.size.x, r.position.y, tol * 2.0 * r.size.x, r.size.y), Color(0.35, 0.6, 0.45))
	ci.draw_rect(Rect2(r.position, Vector2(clampf(v, 0.0, 1.0) * r.size.x, r.size.y)), Color(0.85, 0.6, 0.4, 0.85))
