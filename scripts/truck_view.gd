class_name TruckView
extends RefCounted
## Waiting out the rain in the cab. Drops gather and run on the windshield, the
## glass fogs from your breathing and you wipe it clear with your sleeve
## (drag the mouse). The radio is low. The river is a gray smear past the glass.
## If you wrote back to your brother last night, the phone lights up.
##
## SPACE wipers   drag to wipe the fog   UP/DOWN radio volume   ESC back out in it

const W := 480.0
const H := 270.0
const GLASS := Rect2(34, 22, 412, 150)
const FX := 24
const FY := 9

var t := 0.0
var rain := 1.0
var easing := false
var drops: Array = []
var trails: Array = []
var fog := PackedFloat32Array()
var wiper := -1.0
var thought := 0
var thought_t := 6.0
var reply := ""
var reply_t := -1.0
var phone_lit := 0.0
var vol := 0.35
var rng := RandomNumberGenerator.new()


func _init(ctx: Dictionary) -> void:
	rng.randomize()
	fog.resize(FX * FY)
	for i in fog.size():
		fog[i] = 0.15
	match str(ctx.get("reached_out", "")):
		"invite": reply = "YEAH. I'D LIKE THAT. NEXT SATURDAY?"
		"fine": reply = "OK. TAKE CARE OF YOURSELF."
		_: reply = ""
	reply_t = rng.randf_range(35.0, 55.0)
	thought = rng.randi() % Thoughts.RAIN.size()


## Called by the stream when the weather turns.
func let_up() -> void:
	easing = true


func update(delta: float, mouse: Vector2, s: Synth) -> String:
	t += delta
	rain = maxf(0.0, rain - delta * 0.08) if easing else minf(1.0, rain + delta * 0.3)
	if s:
		s.rain = 0.25 + 0.75 * rain
		s.radio_vol = vol
	# new drops land; big ones run
	var n := rain * delta * 40.0
	while n > 0.0:
		if rng.randf() < n:
			drops.append({"p": Vector2(rng.randf_range(GLASS.position.x, GLASS.end.x), rng.randf_range(GLASS.position.y, GLASS.end.y)),
				"r": rng.randf_range(0.6, 1.6), "v": 0.0})
		n -= 1.0
	for d in drops:
		d["r"] = minf(3.2, float(d["r"]) + delta * 0.06 * rain)
		if d["r"] > 2.2:
			d["v"] = minf(40.0, float(d["v"]) + delta * 30.0)
			var p: Vector2 = d["p"]
			trails.append({"p": p, "t": 0.0})
			p.y += float(d["v"]) * delta
			p.x += sin(t * 3.0 + p.y * 0.2) * delta * 2.0
			d["p"] = p
	drops = drops.filter(func(d): return (d["p"] as Vector2).y < GLASS.end.y)
	if drops.size() > 260:
		drops = drops.slice(drops.size() - 260)
	for tr in trails:
		tr["t"] += delta
	trails = trails.filter(func(tr): return tr["t"] < 2.0)
	# your breath fogs the glass; your sleeve clears it
	for i in fog.size():
		fog[i] = minf(0.85, fog[i] + delta * 0.012)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and GLASS.has_point(mouse):
		for i in fog.size():
			var c := Vector2(GLASS.position.x + (i % FX + 0.5) * GLASS.size.x / FX, GLASS.position.y + (i / FX + 0.5) * GLASS.size.y / FY)
			var dd := c.distance_to(mouse)
			if dd < 26.0:
				fog[i] = maxf(0.0, fog[i] - delta * 4.0 * (1.0 - dd / 26.0))
	# wipers
	if Input.is_action_just_pressed("act") and wiper < 0.0:
		wiper = 0.0
		if s:
			s.whoosh(0.06, 0.5)
	if wiper >= 0.0:
		wiper += delta / 1.2
		var ang := PI + PI * sin(minf(1.0, wiper) * PI) * 0.92
		var piv := Vector2(150, GLASS.end.y + 10)
		var tipv := piv + Vector2.from_angle(ang) * 150.0
		drops = drops.filter(func(d): return _seg_dist(d["p"], piv, tipv) > 4.0)
		if wiper >= 1.0:
			wiper = -1.0
	if Input.is_action_pressed("up"):
		vol = minf(1.0, vol + delta * 0.5)
	if Input.is_action_pressed("down"):
		vol = maxf(0.0, vol - delta * 0.5)
	# the phone
	if reply != "" and reply_t > 0.0 and t > reply_t:
		phone_lit = 10.0
		reply_t = -1.0
		if s:
			s.tick()
	phone_lit = maxf(0.0, phone_lit - delta * 0.45)
	thought_t -= delta
	if thought_t <= -10.0:
		thought = (thought + 1) % Thoughts.RAIN.size()
		thought_t = rng.randf_range(10.0, 16.0)
	if Input.is_action_just_pressed("back") and t > 0.8:
		return "done"
	if easing and rain <= 0.02 and Input.is_action_just_pressed("act"):
		return "done"
	return ""


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var k := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * k)


