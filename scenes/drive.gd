extends GameScene
## The drive to the water, as slow TV.
##
## Pick a route at the fork: the highway (about a minute), the back roads (about
## eight) or the long way (about eighteen). A fake GPS on the dash always shows
## the route, where you are and your ETA. The view drifts between the outside
## side-on shot of the Tacoma and first person from the cab: the road through the
## windshield, the radio, espresso steaming in the cupholder and a cigarette
## smoldering in the ashtray. The country changes as you go: forest, farmland,
## a river valley, a sleepy town, open hills. The sun comes up the whole way.
##
## V switch views   SPACE next station   UP/DOWN volume   C smoke   E sip espresso

const ROUTES := [
	{"name": "HIGHWAY", "dur": 55.0, "miles": 18, "note": "QUICK AND STRAIGHT"},
	{"name": "BACK ROADS", "dur": 480.0, "miles": 41, "note": "FARMS AND A RIVER VALLEY"},
	{"name": "THE LONG WAY", "dur": 1080.0, "miles": 76, "note": "NO HURRY AT ALL"},
]
const ZONES := ["forest", "farm", "river", "town", "hills"]
const ZONE_LEN := 2600.0          # meters of road per zone
const SPEED := 90.0               # outside view scroll, px/s
const MS := 24.0                  # meters per second (about 55 mph)
const TX := 150.0
const TY := 222.0
const HZ := 126.0                 # horizon line seen through the windshield
const F := 300.0                  # cab-view focal length
const CAMH := 1.5                 # eye height, meters
const CAMX := 1.8                 # driving in the right lane

var sky: ColorRect
var choosing := true
var choice := 1
var route := 1
var duration := 55.0
var elapsed := 0.0
var scroll := 0.0
var dist := 0.0
var prog := 0.15
var tuning_t := 0.0
var puffs: Array = []
var puff_t := 0.0
var hint_t := 0.0

# views
var inside := false
var view_left := 30.0
var fade := 0.0
var fading := 0
var mouse_moved := false

# first-person road
var objects: Array = []
var spawn_acc := 0.0
var pole_acc := 0.0
var bend := 0.0
var bend_target := 0.0
var bend_t := 0.0
var wheel := 0.0

# the cab
var vol := 0.8
var knob_tune := 0.0
var cig := 1.0                 # how much cigarette is left
var cig_lit := true
var cig_state := 0             # 0 resting, 1 raising, 2 drawing, 3 lowering
var cig_t := 0.0
var smoke: Array = []
var wisps: Array = []
var cup := 1.0
var sip_state := 0
var sip_t := 0.0
var gps_path := PackedVector2Array()
var rng := RandomNumberGenerator.new()
var _f8 := false


func _ready() -> void:
	rng.randomize()
	sky = make_sky(Rect2(0, 0, W, H), 0.62, 0.15)
	make_fg()
	if synth():
		synth().set_mode(Synth.Mode.RADIO)
		vol = synth().radio_vol
	var p := Vector2(8, 52)
	for i in 41:
		gps_path.append(p)
		p += Vector2(rng.randf_range(0.6, 2.6), rng.randf_range(-2.4, 0.9))
		p.x = clampf(p.x, 6, 86)
		p.y = clampf(p.y, 10, 56)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_moved = true


# ===================================================================== update
func _process(delta: float) -> void:
	time += delta
	if choosing:
		_choose()
		set_sky(sky, 0.15)
		fg.queue_redraw()
		return
	elapsed += delta
	hint_t += delta
	var k := clampf(elapsed / duration, 0.0, 1.0)
	prog = lerpf(0.15, 1.1, k)
	set_sky(sky, prog)
	var ease_in := minf(1.0, elapsed / 3.0)
	scroll += SPEED * delta * ease_in
	dist += MS * delta * ease_in

	if OS.is_debug_build() and Input.is_key_pressed(KEY_F8) and not _f8:
		dist += ZONE_LEN   # dev: skip to the next stretch of country
		elapsed = minf(duration - 15.0, elapsed + duration / 5.0)
		objects.clear()
	_f8 = Input.is_key_pressed(KEY_F8)
	_update_view(delta)
	_controls(delta)
	_update_road(delta, ease_in)
	_update_cab(delta)

	puff_t -= delta
	if puff_t <= 0.0:
		puff_t = 0.18
		puffs.append({"p": Vector2(TX - 2, TY - 7), "t": 0.0})
	for p in puffs:
		p["t"] += delta
		p["p"] += Vector2(-SPEED * 0.6 - 10.0, -6.0) * delta
	puffs = puffs.filter(func(p): return p["t"] < 1.2)
	if elapsed > duration:
		done.emit("map")
	fg.queue_redraw()


func _choose() -> void:
	if Input.is_action_just_pressed("up"):
		choice = (choice + 2) % 3
	elif Input.is_action_just_pressed("down"):
		choice = (choice + 1) % 3
	var mp := get_global_mouse_position()
	var picked := false
	for i in 3:
		if Rect2(130, 92 + i * 26, 220, 22).has_point(mp):
			if mouse_moved:
				choice = i
			if Input.is_action_just_pressed("act") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				picked = true
	if Input.is_action_just_pressed("act") and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		picked = true
	if picked:
		route = choice
		duration = ROUTES[route]["dur"]
		choosing = false
		view_left = 22.0 if route == 0 else rng.randf_range(45.0, 70.0)


func zone_at(d: float) -> String:
	if route == 0:
		return "forest"
	return ZONES[int(d / ZONE_LEN) % ZONES.size()]


func _set_inside(v: bool) -> void:
	inside = v
	var m := sky.material as ShaderMaterial
	m.set_shader_parameter("horizon", 0.47 if inside else 0.62)
	m.set_shader_parameter("sun_x", 0.56 if inside else 0.7)


func _update_view(delta: float) -> void:
	if fading != 0:
		fade += delta * 1.4 * fading
		if fading > 0 and fade >= 1.0:
			fade = 1.0
			fading = -1
			_set_inside(not inside)
		elif fading < 0 and fade <= 0.0:
			fade = 0.0
			fading = 0
		return
	view_left -= delta
	if Input.is_action_just_pressed("view"):
		fading = 1
		view_left = rng.randf_range(80.0, 130.0)
	elif view_left <= 0.0 and elapsed < duration - 12.0:
		fading = 1
		if route == 0:
			view_left = 999.0 if inside else 18.0
		else:
			view_left = rng.randf_range(70.0, 120.0)


func _controls(delta: float) -> void:
	var s := synth()
	if Input.is_action_just_pressed("act") and s and not _clicked_cab():
		s.next_station()
		tuning_t = 0.8
		knob_tune += 0.7
	if Input.is_action_pressed("up"):
		vol = minf(1.0, vol + delta * 0.6)
	elif Input.is_action_pressed("down"):
		vol = maxf(0.0, vol - delta * 0.6)
	if s:
		s.radio_vol = vol
	tuning_t = maxf(0.0, tuning_t - delta)
	if Input.is_action_just_pressed("smoke"):
		_smoke()
	if Input.is_action_just_pressed("sip"):
		_sip()


