class_name LunchView
extends RefCounted
## Noon on the tailgate. The river below, a sandwich in wax paper, a second one
## you packed out of habit, the thermos, and his folding chair set up beside the
## truck. Eat when you want. Pour coffee. Check the phone. Nothing happens, and
## that's the point.
##
## E bite   hold SPACE pour   UP the phone   ESC back to the water

const W := 480.0
const H := 270.0

var t := 0.0
var bites := 0
var cup := 0.0
var pouring := false
var phone_t := 0.0
var rings: Array = []
var thought := 0
var thought_t := 4.0
var first := true
var vehicle_col := Color(0.30, 0.31, 0.36)
var river_name := ""
var rng := RandomNumberGenerator.new()


func _init(ctx: Dictionary) -> void:
	rng.randomize()
	first = not ctx.get("ate", false)
	river_name = ctx.get("river", "")
	thought = 0 if first else rng.randi_range(2, Thoughts.LUNCH.size() - 1)
	bites = 0 if first else 6
	vehicle_col = {"tacoma": Color(0.30, 0.31, 0.36), "oldtruck": Color(0.50, 0.22, 0.18),
		"subaru": Color(0.22, 0.34, 0.27), "van": Color(0.70, 0.42, 0.20)}.get(ctx.get("vehicle", "tacoma"), Color(0.3, 0.31, 0.36))


func update(delta: float, s: Synth) -> String:
	t += delta
	phone_t = maxf(0.0, phone_t - delta)
	thought_t -= delta
	if thought_t <= -10.0:
		thought = (thought + 1) % Thoughts.LUNCH.size()
		thought_t = rng.randf_range(9.0, 15.0)
	if rng.randf() < delta * 0.25:
		rings.append({"p": Vector2(rng.randf_range(60, 420), rng.randf_range(152, 172)), "t": 0.0})
		if s and rng.randf() < 0.5:
			s.plip(0.15)
	for r in rings:
		r["t"] += delta
	rings = rings.filter(func(r): return r["t"] < 3.0)
	if Input.is_action_just_pressed("back") and t > 0.8:
		return "done"
	if Input.is_action_just_pressed("sip") and bites < 6:
		bites += 1
		if s:
			s.tick()
	pouring = Input.is_action_pressed("act") and t > 0.5 and cup < 1.0
	if pouring:
		cup = minf(1.0, cup + delta * 0.35)
	if Input.is_action_just_pressed("up"):
		phone_t = 4.0
	return ""