func draw(ci: CanvasItem, glow: float, vehicle_id: String, hat_id: String) -> void:
	var gray := Color(0.30, 0.32, 0.36).lerp(Color(0.52, 0.55, 0.58), glow * (1.0 - 0.5 * rain))
	# the world past the glass, washed out
	for y in range(int(GLASS.position.y), int(GLASS.end.y), 3):
		var k := (y - GLASS.position.y) / GLASS.size.y
		ci.draw_rect(Rect2(GLASS.position.x, y, GLASS.size.x, 3), gray.lerp(gray.darkened(0.35), k))
	Paint.hills(ci, int(GLASS.position.x), int(GLASS.end.x), 40.0, 96, 18, 0.012, 2.0, gray.darkened(0.2), GLASS.end.y)
	for i in 30:
		Paint.pine(ci, GLASS.position.x + i * 14.0 + Paint.h1(i) * 8.0, 112, 10.0 + Paint.h1(i + 2) * 14.0, gray.darkened(0.45), Color(0, 0, 0, 0))
	ci.draw_rect(Rect2(GLASS.position.x, 112, GLASS.size.x, 26), gray.lightened(0.08))
	for i in 40:
		var x := GLASS.position.x + fposmod(Paint.h1(i) * GLASS.size.x + t * 6.0, GLASS.size.x)
		ci.draw_rect(Rect2(x, 115 + Paint.h1(i * 2.0) * 20.0, 4, 1), Color(1, 1, 1, 0.15))
	ci.draw_rect(Rect2(GLASS.position.x, 138, GLASS.size.x, GLASS.end.y - 138), gray.darkened(0.3))
	# rain falling outside
	for i in int(80 * rain):
		var x := GLASS.position.x + fposmod(Paint.h1(i * 3.7) * GLASS.size.x + t * 20.0, GLASS.size.x)
		var y := GLASS.position.y + fposmod(Paint.h1(i * 1.3) * GLASS.size.y + t * 220.0, GLASS.size.y)
		ci.draw_line(Vector2(x, y), Vector2(x - 1, y + 5), Color(0.85, 0.88, 0.95, 0.25))
	# fog on the inside of the glass
	var cw := GLASS.size.x / FX
	var chh := GLASS.size.y / FY
	for i in fog.size():
		var a: float = fog[i]
		if a > 0.02:
			var x0 := floorf(GLASS.position.x + (i % FX) * cw)
			var y0 := floorf(GLASS.position.y + (i / FX) * chh)
			var x1 := floorf(GLASS.position.x + (i % FX + 1) * cw)
			var y1 := floorf(GLASS.position.y + (i / FX + 1) * chh)
			ci.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color(0.78, 0.80, 0.84, a * 0.55))
	# water on the outside: trails, then beads
	for tr in trails:
		var a: float = 0.3 * (1.0 - tr["t"] / 2.0)
		ci.draw_rect(Rect2((tr["p"] as Vector2).floor(), Vector2(1, 1)), Color(0.9, 0.93, 1.0, a))
	for d in drops:
		var r: float = d["r"]
		var p: Vector2 = d["p"]
		ci.draw_circle(p, r, Color(0.82, 0.86, 0.94, 0.35))
		ci.draw_rect(Rect2(p.floor() + Vector2(-0.5, -r * 0.6), Vector2(1, 1)), Color(1, 1, 1, 0.7))
	if wiper >= 0.0:
		var ang := PI + PI * sin(minf(1.0, wiper) * PI) * 0.92
		var piv := Vector2(150, GLASS.end.y + 10)
		ci.draw_line(piv, piv + Vector2.from_angle(ang) * 150.0, Color(0.05, 0.05, 0.06), 3.0)
	# the cab
	var trim := Color(0.07, 0.06, 0.08).lerp(Color(0.14, 0.13, 0.15), glow)
	ci.draw_rect(Rect2(0, 0, W, GLASS.position.y), trim)
	ci.draw_rect(Rect2(0, 0, GLASS.position.x, H), trim)
	ci.draw_rect(Rect2(GLASS.end.x, 0, W - GLASS.end.x, H), trim)
	Kit.fill(ci, PackedVector2Array([Vector2(GLASS.position.x, GLASS.position.y), Vector2(GLASS.position.x + 20, GLASS.position.y), Vector2(GLASS.position.x, GLASS.end.y)]), trim)
	Kit.fill(ci, PackedVector2Array([Vector2(GLASS.end.x, GLASS.position.y), Vector2(GLASS.end.x - 20, GLASS.position.y), Vector2(GLASS.end.x, GLASS.end.y)]), trim)
	var brim := Kit.brim_in_view(hat_id)
	if brim > 0.0:
		var hc: Color = (Kit.hat(hat_id)["col"] as Color).darkened(0.65)
		var pts := PackedVector2Array([Vector2(150, 0)])
		for i in 13:
			pts.append(Vector2(lerpf(150, 330, i / 12.0), GLASS.position.y - 8.0 + brim * sin(PI * i / 12.0)))
		pts.append(Vector2(330, 0))
		Kit.fill(ci, pts, hc)
	var dash := Color(0.08, 0.07, 0.09).lerp(Color(0.16, 0.15, 0.17), glow)
	if vehicle_id == "van":
		dash = Color(0.20, 0.18, 0.15).lerp(Color(0.50, 0.46, 0.38), glow)
	ci.draw_rect(Rect2(0, GLASS.end.y, W, H - GLASS.end.y), dash)
	ci.draw_line(Vector2(0, GLASS.end.y), Vector2(W, GLASS.end.y), Color(0.3, 0.3, 0.32), 1.0)
	ci.draw_arc(Vector2(140, 330), 118, PI * 1.12, PI * 1.88, 48, Color(0.04, 0.04, 0.05), 13.0)
	# radio, low
	var rr := Rect2(226, 196, 112, 30)
	ci.draw_rect(rr, Color(0.03, 0.03, 0.04))
	ci.draw_rect(Rect2(rr.position + Vector2(14, 6), Vector2(84, 12)), Color(0.10, 0.06, 0.03))
	PixelFont.draw(ci, rr.position + Vector2(17, 9), "VOL %d" % int(vol * 30.0), Color(1.0, 0.72, 0.35), 1, false)
	# the phone on the dash
	var pr := Rect2(372, 184, 30, 46)
	ci.draw_rect(pr, Color(0.04, 0.04, 0.05))
	if phone_lit > 0.0:
		var a := minf(1.0, phone_lit)
		ci.draw_rect(Rect2(pr.position + Vector2(2, 2), pr.size - Vector2(4, 4)), Color(0.12, 0.18, 0.28, a))
		PixelFont.draw_centered(ci, pr.get_center().x, pr.position.y + 6, "1 NEW", Color(1, 1, 1, a), 1, false)
		Paint.glow(ci, pr.get_center(), 30, Color(0.5, 0.7, 1.0, 0.12 * a), 3)
		var panel := Rect2(110, 58, 260, 34)
		ci.draw_rect(panel, Color(0.05, 0.06, 0.09, 0.85 * a))
		PixelFont.draw(ci, panel.position + Vector2(8, 6), "YOUR BROTHER:", Color(0.7, 0.8, 1.0, a), 1, false)
		PixelFont.draw(ci, panel.position + Vector2(8, 18), reply, Color(1, 1, 1, a), 1, false)
	if thought_t < 0.0:
		var ta := clampf(-thought_t / 2.0, 0.0, 1.0) * clampf((10.0 + thought_t) / 2.0, 0.0, 1.0)
		PixelFont.draw_centered(ci, W / 2.0, 248, Thoughts.RAIN[thought], Color(1.0, 0.96, 0.90, 0.85 * ta))
	if easing and rain < 0.3:
		PixelFont.draw_centered(ci, W / 2.0, 8, "IT'S LETTING UP.  SPACE TO HEAD BACK OUT.", Color(0.8, 1.0, 0.85, 0.8), 1, false)
	else:
		var ha := 0.45 * (1.0 - smoothstep(8.0, 12.0, t))
		PixelFont.draw_centered(ci, W / 2.0, 8, "DRAG TO WIPE THE FOG   SPACE WIPERS   UP/DOWN RADIO   ESC BACK OUT IN IT", Color(1, 1, 1, ha), 1, false)