## Clicking things in the cab: the cigarette, the cup, the tuning knob.
func _clicked_cab() -> bool:
	if not inside or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return false
	var mp := get_global_mouse_position()
	if Rect2(340, 236, 40, 22).has_point(mp):
		_smoke()
		return true
	if Rect2(286, 240, 34, 26).has_point(mp):
		_sip()
		return true
	if mp.distance_to(Vector2(240, 229)) < 10.0:
		vol = fposmod(vol + 0.25, 1.25)
		return true
	return false


func _smoke() -> void:
	if not inside and fading == 0:
		fading = 1
	if cig_state != 0 or sip_state != 0:
		return
	if cig <= 0.02:
		cig = 1.0   # light another
		cig_lit = true
		if synth():
			synth().tick()
	cig_state = 1
	cig_t = 0.0


func _sip() -> void:
	if not inside and fading == 0:
		fading = 1
	if sip_state != 0 or cig_state != 0 or cup <= 0.0:
		return
	sip_state = 1
	sip_t = 0.0


func _update_cab(delta: float) -> void:
	# the cigarette burns down slowly on its own (about six minutes)
	if cig_lit and cig > 0.0:
		cig = maxf(0.0, cig - delta / 360.0)
		if cig <= 0.0:
			cig_lit = false
	if cig_state != 0:
		cig_t += delta
		var dur := [0.0, 0.9, 1.8, 0.9][cig_state] as float
		if cig_state == 2:
			cig = maxf(0.0, cig - delta * 0.02)
		if cig_t >= dur:
			cig_t = 0.0
			cig_state = (cig_state + 1) % 4
			if cig_state == 3 and synth():
				synth().whoosh(0.18, 2.6)
				for i in 14:
					smoke.append({"p": Vector2(240 + rng.randf_range(-40, 40), 215 + rng.randf_range(-10, 10)), "v": Vector2(rng.randf_range(-16, 16), rng.randf_range(-34, -18)),
						"r": rng.randf_range(6, 12), "t": -rng.randf_range(0.0, 0.6)})
			elif cig_state == 2 and synth():
				synth().whoosh(0.08, 1.6)
	if sip_state != 0:
		sip_t += delta
		if sip_t > [0.0, 0.8, 1.2, 0.8][sip_state]:
			sip_t = 0.0
			if sip_state == 2:
				cup = maxf(0.0, cup - 0.2)
			sip_state = (sip_state + 1) % 4
	for p in smoke:
		p["t"] += delta
		if p["t"] > 0.0:
			p["p"] += (p["v"] as Vector2) * delta
			p["r"] += delta * 6.0
	smoke = smoke.filter(func(p): return p["t"] < 7.0)
	# the thin curl of smoke off the cigarette, and steam off the cup
	if cig_lit and cig_state == 0 and rng.randf() < delta * 10.0:
		wisps.append({"p": _ember_rest(), "t": 0.0, "ph": rng.randf() * TAU, "c": 0})
	if cup > 0.0 and rng.randf() < delta * 6.0:
		wisps.append({"p": Vector2(303 + rng.randf_range(-3, 3), 248), "t": 0.0, "ph": rng.randf() * TAU, "c": 1})
	for w in wisps:
		w["t"] += delta
		var wp: Vector2 = w["p"]
		wp.y -= delta * (9.0 if w["c"] == 0 else 7.0)
		wp.x += sin(time * 1.4 + w["ph"] + w["t"] * 2.0) * delta * 5.0
		w["p"] = wp
	wisps = wisps.filter(func(w): return w["t"] < 3.2)


func _ember_rest() -> Vector2:
	return Vector2(357.0 + 18.0 * cig, 244.0 - 4.0 * cig)


func _update_road(delta: float, ease_in: float) -> void:
	bend_t -= delta
	if bend_t <= 0.0:
		bend_t = rng.randf_range(6.0, 14.0)
		bend_target = rng.randf_range(-1.0, 1.0) if rng.randf() < 0.7 else 0.0
	bend = lerpf(bend, bend_target, minf(1.0, delta * 0.25))
	wheel = lerpf(wheel, bend * 0.35, minf(1.0, delta * 1.5))
	var step := MS * delta * ease_in
	for o in objects:
		o["z"] -= step + (o.get("v", 0.0) as float) * delta
	objects = objects.filter(func(o): return o["z"] > 2.5)
	spawn_acc += step
	pole_acc += step
	while spawn_acc > 3.0:
		spawn_acc -= 3.0
		_spawn(zone_at(dist + 240.0))
	if pole_acc > 46.0 and zone_at(dist + 240.0) != "town":
		pole_acc = 0.0
		objects.append({"k": "pole", "z": 240.0, "x": 6.5, "h": 9.0})
	if rng.randf() < delta * 0.035:
		objects.append({"k": "car", "z": 240.0, "x": -1.8, "h": 1.5, "v": 22.0, "c": rng.randf()})


func _spawn(zone: String) -> void:
	var r := rng.randf()
	match zone:
		"forest":
			for side in [-1.0, 1.0]:
				if rng.randf() < 0.55:
					objects.append({"k": "pine", "z": 240.0, "x": side * rng.randf_range(6, 22), "h": rng.randf_range(8, 15)})
		"farm":
			objects.append({"k": "post", "z": 240.0, "x": 5.0, "h": 1.2})
			if r < 0.04:
				objects.append({"k": "barn", "z": 240.0, "x": rng.randf_range(20, 34) * (1.0 if rng.randf() < 0.5 else -1.0), "h": 7.0})
			elif r < 0.12:
				objects.append({"k": "tree", "z": 240.0, "x": rng.randf_range(-30, -8), "h": rng.randf_range(6, 10)})
			elif r < 0.16:
				objects.append({"k": "hay", "z": 240.0, "x": rng.randf_range(12, 30), "h": 1.4})
		"river":
			if rng.randf() < 0.35:
				objects.append({"k": "tree", "z": 240.0, "x": rng.randf_range(6, 20), "h": rng.randf_range(6, 11)})
			if rng.randf() < 0.12:
				objects.append({"k": "willow", "z": 240.0, "x": rng.randf_range(-12, -7), "h": rng.randf_range(4, 6)})
		"town":
			if r < 0.22:
				objects.append({"k": "house", "z": 240.0, "x": rng.randf_range(10, 15) * (1.0 if rng.randf() < 0.5 else -1.0), "h": 5.5, "c": rng.randf()})
			elif r < 0.3:
				objects.append({"k": "lamp", "z": 240.0, "x": 5.5, "h": 6.0})
			elif r < 0.32:
				objects.append({"k": "diner", "z": 240.0, "x": -12.0, "h": 5.0})
		"hills":
			if rng.randf() < 0.3:
				objects.append({"k": "sage", "z": 240.0, "x": rng.randf_range(5, 30) * (1.0 if rng.randf() < 0.5 else -1.0), "h": 0.8})
			if rng.randf() < 0.08:
				objects.append({"k": "juniper", "z": 240.0, "x": rng.randf_range(7, 25) * (1.0 if rng.randf() < 0.5 else -1.0), "h": rng.randf_range(3, 5)})