func draw(ci: CanvasItem, glow: float) -> void:
	var top := Color(0.36, 0.40, 0.62).lerp(Color(0.62, 0.72, 0.86), glow)
	var low := Color(0.80, 0.62, 0.66).lerp(Color(0.88, 0.86, 0.80), glow)
	for y in range(0, 124, 4):
		ci.draw_rect(Rect2(0, y, W, 4), top.lerp(low, y / 124.0))
	var rim := Color(1, 0.9, 0.8, 0.3)
	Paint.hills(ci, 0, int(W), 30.0, 112, 26, 0.011, 1.7, Color(0.42, 0.40, 0.55).lerp(Color(0.52, 0.56, 0.62), glow), 150, rim)
	Paint.hills(ci, 0, int(W), 200.0, 128, 12, 0.02, 3.3, Color(0.24, 0.26, 0.30), 150)
	for i in 40:
		Paint.pine(ci, i * 12.5 + Paint.h1(i) * 7.0, 146, 12.0 + Paint.h1(i + 4) * 16.0, Color(0.13, 0.16, 0.15), rim)
	ci.draw_rect(Rect2(0, 145, W, 6), Color(0.22, 0.26, 0.20))
	# the river, bright with noon
	var water := Color(0.55, 0.62, 0.70).lerp(Color(0.72, 0.80, 0.86), glow)
	ci.draw_rect(Rect2(0, 151, W, 26), water)
	for i in 50:
		var x := fposmod(Paint.h1(i * 3.3) * W + t * (8.0 + Paint.h1(i) * 10.0), W)
		var y := 153.0 + Paint.h1(i * 1.9) * 22.0
		ci.draw_rect(Rect2(floorf(x), y, 3 + Paint.h1(i) * 7.0, 1), Color(1, 1, 1, 0.25 + 0.2 * sin(t * 2.0 + i)))
	for r in rings:
		var k: float = r["t"] / 3.0
		ci.draw_arc(r["p"], 2.0 + k * 14.0, 0, TAU, 20, Color(1, 1, 1, 0.5 * (1.0 - k)), 1.0)
	ci.draw_rect(Rect2(0, 177, W, 30), Color(0.30, 0.34, 0.22).lerp(Color(0.42, 0.46, 0.28), glow))
	for i in 120:
		var gx := Paint.h1(i * 2.7) * W
		var gh := 3.0 + Paint.h1(i) * 6.0
		ci.draw_rect(Rect2(gx, 190 - gh + Paint.h1(i + 3) * 14.0, 1, gh), Color(0.24, 0.28, 0.16))
	# his chair, set up, facing the water
	var cx := 412.0
	var cc := Color(0.16, 0.22, 0.18).lerp(Color(0.24, 0.32, 0.26), glow)
	var leg := Color(0.50, 0.50, 0.54)
	Paint.ellipse(ci, Vector2(cx + 4, 204), 26, 3, Color(0, 0, 0, 0.2))
	ci.draw_line(Vector2(cx - 22, 204), Vector2(cx + 18, 168), leg, 2.0)
	ci.draw_line(Vector2(cx + 18, 204), Vector2(cx - 22, 168), leg, 2.0)
	Kit.fill(ci, PackedVector2Array([Vector2(cx - 24, 166), Vector2(cx + 20, 166), Vector2(cx + 16, 176), Vector2(cx - 20, 176)]), cc)
	Kit.fill(ci, PackedVector2Array([Vector2(cx - 24, 140), Vector2(cx - 18, 140), Vector2(cx - 18, 170), Vector2(cx - 24, 168)]), leg.darkened(0.2))
	Kit.fill(ci, PackedVector2Array([Vector2(cx - 22, 140), Vector2(cx + 14, 142), Vector2(cx + 12, 160), Vector2(cx - 22, 160)]), cc.lightened(0.04))
	ci.draw_line(Vector2(cx + 20, 160), Vector2(cx + 22, 172), leg, 2.0)
	ci.draw_line(Vector2(cx - 24, 158), Vector2(cx + 22, 158), leg, 1.0)
	# the tailgate
	var tg := vehicle_col.darkened(0.2)
	ci.draw_rect(Rect2(0, 204, W, 66), Color(0.10, 0.10, 0.11))
	for x in range(0, int(W), 14):
		ci.draw_rect(Rect2(x, 204, 7, 66), Color(0.13, 0.13, 0.14))
	ci.draw_rect(Rect2(0, 204, W, 4), tg)
	ci.draw_rect(Rect2(0, 204, W, 1), tg.lightened(0.4))
	# the sandwich, eaten bite by bite
	var sp := Vector2(150, 236)
	Kit.fill(ci, PackedVector2Array([sp + Vector2(-30, 10), sp + Vector2(34, 12), sp + Vector2(30, -6), sp + Vector2(-26, -8)]), Color(0.92, 0.90, 0.84))
	var left := 1.0 - bites / 6.0
	if left > 0.0:
		var w := 40.0 * left
		ci.draw_rect(Rect2(sp.x - 20, sp.y - 6, w, 10), Color(0.82, 0.66, 0.42))
		ci.draw_rect(Rect2(sp.x - 20, sp.y - 2, w, 2), Color(0.50, 0.68, 0.32))
		ci.draw_rect(Rect2(sp.x - 20, sp.y, w, 1), Color(0.85, 0.45, 0.42))
		for b in 3:
			if w > 4:
				ci.draw_circle(Vector2(sp.x - 20 + w, sp.y - 4 + b * 4), 2.0, Color(0.92, 0.90, 0.84))
	else:
		for c in 5:
			ci.draw_rect(Rect2(sp.x - 18 + Paint.h1(c) * 30.0, sp.y + Paint.h1(c + 7) * 6.0 - 2, 1, 1), Color(0.75, 0.6, 0.4))
	# the other one, still wrapped
	var op := Vector2(232, 232)
	ci.draw_rect(Rect2(op.x - 20, op.y - 8, 40, 16), Color(0.93, 0.91, 0.86))
	ci.draw_line(Vector2(op.x - 20, op.y), Vector2(op.x + 20, op.y), Color(0.80, 0.78, 0.72), 1.0)
	ci.draw_line(Vector2(op.x, op.y - 8), Vector2(op.x, op.y + 8), Color(0.80, 0.78, 0.72), 1.0)
	# thermos and its cup-lid
	var th := Vector2(318, 238)
	ci.draw_rect(Rect2(th.x - 8, th.y - 34, 16, 36), Color(0.28, 0.44, 0.32))
	ci.draw_rect(Rect2(th.x - 8, th.y - 34, 3, 36), Color(0.45, 0.62, 0.48))
	ci.draw_rect(Rect2(th.x - 6, th.y - 40, 12, 6), Color(0.15, 0.15, 0.16))
	var cp := Vector2(352, 244)
	ci.draw_rect(Rect2(cp.x - 8, cp.y - 10, 16, 12), Color(0.28, 0.44, 0.32))
	Paint.ellipse(ci, Vector2(cp.x, cp.y - 10), 8, 2, Color(0.20, 0.32, 0.24))
	if cup > 0.02:
		Paint.ellipse(ci, Vector2(cp.x, cp.y - 10 + (1.0 - cup) * 6.0), 7, 1.6, Color(0.22, 0.11, 0.05))
		for i in 3:
			var k := fmod(t * 0.4 + i / 3.0, 1.0)
			ci.draw_rect(Rect2(cp.x + sin(t * 2.0 + i) * 3.0 * k, cp.y - 14 - k * 16.0, 1, 2), Color(1, 1, 1, 0.35 * (1.0 - k)))
	if pouring:
		ci.draw_rect(Rect2(cp.x - 1, cp.y - 30, 2, 20), Color(0.24, 0.12, 0.05))
	# the phone, face down
	var pp := Vector2(410, 240)
	ci.draw_rect(Rect2(pp.x - 9, pp.y - 15, 18, 28), Color(0.06, 0.06, 0.07))
	if phone_t > 0.0:
		var a := minf(1.0, phone_t)
		ci.draw_rect(Rect2(pp.x - 8, pp.y - 14, 16, 26), Color(0.12, 0.16, 0.24, a))
		PixelFont.draw_centered(ci, pp.x, pp.y - 8, "12:04", Color(1, 1, 1, a), 1, false)
		PixelFont.draw_centered(ci, pp.x, pp.y + 2, "NO", Color(0.8, 0.8, 0.85, a * 0.7), 1, false)
		PixelFont.draw_centered(ci, pp.x, pp.y + 8, "SVC", Color(0.8, 0.8, 0.85, a * 0.7), 1, false)
	# thoughts
	if thought_t < 0.0:
		var a := clampf(-thought_t / 2.0, 0.0, 1.0) * clampf((10.0 + thought_t) / 2.0, 0.0, 1.0)
		PixelFont.draw_centered(ci, W / 2.0, 20, Thoughts.LUNCH[thought], Color(1.0, 0.96, 0.90, 0.9 * a))
	var ha := 0.45 * (1.0 - smoothstep(8.0, 12.0, t))
	PixelFont.draw_centered(ci, W / 2.0, H - 9, "E EAT   HOLD SPACE POUR   UP PHONE   ESC BACK TO THE WATER", Color(1, 1, 1, ha), 1, false)