# ================================================================ projection
func road_c(z: float) -> float:
	return bend * z * z * 0.0009


func proj(xm: float, z: float, ym := 0.0) -> Vector2:
	return Vector2(240.0 + (xm + road_c(z) - CAMX) * F / z, HZ + (CAMH - ym) * F / z)


# =================================================================== drawing
func _col(night: Color, dawn: Color) -> Color:
	return night.lerp(dawn, clampf(prog, 0.0, 1.0))


func _draw_fg() -> void:
	var ci := fg
	if choosing:
		_draw_outside(ci)
		_draw_fork(ci)
		return
	if inside:
		_draw_inside(ci)
	else:
		_draw_outside(ci)
	if fade > 0.0:
		ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.04, fade))
	if hint_t < 14.0 and fade < 0.5:
		var a := (1.0 - smoothstep(10.0, 14.0, hint_t)) * 0.5
		PixelFont.draw_centered(ci, W / 2.0, 3, "V VIEW   SPACE STATION   UP/DOWN VOLUME   C SMOKE   E ESPRESSO", Color(1, 1, 1, a), 1, false)


func _draw_fork(ci: CanvasItem) -> void:
	panel(ci, Rect2(118, 62, 244, 128), 0.88)
	PixelFont.draw_centered(ci, W / 2.0, 72, "WHICH WAY TO THE WATER?", Color(1, 0.92, 0.82))
	for i in 3:
		var r: Dictionary = ROUTES[i]
		var on := i == choice
		var box := Rect2(130, 92 + i * 26, 220, 22)
		ci.draw_rect(box, Color(0.30, 0.24, 0.34, 0.9) if on else Color(0.12, 0.09, 0.15, 0.8))
		var mins := int(round(r["dur"] / 60.0))
		PixelFont.draw(ci, box.position + Vector2(8, 4), "%s  ~%d MIN  %d MI" % [r["name"], maxi(1, mins), r["miles"]], Color(1, 0.95, 0.85) if on else Color(0.75, 0.68, 0.75))
		PixelFont.draw(ci, box.position + Vector2(8, 13), r["note"], Color(0.85, 0.80, 0.70, 0.8 if on else 0.45), 1, false)
	PixelFont.draw_centered(ci, W / 2.0, 176, "UP / DOWN   SPACE TO GO", Color(1, 1, 1, 0.4), 1, false)


# ------------------------------------------------------------- outside view
func _zone_world(x: float) -> String:
	return zone_at((x / SPEED) * MS)


func _draw_outside(ci: CanvasItem) -> void:
	var rim := Color(1.0, 0.62, 0.62, clampf((prog - 0.4) * 1.5, 0.0, 0.9))
	Paint.hills(ci, 0, W, scroll * 0.04, 166, 44, 0.010, 0.7, _col(Color(0.12, 0.09, 0.24), Color(0.42, 0.28, 0.52)), H, rim)
	Paint.hills(ci, 0, W, scroll * 0.12, 180, 20, 0.018, 3.1, _col(Color(0.09, 0.07, 0.18), Color(0.29, 0.19, 0.37)), H, rim)

	# treeline (thins out over farmland, hills and town)
	var tree_col := _col(Color(0.05, 0.04, 0.11), Color(0.16, 0.11, 0.22))
	var off := scroll * 0.35
	var first := int(floor(off / 9.0))
	for i in range(first - 2, first + 58):
		var x := i * 9.0 - off + Paint.h1(i) * 6.0
		var zn := _zone_world(i * 9.0 / 0.35)
		if zn != "forest" and zn != "river" and Paint.h1(i * 1.9) < 0.75:
			continue
		Paint.pine(ci, x, 196, 12.0 + Paint.h1(i + 77) * 20.0, tree_col, rim)
	ci.draw_rect(Rect2(0, 195, W, 6), tree_col)

	# mid layer: barns, houses, the river
	var moff := scroll * 0.6
	var mfirst := int(floor(moff / 70.0))
	for i in range(mfirst - 1, mfirst + 9):
		var x := floorf(i * 70.0 - moff)
		var zn := _zone_world(i * 70.0 / 0.6)
		var hsh := Paint.h1(i * 2.3)
		match zn:
			"farm":
				if hsh < 0.3:
					_barn(ci, Vector2(x, 199), 1.0)
			"town":
				if hsh < 0.75:
					_house(ci, Vector2(x, 199), 1.0, hsh)
			"river":
				ci.draw_rect(Rect2(x, 196, 70, 5), _col(Color(0.12, 0.10, 0.24), Color(0.60, 0.42, 0.58)))
				for g in 4:
					var gx := x + Paint.h1(i * 7 + g) * 66.0
					if Paint.h1(g + floorf(time * 3.0) + i) > 0.5:
						ci.draw_rect(Rect2(gx, 197 + g % 3, 3, 1), Color(1, 0.9, 0.9, 0.6))

	# telephone poles + sagging wires
	var poff := scroll * 0.8
	var pfirst := int(floor(poff / 150.0))
	var pole_col := _col(Color(0.04, 0.03, 0.08), Color(0.12, 0.08, 0.15))
	for i in range(pfirst - 1, pfirst + 5):
		var x := floorf(i * 150.0 - poff)
		ci.draw_rect(Rect2(x, 150, 2, 52), pole_col)
		ci.draw_rect(Rect2(x - 5, 154, 12, 1), pole_col)
		var nx := x + 150.0
		for w in 2:
			var prev := Vector2(x + (w * 10 - 4), 155)
			for s in range(1, 13):
				var k := s / 12.0
				var pt := Vector2(lerpf(x, nx, k) + (w * 10 - 4), 155 + sin(k * PI) * 9.0)
				ci.draw_line(prev, pt, pole_col)
				prev = pt

	ci.draw_rect(Rect2(0, 200, W, 4), _col(Color(0.07, 0.06, 0.10), Color(0.20, 0.17, 0.20)))
	ci.draw_rect(Rect2(0, 204, W, 22), _col(Color(0.10, 0.09, 0.14), Color(0.25, 0.22, 0.28)))
	ci.draw_rect(Rect2(0, 204, W, 1), _col(Color(0.15, 0.13, 0.2), Color(0.55, 0.45, 0.5)))
	var doff := fposmod(scroll, 40.0)
	for i in 14:
		ci.draw_rect(Rect2(floorf(i * 40.0 - doff), 215, 18, 1), _col(Color(0.35, 0.33, 0.25), Color(0.95, 0.85, 0.5)))
	ci.draw_rect(Rect2(0, 226, W, H - 226), _col(Color(0.05, 0.06, 0.08), Color(0.16, 0.20, 0.16)))

	_draw_truck(ci)
	for p in puffs:
		var k: float = p["t"] / 1.2
		Paint.ellipse(ci, p["p"], 2 + k * 4, 1 + k * 3, Color(0.8, 0.75, 0.85, 0.25 * (1.0 - k)))

	var foff := scroll * 1.3
	var ffirst := int(floor(foff / 60.0))
	var fcol := _col(Color(0.03, 0.03, 0.05), Color(0.10, 0.10, 0.10))
	for i in range(ffirst - 1, ffirst + 10):
		var x := floorf(i * 60.0 - foff)
		ci.draw_rect(Rect2(x, 236, 3, 22), fcol)
	ci.draw_rect(Rect2(0, 240, W, 1), fcol)
	var goff := scroll * 1.3
	for i in 90:
		var gx := fposmod(i * 5.7 - goff, W + 10.0) - 5.0
		var gh := 4.0 + Paint.h1(i) * 8.0
		ci.draw_rect(Rect2(floorf(gx), H - gh, 1, gh), fcol)

	var sign_k := elapsed - (duration - 9.0)
	if sign_k > 0.0:
		var sx := floorf(W + 10.0 - sign_k * SPEED * 0.95)
		ci.draw_rect(Rect2(sx + 30, 186, 2, 18), Color(0.25, 0.18, 0.12))
		ci.draw_rect(Rect2(sx, 168, 62, 20), Color(0.36, 0.24, 0.14))
		ci.draw_rect(Rect2(sx + 1, 169, 60, 18), Color(0.85, 0.75, 0.55), false, 1.0)
		PixelFont.draw(ci, Vector2(sx + 7, 171), "TROUT WATER", Color(0.95, 0.88, 0.7), 1, false)
		PixelFont.draw(ci, Vector2(sx + 7, 179), "NEXT RIGHT >", Color(0.95, 0.88, 0.7), 1, false)

	if not choosing:
		_draw_radio(ci)
		_draw_gps(ci, Rect2(W - 104, 8, 96, 70))


func _barn(ci: CanvasItem, b: Vector2, s: float) -> void:
	var red := _col(Color(0.16, 0.06, 0.08), Color(0.50, 0.20, 0.18))
	var w := 26.0 * s
	var h := 14.0 * s
	ci.draw_rect(Rect2(b.x, b.y - h, w, h), red)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(b.x - 2 * s, b.y - h), Vector2(b.x + w * 0.2, b.y - h - 7 * s),
		Vector2(b.x + w * 0.8, b.y - h - 7 * s), Vector2(b.x + w + 2 * s, b.y - h)]), red.darkened(0.3))
	ci.draw_rect(Rect2(b.x + w * 0.38, b.y - h * 0.65, w * 0.24, h * 0.65), red.darkened(0.45))
	ci.draw_rect(Rect2(b.x + w + 3 * s, b.y - h * 1.5, 6 * s, h * 1.5), _col(Color(0.12, 0.12, 0.14), Color(0.45, 0.45, 0.50)))


func _house(ci: CanvasItem, b: Vector2, s: float, hsh: float) -> void:
	var wall := _col(Color(0.10, 0.09, 0.14), Color(0.42, 0.36, 0.40)).lerp(Color(0.5, 0.45, 0.35), hsh * 0.3)
	var w := 20.0 * s
	var h := 11.0 * s
	ci.draw_rect(Rect2(b.x, b.y - h, w, h), wall)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(b.x - 2 * s, b.y - h), Vector2(b.x + w * 0.5, b.y - h - 7 * s), Vector2(b.x + w + 2 * s, b.y - h)]), wall.darkened(0.35))
	var lit := clampf(1.1 - prog, 0.0, 1.0)
	var win := Color(0.15, 0.12, 0.16).lerp(Color(1.0, 0.82, 0.45), lit if hsh > 0.35 else 0.0)
	ci.draw_rect(Rect2(b.x + 4 * s, b.y - h + 3 * s, 4 * s, 3 * s), win)
	ci.draw_rect(Rect2(b.x + 12 * s, b.y - h + 3 * s, 4 * s, 3 * s), win)


func _draw_truck(ci: CanvasItem) -> void:
	var bob := 1.0 if sin(time * 13.0) > 0.6 else 0.0
	var x := TX
	var y := TY - bob
	var light := clampf(prog, 0.0, 1.0)
	var body := Color(0.18, 0.19, 0.24).lerp(Color(0.40, 0.42, 0.48), light)
	var shade := body.darkened(0.35)
	var rim := Color(1.0, 0.7, 0.68).lerp(Color(1.0, 0.85, 0.7), light)
	rim.a = 0.3 + 0.6 * light
	var dark := Color(0.05, 0.04, 0.07)
	var beam_a := clampf(0.8 - prog, 0.0, 0.8) * 0.35
	if beam_a > 0.01 and not choosing:
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(x + 91, y - 19), Vector2(x + 200, y - 30), Vector2(x + 210, y + 2), Vector2(x + 91, y - 16)]),
			Color(1.0, 0.92, 0.6, beam_a))
	ci.draw_rect(Rect2(x + 2, y - 22, 46, 14), body)
	ci.draw_rect(Rect2(x + 46, y - 34, 30, 26), body)
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 76, y - 34), Vector2(x + 80, y - 34), Vector2(x + 86, y - 23), Vector2(x + 76, y - 23)]), body)
	ci.draw_rect(Rect2(x + 76, y - 23, 16, 15), body)
	ci.draw_rect(Rect2(x + 2, y - 13, 90, 5), shade)
	ci.draw_rect(Rect2(x, y - 12, 3, 4), dark)
	ci.draw_rect(Rect2(x + 90, y - 13, 4, 5), dark)
	ci.draw_rect(Rect2(x + 2, y - 22, 44, 1), rim)
	ci.draw_rect(Rect2(x + 46, y - 34, 30, 1), rim)
	ci.draw_rect(Rect2(x + 80, y - 23, 12, 1), rim)
	ci.draw_rect(Rect2(x + 91, y - 23, 1, 10), rim)
	var glass := Color(0.20, 0.14, 0.32).lerp(Color(0.85, 0.55, 0.65), light * 0.8)
	ci.draw_rect(Rect2(x + 49, y - 31, 11, 8), glass)
	ci.draw_rect(Rect2(x + 62, y - 31, 12, 8), glass)
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 76, y - 31), Vector2(x + 78, y - 31), Vector2(x + 83, y - 23), Vector2(x + 76, y - 23)]), glass.lightened(0.1))
	ci.draw_rect(Rect2(x + 66, y - 30, 4, 4), dark)
	ci.draw_rect(Rect2(x + 65, y - 26, 6, 3), dark)
	if cig_lit and cig > 0.0:
		ci.draw_rect(Rect2(x + 70, y - 27, 1, 1), Color(1.0, 0.45, 0.2, 0.6 + 0.4 * sin(time * 3.0)))
	ci.draw_rect(Rect2(x + 60, y - 22, 1, 13), shade)
	ci.draw_rect(Rect2(x + 52, y - 20, 3, 1), shade.lightened(0.3))
	ci.draw_rect(Rect2(x + 64, y - 20, 3, 1), shade.lightened(0.3))
	ci.draw_rect(Rect2(x + 76, y - 26, 3, 3), dark)
	ci.draw_rect(Rect2(x + 89, y - 20, 3, 2), Color(1.0, 0.95, 0.75))
	ci.draw_rect(Rect2(x + 2, y - 20, 2, 3), Color(0.85, 0.15, 0.15))
	ci.draw_rect(Rect2(x + 50, y - 37, 2, 3), dark)
	ci.draw_rect(Rect2(x + 70, y - 37, 2, 3), dark)
	ci.draw_rect(Rect2(x + 47, y - 38, 28, 1), dark)
	var tube := Color(0.07, 0.07, 0.09)
	ci.draw_rect(Rect2(x + 30, y - 44, 58, 3), tube.lightened(0.08))
	ci.draw_rect(Rect2(x + 27, y - 41, 58, 3), tube)
	ci.draw_rect(Rect2(x + 27, y - 41, 58, 1), rim)
	ci.draw_rect(Rect2(x + 30, y - 44, 58, 1), Color(rim.r, rim.g, rim.b, rim.a * 0.6))
	ci.draw_rect(Rect2(x + 26, y - 41, 2, 3), Color(0.3, 0.28, 0.3))
	ci.draw_rect(Rect2(x + 84, y - 41, 2, 3), Color(0.3, 0.28, 0.3))
	ci.draw_rect(Rect2(x + 87, y - 44, 2, 3), Color(0.3, 0.28, 0.3))
	for wx in [x + 18, x + 74]:
		var c := Vector2(wx, TY - 6)
		Paint.ellipse(ci, Vector2(wx, y - 8), 9, 6, dark)
		ci.draw_circle(c, 6.5, Color(0.08, 0.07, 0.10))
		ci.draw_circle(c, 3.0, Color(0.45, 0.45, 0.50).lerp(Color(0.6, 0.55, 0.6), light))
		var a := -scroll / 6.5
		ci.draw_rect(Rect2((c + Vector2.from_angle(a) * 2.0).floor(), Vector2(1, 1)), dark)


func _draw_radio(ci: CanvasItem) -> void:
	var r := Rect2(8, 236, 176, 28)
	panel(ci, r, 0.8)
	_radio_text(ci, r.position + Vector2(7, 6), 40)


func _radio_text(ci: CanvasItem, pos: Vector2, chars: int) -> void:
	var amber := Color(1.0, 0.72, 0.35)
	var s := synth()
	if s == null:
		return
	var info := s.song_info()
	if s.is_tuning() or tuning_t > 0.0:
		var noise := ""
		for i in 12:
			noise += "~" if Paint.h1(i + floorf(time * 12.0)) > 0.5 else "-"
		PixelFont.draw(ci, pos, "TUNING " + noise, amber, 1, false)
	else:
		PixelFont.draw(ci, pos, str(info["station"]), amber, 1, false)
		var title: String = info["title"]
		var shown := title
		if title.length() > chars:
			var o := int(time * 4.0) % (title.length() + 6)
			shown = (title + "      " + title).substr(o, chars)
		PixelFont.draw(ci, pos + Vector2(0, 10), shown, Color(1.0, 0.85, 0.65, 0.85), 1, false)


func _draw_gps(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r, Color(0.04, 0.05, 0.07, 0.92))
	ci.draw_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), Color(0.35, 0.40, 0.45, 0.6), false, 1.0)
	var k := clampf(elapsed / duration, 0.0, 1.0)
	var o := r.position
	var sx := r.size.x / 96.0
	var sy := r.size.y / 70.0
	var n := gps_path.size() - 1
	var at := k * n
	for i in n:
		var a := o + gps_path[i] * Vector2(sx, sy)
		var b := o + gps_path[i + 1] * Vector2(sx, sy)
		ci.draw_line(a, b, Color(0.30, 0.65, 0.95) if i >= int(at) else Color(0.35, 0.38, 0.45), 2.0)
	var i0 := mini(int(at), n - 1)
	var me := (o + gps_path[i0] * Vector2(sx, sy)).lerp(o + gps_path[i0 + 1] * Vector2(sx, sy), at - i0)
	ci.draw_circle(me, 3.0, Color(1, 1, 1))
	ci.draw_circle(me, 2.0, Color(0.25, 0.6, 1.0))
	var dest := o + gps_path[n] * Vector2(sx, sy)
	ci.draw_rect(Rect2(dest - Vector2(1, 5), Vector2(1, 5)), Color(0.95, 0.4, 0.35))
	ci.draw_rect(Rect2(dest - Vector2(1, 6), Vector2(3, 2)), Color(0.95, 0.4, 0.35))
	var left := maxf(0.0, duration - elapsed)
	var mi: float = ROUTES[route]["miles"] * (1.0 - k)
	var eta := "ETA %d MIN" % int(ceil(left / 60.0)) if left >= 60.0 else "ETA <1 MIN"
	PixelFont.draw(ci, o + Vector2(4, r.size.y - 9), "%s  %.0f MI" % [eta, mi], Color(0.85, 0.92, 1.0), 1, false)
	PixelFont.draw(ci, o + Vector2(4, 3), "TROUT WATER", Color(0.7, 0.8, 0.9, 0.8), 1, false)


# ---------------------------------------------------------------- cab view
func _draw_inside(ci: CanvasItem) -> void:
	var glow := clampf(prog, 0.0, 1.0)
	var rim := Color(1.0, 0.64, 0.6, 0.25 + 0.55 * clampf(prog - 0.4, 0.0, 1.0))
	var zone := zone_at(dist + 60.0)
	var hz_par := -bend * 40.0 + dist * 0.01
	# far country
	if zone == "hills" or zone == "river":
		Paint.hills(ci, 0, W, hz_par + 100.0, HZ, 26, 0.012, 2.2, _col(Color(0.16, 0.12, 0.28), Color(0.46, 0.32, 0.54)), HZ + 2, rim)
	else:
		Paint.hills(ci, 0, W, hz_par, HZ, 14, 0.010, 0.7, _col(Color(0.13, 0.10, 0.24), Color(0.40, 0.28, 0.50)), HZ + 2, rim)
	# ground: hazy far, dark near
	var near := Color(0.06, 0.06, 0.08)
	var far := _col(Color(0.12, 0.10, 0.20), Color(0.40, 0.32, 0.44))
	match zone:
		"farm": near = _col(Color(0.07, 0.07, 0.06), Color(0.24, 0.26, 0.16))
		"town": near = _col(Color(0.07, 0.06, 0.08), Color(0.22, 0.20, 0.22))
		"hills": near = _col(Color(0.08, 0.06, 0.06), Color(0.30, 0.24, 0.18))
		_: near = _col(Color(0.05, 0.06, 0.06), Color(0.14, 0.18, 0.14))
	for y in range(int(HZ) + 1, 192):
		var k := clampf((y - HZ) / 60.0, 0.0, 1.0)
		ci.draw_rect(Rect2(0, y, W, 1), far.lerp(near, sqrt(k)))
	# river valley: water off to the left, mirroring the sky
	if zone == "river":
		var water := _col(Color(0.14, 0.10, 0.26), Color(0.78, 0.52, 0.62))
		var z := 200.0
		while z > 6.0:
			var z2 := z * 0.88
			var a := proj(-60.0, z)
			var b := proj(-8.0, z)
			var c := proj(-8.0, z2)
			var d := proj(-60.0, z2)
			ci.draw_primitive(PackedVector2Array([a, b, c, d]), PackedColorArray([water, water, water, water]), PackedVector2Array())
			z = z2
		for g in 30:
			var gz := 8.0 + Paint.h1(g * 1.7) * 150.0
			var gp := proj(-10.0 - Paint.h1(g * 3.1) * 45.0, gz)
			if Paint.h1(g + floorf(time * 4.0)) > 0.55:
				ci.draw_rect(Rect2(gp.floor(), Vector2(maxf(1.0, 12.0 / gz * 4.0), 1)), Color(1, 0.92, 0.85, 0.6))
	# the road
	var asphalt := _col(Color(0.09, 0.08, 0.12), Color(0.26, 0.23, 0.28))
	var z := 220.0
	while z > 5.0:
		var z2 := z * 0.9
		var c := asphalt.lerp(far, clampf((z - 40.0) / 200.0, 0.0, 0.7))
		ci.draw_primitive(PackedVector2Array([proj(-3.6, z), proj(3.6, z), proj(3.6, z2), proj(-3.6, z2)]), PackedColorArray([c, c, c, c]), PackedVector2Array())
		var e := _col(Color(0.35, 0.33, 0.35), Color(0.85, 0.82, 0.78))
		ci.draw_line(proj(3.3, z), proj(3.3, z2), e)
		ci.draw_line(proj(-3.3, z), proj(-3.3, z2), e)
		z = z2
	var dash := _col(Color(0.40, 0.36, 0.20), Color(0.95, 0.82, 0.35))
	var dz := 4.0 - fposmod(dist, 12.0)
	while dz < 200.0:
		if dz > 4.5:
			ci.draw_line(proj(0.0, dz), proj(0.0, dz + 4.0), dash, maxf(1.0, 18.0 / dz))
		dz += 12.0
	# roadside things, far to near
	objects.sort_custom(func(a, b): return a["z"] > b["z"])
	for o in objects:
		_draw_obj(ci, o, rim)
	# headlight glow on the road before the sun is up
	var beam := clampf(0.8 - prog, 0.0, 0.8) * 0.18
	if beam > 0.01:
		fan_poly(ci, PackedVector2Array([proj(-3.0, 6.0), proj(-1.0, 45.0), proj(3.0, 45.0), proj(4.5, 6.0)]), Color(1.0, 0.92, 0.6, beam))

	# hood
	var body := Color(0.10, 0.10, 0.13).lerp(Color(0.30, 0.31, 0.36), glow)
	fan_poly(ci, PackedVector2Array([Vector2(40, 200), Vector2(120, 182), Vector2(360, 182), Vector2(440, 200)]), body)
	ci.draw_line(Vector2(120, 182), Vector2(360, 182), rim, 1.0)
	_draw_cab(ci, glow, rim)


func fan_poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	var cols := PackedColorArray([col, col, col])
	for i in range(1, pts.size() - 1):
		ci.draw_primitive(PackedVector2Array([pts[0], pts[i], pts[i + 1]]), cols, PackedVector2Array())


func _draw_obj(ci: CanvasItem, o: Dictionary, rim: Color) -> void:
	var z: float = o["z"]
	var base := proj(o["x"], z)
	if base.x < -80 or base.x > W + 80:
		return
	var sc := F / z
	var h: float = o["h"] * sc
	var haze := clampf((z - 30.0) / 200.0, 0.0, 0.75)
	var far := _col(Color(0.12, 0.10, 0.20), Color(0.40, 0.32, 0.44))
	var dark := _col(Color(0.04, 0.04, 0.07), Color(0.13, 0.11, 0.17)).lerp(far, haze)
	match o["k"]:
		"pine":
			Paint.pine(ci, base.x, base.y, maxf(2.0, h), dark, rim if z < 80.0 else Color(0, 0, 0, 0))
		"tree", "willow":
			var w := h * (0.45 if o["k"] == "tree" else 0.7)
			ci.draw_rect(Rect2(base.x - maxf(1.0, sc * 0.15), base.y - h * 0.4, maxf(1.0, sc * 0.3), h * 0.4), dark)
			Paint.ellipse(ci, base - Vector2(0, h * 0.65), w, h * 0.38, dark.lerp(Color(0.12, 0.16, 0.12), 0.3 * (1.0 - haze)))
		"pole":
			ci.draw_rect(Rect2(base.x, base.y - h, maxf(1.0, sc * 0.25), h), dark)
			ci.draw_rect(Rect2(base.x - sc * 0.8, base.y - h + sc * 0.4, sc * 1.8, maxf(1.0, sc * 0.12)), dark)
		"post":
			ci.draw_rect(Rect2(base.x, base.y - h, maxf(1.0, sc * 0.12), h), dark)
			if z < 120.0:
				ci.draw_line(base - Vector2(0, h * 0.7), proj(o["x"], z + 3.0, 0.84), dark)
		"barn":
			var w := sc * 9.0
			var red := _col(Color(0.14, 0.05, 0.07), Color(0.48, 0.18, 0.16)).lerp(far, haze)
			ci.draw_rect(Rect2(base.x - w / 2, base.y - h * 0.65, w, h * 0.65), red)
			fan_poly(ci, PackedVector2Array([Vector2(base.x - w / 2 - 2, base.y - h * 0.65), Vector2(base.x, base.y - h), Vector2(base.x + w / 2 + 2, base.y - h * 0.65)]), red.darkened(0.3))
		"hay":
			Paint.ellipse(ci, base - Vector2(0, h * 0.5), h * 0.7, h * 0.5, _col(Color(0.14, 0.12, 0.08), Color(0.62, 0.52, 0.30)).lerp(far, haze))
		"house":
			var w := sc * 7.0
			var wall := _col(Color(0.09, 0.08, 0.12), Color(0.42, 0.36, 0.40)).lerp(far, haze)
			ci.draw_rect(Rect2(base.x - w / 2, base.y - h * 0.62, w, h * 0.62), wall)
			fan_poly(ci, PackedVector2Array([Vector2(base.x - w / 2 - 1, base.y - h * 0.62), Vector2(base.x, base.y - h), Vector2(base.x + w / 2 + 1, base.y - h * 0.62)]), wall.darkened(0.35))
			var lit := clampf(1.1 - prog, 0.0, 1.0) if o["c"] > 0.35 else 0.0
			var win := Color(0.15, 0.12, 0.16).lerp(Color(1.0, 0.80, 0.45), lit)
			ci.draw_rect(Rect2(base.x - w * 0.3, base.y - h * 0.45, maxf(1.0, w * 0.18), maxf(1.0, h * 0.14)), win)
			ci.draw_rect(Rect2(base.x + w * 0.12, base.y - h * 0.45, maxf(1.0, w * 0.18), maxf(1.0, h * 0.14)), win)
		"lamp":
			ci.draw_rect(Rect2(base.x, base.y - h, maxf(1.0, sc * 0.15), h), dark)
			var on := clampf(1.0 - prog, 0.0, 1.0)
			if on > 0.05:
				ci.draw_circle(Vector2(base.x, base.y - h), maxf(1.5, sc * 0.4), Color(1.0, 0.85, 0.5, on))
				Paint.glow(ci, Vector2(base.x, base.y - h), sc * 2.5, Color(1.0, 0.8, 0.45, 0.3 * on), 3)
		"diner":
			var w := sc * 10.0
			var wall := _col(Color(0.10, 0.10, 0.12), Color(0.50, 0.50, 0.52)).lerp(far, haze)
			ci.draw_rect(Rect2(base.x - w / 2, base.y - h * 0.7, w, h * 0.7), wall)
			ci.draw_rect(Rect2(base.x - w / 2, base.y - h * 0.55, w, maxf(1.0, h * 0.2)), Color(1.0, 0.85, 0.55, 0.8))
			if z < 70.0:
				var sgn := Color(1.0, 0.35, 0.45) if int(time * 1.5) % 4 != 0 else Color(0.5, 0.2, 0.25)
				PixelFont.draw(ci, Vector2(base.x - 10, base.y - h - 7), "EAT", sgn, 1, false)
		"sage":
			Paint.ellipse(ci, base - Vector2(0, h * 0.5), h * 1.2, h * 0.6, _col(Color(0.10, 0.10, 0.10), Color(0.48, 0.50, 0.40)).lerp(far, haze))
		"juniper":
			Paint.ellipse(ci, base - Vector2(0, h * 0.55), h * 0.4, h * 0.5, dark)
		"car":
			var w := sc * 1.9
			var cc := Color(0.10, 0.10, 0.12).lerp(far, haze)
			ci.draw_rect(Rect2(base.x - w / 2, base.y - h, w, h), cc)
			ci.draw_rect(Rect2(base.x - w * 0.35, base.y - h * 1.5, w * 0.7, h * 0.5), cc)
			var lights := clampf(1.0 - prog * 0.8, 0.2, 1.0)
			for side in [-1.0, 1.0]:
				var lp := Vector2(base.x + side * w * 0.32, base.y - h * 0.5)
				ci.draw_circle(lp, maxf(1.0, sc * 0.12), Color(1.0, 0.95, 0.8, lights))
				Paint.glow(ci, lp, sc * 0.8, Color(1.0, 0.92, 0.7, 0.35 * lights), 3)


func _draw_cab(ci: CanvasItem, glow: float, rim: Color) -> void:
	var trim := Color(0.06, 0.05, 0.07).lerp(Color(0.12, 0.11, 0.13), glow)
	var dash := Color(0.08, 0.07, 0.09).lerp(Color(0.16, 0.15, 0.17), glow)
	# roof liner + A-pillars
	ci.draw_rect(Rect2(0, 0, W, 12), trim)
	fan_poly(ci, PackedVector2Array([Vector2(0, 0), Vector2(46, 0), Vector2(14, 198), Vector2(0, 198)]), trim)
	fan_poly(ci, PackedVector2Array([Vector2(W, 0), Vector2(W - 46, 0), Vector2(W - 14, 198), Vector2(W, 198)]), trim)
	ci.draw_line(Vector2(46, 0), Vector2(14, 198), rim.darkened(0.3), 1.0)
	# rear-view mirror and a swinging pine air freshener
	ci.draw_rect(Rect2(238, 8, 4, 8), trim)
	ci.draw_rect(Rect2(212, 14, 56, 14), Color(0.05, 0.04, 0.06))
	for y in 10:
		ci.draw_rect(Rect2(214, 16 + y, 52, 1), _col(Color(0.10, 0.08, 0.20), Color(0.60, 0.42, 0.58)).lerp(Color(0.08, 0.07, 0.10), y / 10.0))
	var swing := sin(time * 1.6) * 0.25 + bend * 0.2
	var hang := Vector2(232, 28)
	var tip := hang + Vector2.from_angle(PI * 0.5 + swing) * 20.0
	ci.draw_line(hang, tip, Color(0.8, 0.8, 0.8, 0.6))
	var pd := Vector2.from_angle(PI * 0.5 + swing)
	var pn := pd.orthogonal()
	fan_poly(ci, PackedVector2Array([tip, tip + pd * 12.0 + pn * 5.0, tip + pd * 12.0 - pn * 5.0]), Color(0.20, 0.50, 0.28))
	# dashboard
	fan_poly(ci, PackedVector2Array([Vector2(0, 196), Vector2(W, 196), Vector2(W, H), Vector2(0, H)]), dash)
	ci.draw_line(Vector2(0, 196), Vector2(W, 196), rim.darkened(0.2), 1.0)
	ci.draw_rect(Rect2(150, 198, 180, 2), dash.darkened(0.4))
	# instrument cluster behind the wheel
	Paint.ellipse(ci, Vector2(140, 222), 52, 18, dash.darkened(0.35))
	for g in 2:
		var gc := Vector2(118 + g * 46, 224)
		ci.draw_circle(gc, 13, Color(0.03, 0.03, 0.04))
		Paint.ring(ci, gc, 12, Color(1.0, 0.62, 0.30, 0.8), 1.0, 0.75)
		var a := PI * 0.8 + (0.55 if g == 0 else 0.35) * PI * 1.4 + sin(time * 2.0 + g) * 0.02
		ci.draw_line(gc, gc + Vector2.from_angle(a) * 10.0, Color(1.0, 0.35, 0.25))
	PixelFont.draw(ci, Vector2(130, 240), "55", Color(1.0, 0.62, 0.30, 0.8), 1, false)
	# steering wheel
	var wc := Vector2(140, 330)
	ci.draw_arc(wc, 118, PI * 1.12 + wheel, PI * 1.88 + wheel, 48, Color(0.04, 0.04, 0.05), 13.0)
	ci.draw_arc(wc, 122, PI * 1.2 + wheel, PI * 1.55 + wheel, 24, rim.darkened(0.2), 1.0)
	for sgn in [-1.0, 1.0]:
		var a: float = PI * 1.5 + sgn * 0.9 + wheel
		ci.draw_line(wc + Vector2.from_angle(a) * 50.0, wc + Vector2.from_angle(a) * 112.0, Color(0.05, 0.05, 0.06), 9.0)
	# radio head unit with two knobs
	var rr := Rect2(226, 204, 112, 40)
	ci.draw_rect(rr, Color(0.03, 0.03, 0.04))
	ci.draw_rect(Rect2(rr.position + Vector2(18, 4), Vector2(76, 20)), Color(0.10, 0.06, 0.03))
	_radio_text(ci, rr.position + Vector2(21, 7), 18)
	for kn in 2:
		var kc := Vector2(240 + kn * 84, 229)
		ci.draw_circle(kc, 8, Color(0.16, 0.16, 0.18))
		ci.draw_circle(kc, 6, Color(0.24, 0.24, 0.27))
		var a := -PI * 0.75 + (vol if kn == 0 else fposmod(knob_tune, 1.0)) * PI * 1.5
		ci.draw_line(kc, kc + Vector2.from_angle(a) * 6.0, Color(0.9, 0.85, 0.75))
		PixelFont.draw(ci, kc + Vector2(-6, 10), "VOL" if kn == 0 else "TUNE", Color(0.7, 0.65, 0.6, 0.7), 1, false)
	# GPS on its dash mount
	ci.draw_rect(Rect2(392, 186, 6, 14), Color(0.05, 0.05, 0.06))
	ci.draw_rect(Rect2(356, 134, 100, 56), Color(0.02, 0.02, 0.03))
	_draw_gps(ci, Rect2(358, 136, 96, 52))

	# center console: cupholders, the espresso, the ashtray and cigarette
	Paint.ellipse(ci, Vector2(303, 258), 16, 8, Color(0.03, 0.03, 0.04))
	Paint.ellipse(ci, Vector2(363, 258), 22, 9, Color(0.18, 0.17, 0.18))
	Paint.ellipse(ci, Vector2(363, 257), 18, 7, Color(0.10, 0.10, 0.11))
	for a in 5:
		ci.draw_rect(Rect2(352 + a * 5, 255 + a % 2, 3, 1), Color(0.45, 0.44, 0.42, 0.6))   # ash
	if sip_state == 0:
		_cup(ci, Vector2(303, 250), 1.0)
	else:
		var k := [0.0, sip_t / 0.8, 1.0, 1.0 - sip_t / 0.8][sip_state] as float
		_cup(ci, Vector2(303, 250).lerp(Vector2(250, 236), k), 1.0 + k * 1.8)
	if cig_state == 0:
		_cigarette(ci, _ember_rest(), Vector2(351, 249), 1.0, 1.0)
	else:
		var k := [0.0, cig_t / 0.9, 1.0, 1.0 - cig_t / 0.9][cig_state] as float
		var draw := 1.0 if cig_state == 2 else 0.0
		var e := _ember_rest().lerp(Vector2(262, 226), k)
		var f := Vector2(351, 249).lerp(Vector2(226, 268), k)
		_cigarette(ci, e, f, 1.0 + k * 1.5, 1.0 + draw * (1.5 + 0.5 * sin(time * 20.0)))
	for w in wisps:
		var a: float = (1.0 - w["t"] / 3.2) * (0.45 if w["c"] == 0 else 0.35)
		var wp: Vector2 = w["p"]
		ci.draw_rect(Rect2(wp.floor(), Vector2(1, 2)), Color(0.9, 0.9, 0.95, a))
	for p in smoke:
		if p["t"] < 0.0:
			continue
		var a: float = 0.22 * (1.0 - p["t"] / 7.0)
		Paint.ellipse(ci, p["p"], p["r"], p["r"] * 0.7, Color(0.85, 0.85, 0.92, a))


func _cup(ci: CanvasItem, c: Vector2, s: float) -> void:
	var w := 9.0 * s
	ci.draw_rect(Rect2(c.x - w, c.y - 2 * s, w * 2, 10 * s), Color(0.88, 0.86, 0.82))
	ci.draw_rect(Rect2(c.x - w, c.y - 2 * s, 2 * s, 10 * s), Color(1, 1, 1))
	ci.draw_rect(Rect2(c.x + w - 2 * s, c.y - 2 * s, 2 * s, 10 * s), Color(0.70, 0.68, 0.66))
	Paint.ellipse(ci, c - Vector2(0, 2 * s), w, 3 * s, Color(0.95, 0.93, 0.90))
	if cup > 0.0:
		Paint.ellipse(ci, c - Vector2(0, 2 * s), w * 0.8, 2.2 * s, Color(0.22, 0.12, 0.06))
		Paint.ring(ci, c - Vector2(0, 2 * s), w * 0.6 * cup, Color(0.75, 0.52, 0.30, 0.8), 0.3)
	ci.draw_arc(c + Vector2(w + 2 * s, 3 * s), 3.0 * s, -PI * 0.5, PI * 0.5, 10, Color(0.85, 0.83, 0.80), maxf(1.0, s))


func _cigarette(ci: CanvasItem, ember: Vector2, filter_end: Vector2, s: float, heat: float) -> void:
	if cig <= 0.0 and not cig_lit:
		ci.draw_line(filter_end, filter_end.lerp(ember, 0.25), Color(0.85, 0.55, 0.30), maxf(1.0, 2.0 * s))   # a butt
		return
	var along := (ember - filter_end)
	var filt := filter_end + along * 0.22
	ci.draw_line(filter_end, filt, Color(0.85, 0.55, 0.30), maxf(1.0, 2.0 * s))
	ci.draw_line(filt, ember - along.normalized() * 2.0 * s, Color(0.95, 0.94, 0.90), maxf(1.0, 2.0 * s))
	ci.draw_line(ember - along.normalized() * 2.0 * s, ember, Color(0.55, 0.52, 0.50), maxf(1.0, 2.0 * s))
	if cig_lit:
		var hot := Color(1.0, 0.35 + 0.25 * (heat - 1.0), 0.1)
		ci.draw_circle(ember, maxf(1.0, 1.2 * s), hot)
		Paint.glow(ci, ember, 3.0 + 2.5 * heat, Color(1.0, 0.45, 0.15, 0.22 * heat), 3)
