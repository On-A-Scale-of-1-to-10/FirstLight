extends GameScene
## The creek, as an isometric diorama.
##
## Simulation lives in flat "world" coordinates: x runs downstream, y runs
## across the creek (far bank -> near bank), z is height. Everything is drawn
## through P() / P3(), a 2:1 isometric projection, so the river runs diagonally
## from the upper left to the lower right and the fly line can arc through the air.
##
## CAST:  aim with mouse / arrows. Hold SPACE: the rod sweeps up slowly and the
##        line lifts off the water and unrolls behind you. Let go as it
##        straightens (soft tick + glint). The forward cast unrolls and the line
##        settles onto the water, the fly first.
## MEND:  each point of the line drifts with the current under it; the fast
##        tongue bellies the line and drags the fly. A / LEFT mends upstream,
##        D / RIGHT downstream.
## TAKE:  a drag-free drift over a fish gets a rise. Wait a beat, then lift.

enum S { READY, BACKCAST, FORWARD, LAYDOWN, DRIFT, RISE, FIGHT, LANDED, RELEASE, PICKUP }

# --- isometric projection
const A := 0.85
const OX := 182.9
const OY := 37.0

const WATER_TOP := 64.0
const WATER_BOT := 204.0
const BANK_FAR_Z := 6.0
const BANK_NEAR_Z := 3.0
const N := 22
const BACK_TIME := 1.7     # slow, gentle lift and backcast
const FWD_TIME := 1.4
const MAX_CAST := 230.0
const FLY_W := 0.25
const ROD := 30.0
const E_READY := 0.75
const E_TOP := 1.78        # rod drifts just past vertical on the backcast
const E_STOP := 0.6        # forward stop
const E_FISH := 0.42       # fishing the drift

const SPECIES := [
	{"name": "BROWN TROUT", "back": Color(0.36, 0.30, 0.16), "side": Color(0.80, 0.62, 0.30), "belly": Color(0.97, 0.86, 0.56),
	 "stripe": Color(0, 0, 0, 0), "spot": Color(0.14, 0.08, 0.06), "spot2": Color(0.85, 0.25, 0.15), "slash": false},
	{"name": "RAINBOW TROUT", "back": Color(0.28, 0.36, 0.32), "side": Color(0.62, 0.68, 0.64), "belly": Color(0.96, 0.95, 0.92),
	 "stripe": Color(0.92, 0.45, 0.55, 0.8), "spot": Color(0.10, 0.10, 0.12), "spot2": Color(0, 0, 0, 0), "slash": false},
	{"name": "BROOK TROUT", "back": Color(0.18, 0.24, 0.16), "side": Color(0.36, 0.42, 0.26), "belly": Color(0.96, 0.52, 0.25),
	 "stripe": Color(0, 0, 0, 0), "spot": Color(0.88, 0.82, 0.52), "spot2": Color(0.92, 0.22, 0.28), "slash": false},
	{"name": "CUTTHROAT TROUT", "back": Color(0.36, 0.36, 0.22), "side": Color(0.86, 0.72, 0.42), "belly": Color(0.96, 0.88, 0.70),
	 "stripe": Color(0.92, 0.55, 0.42, 0.35), "spot": Color(0.10, 0.08, 0.06), "spot2": Color(0, 0, 0, 0), "slash": true},
]

var state := S.READY
var st_t := 0.0
var calm := 0.6
var angler := Vector2(240, 214)
var hand2 := Vector2(242, 212)
var hand3 := Vector3(242, 212, 17)
var rod_dir2 := Vector2(0.2, -1.0).normalized()
var elev := E_READY
var elev_start := E_READY
var tip3 := Vector3.ZERO
var rod_tip := Vector2.ZERO          # ground position of the rod tip (sim anchor)
var target := Vector2(250, 110)
var mouse_aim := false

# line on the water (2D sim)
var pts := PackedVector2Array()
var seg := 5.0
var seg_max := 7.0
var mend_queue := 0.0
var mend_cd := 0.0
var lift := 0.0
var drag_level := 0.0
var drift_t := 0.0
var swing_t := 0.0
var fly := Vector2.ZERO

# line in the air (3D, for the cast)
var air_pts := PackedVector3Array()
var from_pts := PackedVector3Array()
var fwd_end := PackedVector3Array()
var lay_target := PackedVector2Array()
var anim_from := PackedVector3Array()
var cast_axis := Vector2.UP
var back_len := 80.0
var fwd_len := 120.0
var cast_t := 0.0
var ticked := false
var land := Vector2.ZERO
var land_slack := 1.14
var land_splash := 0.15
var lay_time := 1.0

var rings: Array = []
var msg := ""
var msg_t := 99.0
var streaks: Array = []
var mists: Array = []
var trees: Array = []
var tufts: Array = []
var fish: Array = []
var rocks := [
	{"p": Vector2(300, 134), "r": 7.0},
	{"p": Vector2(150, 150), "r": 6.0},
	{"p": Vector2(360, 96), "r": 5.0},
]
var rise_fish: Dictionary = {}
var fight: Dictionary = {}
var caught: Dictionary = {}
var catch_count := 0
var natural_rise_t := 3.0
var show_hints := true
var sky: ColorRect
var sky_p := 1.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	calm = float(game_state().get("calm", 0.6))
	sky = make_sky(Rect2(0, 0, W, H), 0.55, sky_p)
	(sky.material as ShaderMaterial).set_shader_parameter("sun_x", 0.84)
	make_fg()
	if synth():
		synth().set_mode(Synth.Mode.CREEK)
	for i in 170:
		streaks.append({"p": Vector2(rng.randf_range(-200, 520), rng.randf_range(WATER_TOP + 2, WATER_BOT - 2))})
	for i in 7:
		mists.append({"p": Vector2(rng.randf_range(-150, 500), rng.randf_range(WATER_TOP + 6, WATER_BOT - 20)), "w": rng.randf_range(40, 80)})
	for i in 190:
		var ty := rng.randf_range(-26, 58)
		trees.append({"p": Vector2(-380 + i * 5.0 + rng.randf_range(0, 8), ty), "h": rng.randf_range(22, 40) + (58.0 - ty) * 0.25})
	trees.sort_custom(func(a, b): return a["p"].x + a["p"].y < b["p"].x + b["p"].y)
	for i in 220:
		tufts.append({"p": Vector2(rng.randf_range(-100, 520), rng.randf_range(WATER_BOT + 3, 420)), "h": rng.randf_range(2, 6), "bush": false})
	for i in 16:
		var bp := Vector2(rng.randf_range(-60, 420), rng.randf_range(WATER_BOT + 30, 400))
		if bp.distance_to(angler) > 40.0:
			tufts.append({"p": bp, "h": rng.randf_range(5, 9), "bush": true})
	tufts.sort_custom(func(a, b): return a["p"].x + a["p"].y < b["p"].x + b["p"].y)
	for i in 4:
		fish.append(_new_fish())
	_update_rod()
	air_pts = _ready_line()
	_say("CEDAR FORK. %d:%02d AM. BREATHE." % [6, 31], 4.0)


# ================================================================ projection
func P(w: Vector2, z := 0.0) -> Vector2:
	return Vector2(OX + (w.x - w.y) * A, OY + (w.x + w.y) * A * 0.5 - z * A).floor()


func P3(v: Vector3) -> Vector2:
	return P(Vector2(v.x, v.y), v.z)


func unP(s: Vector2) -> Vector2:
	var u := (s.x - OX) / A
	var v := (s.y - OY) / (A * 0.5)
	return Vector2((u + v) * 0.5, (v - u) * 0.5)


func quad(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([a, b, c, d]), col)


# ===================================================================== world
func current_at(p: Vector2) -> Vector2:
	if p.y < WATER_TOP or p.y > WATER_BOT:
		return Vector2.ZERO
	var u := (p.y - WATER_TOP) / (WATER_BOT - WATER_TOP)
	var s := (11.0 + 34.0 * exp(-pow((u - 0.56) / 0.18, 2.0))) * 1.0
	s *= 0.4 + 0.6 * smoothstep(0.0, 0.1, u)
	s *= 0.4 + 0.6 * (1.0 - smoothstep(0.88, 1.0, u))
	s *= 0.9 + 0.1 * sin(p.x * 0.03 + time * 0.8 + u * 5.0)
	for r in rocks:
		var rp: Vector2 = r["p"]
		var rr: float = r["r"]
		var dx := p.x - rp.x
		var dy := p.y - rp.y
		if dx > -rr and dx < 55.0 and absf(dy) < rr + 5.0:
			var k := (1.0 - clampf(dx / 55.0, 0.0, 1.0)) * (1.0 - absf(dy) / (rr + 5.0))
			s *= 1.0 - 0.85 * k
	return Vector2(s, 0.0)


func _new_fish() -> Dictionary:
	var spots: Array = []
	for r in rocks:
		var rp: Vector2 = r["p"]
		spots.append(rp + Vector2(10.0 + r["r"], rng.randf_range(-2, 2)))
	spots.append(Vector2(rng.randf_range(80, 340), lerpf(WATER_TOP, WATER_BOT, 0.22)))
	spots.append(Vector2(rng.randf_range(80, 340), lerpf(WATER_TOP, WATER_BOT, 0.34)))
	spots.append(Vector2(rng.randf_range(100, 320), lerpf(WATER_TOP, WATER_BOT, 0.80)))
	var p: Vector2 = spots[rng.randi() % spots.size()]
	for f in fish:
		if (f["p"] as Vector2).distance_to(p) < 20.0:
			p += Vector2(rng.randf_range(30, 60), 0)
	p.x = clampf(p.x, 60, 360)
	return {"p": p, "spook": 0.0, "wary": 0.0, "size": rng.randf_range(0.55, 1.0), "ph": rng.randf() * TAU, "alpha": 0.0}


func _spook(f: Dictionary) -> void:
	f["spook"] = rng.randf_range(7.0, 12.0)
	f["dart"] = 1.0


func _ring(p: Vector2, r: float, life := 1.6, strength := 1.0) -> void:
	rings.append({"p": p, "r": r, "t": 0.0, "life": life, "s": strength})


func _say(text: String, life := 2.6) -> void:
	msg = text
	msg_t = -life


func _set_state(s: int) -> void:
	state = s
	st_t = 0.0


func _update_rod() -> void:
	tip3 = hand3 + Vector3(rod_dir2.x * cos(elev) * ROD, rod_dir2.y * cos(elev) * ROD, sin(elev) * ROD)
	rod_tip = Vector2(tip3.x, tip3.y)


func _aim_rod(dir: Vector2, e: float, delta: float, rate := 4.0) -> void:
	rod_dir2 = rod_dir2.lerp(dir.normalized(), minf(1.0, delta * rate)).normalized()
	elev = lerpf(elev, e, minf(1.0, delta * rate * 0.6))
	_update_rod()


## Height of a resting line point: it hangs from the rod tip down to the water.
func _air_z(p: Vector2) -> float:
	return tip3.z * pow(maxf(0.0, 1.0 - p.distance_to(rod_tip) / 22.0), 1.5)


func _ready_line() -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(N + 1)
	var perp := rod_dir2.orthogonal()
	for i in N + 1:
		var t := float(i) / N
		var xy := rod_tip + rod_dir2 * (t * 40.0) + perp * sin(t * PI + time * 0.5) * 0.8
		out[i] = Vector3(xy.x, xy.y, tip3.z * pow(maxf(0.0, 1.0 - t * 3.0), 2.0))
	return out


func _drift_line3() -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(N + 1)
	for i in N + 1:
		var bump := lift * sin(PI * float(i) / N) * 4.0
		out[i] = Vector3(pts[i].x, pts[i].y, _air_z(pts[i]) + bump)
	out[0] = tip3
	return out


# ==================================================================== update
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_aim = true


func _process(delta: float) -> void:
	time += delta
	st_t += delta
	msg_t += delta
	sky_p = minf(1.45, sky_p + delta * 0.0015)
	set_sky(sky, sky_p)
	if Input.is_action_just_pressed("hints"):
		show_hints = not show_hints
	if OS.is_debug_build() and Input.is_key_pressed(KEY_F6) and state == S.READY:
		fly = target  # dev: instant hook
		rise_fish = fish[0]
		_hook()

	_update_world(delta)
	match state:
		S.READY: _st_ready(delta)
		S.BACKCAST: _st_backcast(delta)
		S.FORWARD: _st_forward(delta)
		S.LAYDOWN: _st_laydown(delta)
		S.DRIFT: _st_drift(delta)
		S.RISE: _st_rise(delta)
		S.FIGHT: _st_fight(delta)
		S.LANDED: _st_landed(delta)
		S.RELEASE: _st_release(delta)
		S.PICKUP: _st_pickup(delta)
	fg.queue_redraw()


func _update_world(delta: float) -> void:
	for s in streaks:
		var p: Vector2 = s["p"]
		p += current_at(p) * delta
		if p.x > 520:
			p = Vector2(-200, rng.randf_range(WATER_TOP + 2, WATER_BOT - 2))
		s["p"] = p
	for m in mists:
		var mp: Vector2 = m["p"]
		mp.x += delta * 3.0
		if mp.x > 520:
			mp.x = -180
		m["p"] = mp
	for r in rings:
		r["t"] += delta
	rings = rings.filter(func(r): return r["t"] < r["life"])

	for f in fish:
		f["alpha"] = minf(1.0, f["alpha"] + delta * 0.5)
		if f["spook"] > 0.0:
			f["spook"] -= delta
			if f.has("dart") and f["dart"] > 0.0:
				f["dart"] -= delta
				f["p"] += Vector2(-60, rng.randf_range(-20, 20)) * delta
			if f["spook"] <= 0.0:
				var nf := _new_fish()
				f["p"] = nf["p"]
				f["wary"] = 0.0
				f["alpha"] = 0.0
				f.erase("dart")
		else:
			f["wary"] = maxf(0.0, f["wary"] - delta * 0.05)

	natural_rise_t -= delta
	if natural_rise_t <= 0.0:
		natural_rise_t = rng.randf_range(5.0, 12.0)
		var calm_fish := fish.filter(func(f): return f["spook"] <= 0.0)
		if calm_fish.size() > 0 and state != S.FIGHT:
			var f: Dictionary = calm_fish[rng.randi() % calm_fish.size()]
			_ring(f["p"], 10.0, 2.4, 0.7)
			if synth():
				synth().plip(0.35)


func _aim(delta: float, keys := true) -> void:
	var dir := Vector2.ZERO
	if keys:
		dir = Vector2(Input.get_axis("left", "right"), Input.get_axis("up", "down"))
	if dir != Vector2.ZERO:
		mouse_aim = false
		target = unP(P(target) + dir * 110.0 * delta)
	elif mouse_aim:
		target = unP(get_global_mouse_position())
	target.y = clampf(target.y, WATER_TOP + 6, WATER_BOT - 10)
	var s := P(target)
	s.x = clampf(s.x, 12, W - 12)
	s.y = clampf(s.y, 12, H - 24)
	target = unP(s)
	target.y = clampf(target.y, WATER_TOP + 6, WATER_BOT - 10)
	if hand2.distance_to(target) > MAX_CAST:
		target = hand2 + (target - hand2).normalized() * MAX_CAST


func _cast_window() -> float:
	return 0.06 + 0.07 * calm


# ------------------------------------------------------------------- casting
func _st_ready(delta: float) -> void:
	_aim(delta)
	_aim_rod(target - hand2, E_READY, delta, 3.0)
	air_pts = _ready_line()
	if Input.is_action_just_pressed("act"):
		_begin_backcast(air_pts)


func _begin_backcast(from: PackedVector3Array) -> void:
	from_pts = from.duplicate()
	cast_axis = (target - hand2).normalized()
	back_len = clampf(hand2.distance_to(target) * 0.7, 40.0, 160.0)
	cast_t = 0.0
	ticked = false
	elev_start = elev
	if synth():
		synth().whoosh(0.4, 1.5)
	_set_state(S.BACKCAST)


func _backcast_line(u: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(N + 1)
	var back := -cast_axis
	var L := back_len
	var a := L * smoothstep(0.08, 1.0, u)
	var top := tip3.z
	var lift_k := smoothstep(0.0, 0.45, u)
	var sag := maxf(0.0, u - 1.05) * 26.0
	for i in N + 1:
		var s := float(i) / N * L
		var k := s / L
		var p: Vector3
		if s <= a:
			p = Vector3(tip3.x + back.x * s, tip3.y + back.y * s, top + s * 0.06 - sag * k * k)
		else:
			var d := s - a
			var ax := a - d
			p = Vector3(tip3.x + back.x * ax, tip3.y + back.y * ax, top + a * 0.06 - 4.0 - d * 0.05 - sag * k * k)
		p.z = maxf(0.0, p.z)
		out[i] = from_pts[i].lerp(p, lift_k)
	out[0] = tip3
	return out


func _st_backcast(delta: float) -> void:
	cast_t += delta / BACK_TIME
	rod_dir2 = rod_dir2.lerp(cast_axis, minf(1.0, delta * 5.0)).normalized()
	elev = lerpf(elev_start, E_TOP, smoothstep(0.0, 0.8, cast_t)) + maxf(0.0, cast_t - 1.0) * 0.3
	_update_rod()
	air_pts = _backcast_line(cast_t)
	if cast_t >= 1.0 and not ticked:
		ticked = true
		if synth():
			synth().tick()
	if not Input.is_action_pressed("act"):
		if cast_t < 0.22:
			_settle_to_ready()  # just a tap: retrieve
		else:
			_release_cast()
	elif cast_t > 1.85:
		_release_cast()


func _release_cast() -> void:
	var dt := cast_t - 1.0
	var d := target - hand2
	var dist := minf(d.length(), MAX_CAST)
	var dir := d.normalized()
	var q := ""
	if absf(dt) <= _cast_window():
		land = hand2 + dir * dist
		land_slack = 1.14
		land_splash = 0.12
		lay_time = 1.1
		q = "A TIGHT, QUIET LOOP."
	elif dt < 0.0 and dt > -0.35:
		land = hand2 + dir * dist * 0.85 + Vector2(rng.randf_range(-8, 8), rng.randf_range(-6, 6))
		land_slack = 1.28
		land_splash = 0.4
		lay_time = 0.8
		q = "A LITTLE EARLY. TAILING LOOP."
	elif dt <= -0.35:
		land = hand2 + dir * dist * 0.55 + Vector2(rng.randf_range(-10, 10), rng.randf_range(-6, 6))
		land_slack = 1.3
		land_splash = 0.5
		lay_time = 0.7
		q = "TOO SOON. THE ROD NEVER LOADED."
	elif dt < 0.35:
		land = hand2 + dir * dist * 0.8 + Vector2(rng.randf_range(-14, 14), rng.randf_range(-8, 8))
		land_slack = 1.1
		land_splash = 0.9
		lay_time = 0.35
		q = "LATE. THE LINE SLAPPED DOWN."
	else:
		land = hand2 + dir * dist * 0.5 + Vector2(rng.randf_range(-10, 10), 0)
		land_slack = 1.15
		land_splash = 1.0
		lay_time = 0.3
		q = "THE LINE COLLAPSED BEHIND YOU."
	land.y = clampf(land.y, WATER_TOP + 4, WATER_BOT - 8)
	cast_axis = (land - hand2).normalized()
	var stop_tip := hand2 + cast_axis * cos(E_STOP) * ROD
	fwd_len = maxf(20.0, stop_tip.distance_to(land))
	from_pts = air_pts.duplicate()
	elev_start = elev
	_say(q, 2.4)
	if synth():
		synth().whoosh(0.55, 1.3)
	_set_state(S.FORWARD)


func _forward_line(v: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(N + 1)
	var L := lerpf(back_len, fwd_len, smoothstep(0.0, 0.9, v))
	var a := L * v
	var top := tip3.z
	var slope := top * 0.4 / maxf(fwd_len, 1.0)
	var blend := smoothstep(0.0, 0.3, v)
	for i in N + 1:
		var s := float(i) / N * L
		var p: Vector3
		if s <= a:
			p = Vector3(tip3.x + cast_axis.x * s, tip3.y + cast_axis.y * s,
				top - s * slope + sin(PI * s / maxf(a, 1.0)) * 2.0)
		else:
			var d := s - a
			var ax := a - d
			p = Vector3(tip3.x + cast_axis.x * ax, tip3.y + cast_axis.y * ax, top - a * slope - 3.5 - d * 0.03)
		p.z = maxf(0.5, p.z)
		out[i] = from_pts[i].lerp(p, blend)
	out[0] = tip3
	return out


func _st_forward(_delta: float) -> void:
	var v := clampf(st_t / FWD_TIME, 0.0, 1.0)
	rod_dir2 = cast_axis
	elev = lerpf(elev_start, E_STOP, smoothstep(0.0, 0.55, v))
	_update_rod()
	air_pts = _forward_line(smoothstep(0.0, 1.0, v))
	if v >= 1.0:
		fwd_end = air_pts.duplicate()
		lay_target = _layout_pts()
		_set_state(S.LAYDOWN)


func _layout_pts() -> PackedVector2Array:
	var final_tip := hand2 + cast_axis * cos(E_FISH) * ROD
	var straight := land - final_tip
	var L := straight.length() * land_slack
	seg = L / N
	seg_max = seg * 1.45
	var out := PackedVector2Array()
	out.resize(N + 1)
	var perp := straight.orthogonal().normalized()
	var amp := (land_slack - 1.0) * straight.length() * 0.25
	for i in N + 1:
		var t := float(i) / N
		out[i] = final_tip.lerp(land, t) + perp * sin(t * PI * 3.0) * amp * sin(t * PI)
	return out


func _st_laydown(_delta: float) -> void:
	var k := clampf(st_t / lay_time, 0.0, 1.0)
	elev = lerpf(E_STOP, E_FISH, smoothstep(0.0, 1.0, k))
	_update_rod()
	var ek := smoothstep(0.0, 1.0, k)
	air_pts.resize(N + 1)
	for i in N + 1:
		var s01 := float(i) / N
		var drop := smoothstep(0.0, 1.0, k * 1.5 - (1.0 - s01) * 0.5)  # the fly touches first
		var xy := Vector2(fwd_end[i].x, fwd_end[i].y).lerp(lay_target[i], ek)
		air_pts[i] = Vector3(xy.x, xy.y, lerpf(fwd_end[i].z, _air_z(lay_target[i]), drop))
	air_pts[0] = tip3
	if k >= 1.0:
		_land_line()


func _land_line() -> void:
	pts = lay_target.duplicate()
	fly = pts[N]
	_ring(fly, 3.0 + land_splash * 10.0, 1.2, 0.5 + land_splash)
	if synth():
		synth().splash(0.15 + land_splash * 0.8)
	for f in fish:
		if f["spook"] > 0.0:
			continue
		var d: float = (f["p"] as Vector2).distance_to(fly)
		if (land_splash > 0.5 and d < 10.0 + 40.0 * land_splash) or d < 6.0:
			_spook(f)
			_say("A SHADOW BOLTS FOR COVER.", 2.2)
	drag_level = 0.0
	drift_t = 0.0
	swing_t = 0.0
	mend_queue = 0.0
	_set_state(S.DRIFT)


func _settle_to_ready() -> void:
	anim_from = air_pts.duplicate()
	if synth():
		synth().whoosh(0.3, 0.9)
	_set_state(S.PICKUP)


func _st_pickup(delta: float) -> void:
	_aim(delta)
	_aim_rod(target - hand2, E_READY, delta, 3.0)
	var k := smoothstep(0.0, 1.0, clampf(st_t / 0.9, 0.0, 1.0))
	var rl := _ready_line()
	air_pts.resize(N + 1)
	for i in N + 1:
		air_pts[i] = anim_from[i].lerp(rl[i], k) if anim_from.size() == N + 1 else rl[i]
	if st_t > 0.9:
		_set_state(S.READY)


# ------------------------------------------------------------------- drifting
func _st_drift(delta: float) -> void:
	drift_t += delta
	_aim(delta, false)
	_aim_rod(fly - hand2, E_FISH, delta, 1.5)
	mend_cd -= delta
	if mend_cd <= 0.0:
		if Input.is_action_just_pressed("left"):
			_mend(-1.0)
		elif Input.is_action_just_pressed("right"):
			_mend(1.0)
	_simulate_line(delta)
	_fish_interest(delta)
	if state != S.DRIFT:
		return
	swing_t = swing_t + delta if drag_level > 0.75 else 0.0
	var fs := P(fly)
	if Input.is_action_just_pressed("act"):
		_begin_backcast(_drift_line3())  # pick up straight into the next backcast
	elif swing_t > 1.5:
		_say("THE FLY SWUNG ACROSS. PICK UP AND TRY AGAIN.", 2.2)
		air_pts = _drift_line3()
		_settle_to_ready()
	elif fs.x > W - 4 or fs.y > H - 4 or drift_t > 40.0 or fly.y > WATER_BOT - 2:
		_say("END OF THE DRIFT.", 1.6)
		air_pts = _drift_line3()
		_settle_to_ready()


func _mend(dir: float) -> void:
	mend_queue += dir * 26.0
	seg = minf(seg * 1.04, seg_max)
	mend_cd = 0.35
	lift = 1.0
	if synth():
		synth().whoosh(0.3, 0.6)


func _simulate_line(delta: float) -> void:
	pts[0] = rod_tip
	if absf(mend_queue) > 0.05:
		var stp := mend_queue * minf(1.0, delta * 9.0)
		mend_queue -= stp
		for i in range(1, N):
			var t := float(i) / N
			var q := pts[i]
			q.x += stp * sin(PI * t * 0.95)
			pts[i] = q
	lift = maxf(0.0, lift - delta * 2.2)
	for i in range(1, N + 1):
		if pts[i].distance_to(rod_tip) > 16.0:
			pts[i] += current_at(pts[i]) * delta
	var before := pts[N]
	for _it in 8:
		pts[0] = rod_tip
		for i in N:
			var a := pts[i]
			var b := pts[i + 1]
			var d := b - a
			var dist := d.length()
			if dist > seg and dist > 0.0001:
				var excess := (dist - seg) / dist
				var wa := 0.0 if i == 0 else 0.5
				var wb := FLY_W if i + 1 == N else 0.5
				var sum := wa + wb
				pts[i] = a + d * excess * (wa / sum)
				pts[i + 1] = b - d * excess * (wb / sum)
	var disp := pts[N] - before
	fly = pts[N]
	var dspeed := disp.length() / maxf(delta, 0.001)
	var td := clampf((dspeed - 4.5) / 16.0, 0.0, 1.0)
	drag_level = lerpf(drag_level, td, minf(1.0, delta * 6.0))


func _fish_interest(delta: float) -> void:
	for f in fish:
		if f["spook"] > 0.0:
			continue
		var d: float = (f["p"] as Vector2).distance_to(fly)
		if d > 22.0:
			continue
		if drag_level > 0.5:
			f["wary"] += delta * 1.5
			if f["wary"] > 1.0:
				_spook(f)
				_say("THE FLY DRAGGED. IT WASN'T FOOLED.", 2.4)
		elif drift_t > 0.4:
			var chance: float = delta * 3.0 * (1.0 - drag_level / 0.5) * (0.7 + 0.5 * calm) * (1.0 - f["wary"] * 0.6)
			if rng.randf() < chance:
				rise_fish = f
				_ring(fly, 12.0, 1.6, 1.3)
				if synth():
					synth().plip(1.0)
					synth().splash(0.25)
				_set_state(S.RISE)
				return


func _st_rise(delta: float) -> void:
	_simulate_line(delta)
	var lo := 0.1
	var hi := 0.1 + 0.45 + 0.2 * calm
	if Input.is_action_just_pressed("act"):
		if st_t < lo:
			_miss("TOO QUICK. YOU PULLED IT FROM ITS MOUTH.")
		else:
			_hook()
		return
	if st_t > hi:
		_miss("TOO SLOW. IT SPAT THE FLY.")


func _miss(text: String) -> void:
	_say(text, 2.6)
	if not rise_fish.is_empty():
		_spook(rise_fish)
	air_pts = _drift_line3()
	_settle_to_ready()


# ------------------------------------------------------------------- fighting
func _hook() -> void:
	var sp: int = rng.randi() % SPECIES.size()
	var size: float = rise_fish.get("size", 0.7)
	fight = {
		"pos": fly, "line": fly.distance_to(rod_tip), "tension": 0.5, "stamina": 1.0,
		"run_dir": Vector2.UP, "run_t": 0.0, "power": 0.8, "over_t": 0.0,
		"species": sp, "size": size, "jump_t": 1.5,
	}
	if synth():
		synth().splash(0.5)
	_ring(fly, 14.0, 1.2, 1.5)
	_say("FISH ON. HOLD SPACE TO REEL. EASE OFF WHEN IT RUNS.", 3.0)
	_set_state(S.FIGHT)


func _st_fight(delta: float) -> void:
	var f := fight
	f["run_t"] -= delta
	if f["run_t"] <= 0.0:
		f["run_t"] = rng.randf_range(0.6, 1.8)
		var rest := rng.randf() < 0.35
		f["run_dir"] = Vector2.from_angle(rng.randf_range(-PI * 0.95, -PI * 0.05))
		f["power"] = (rng.randf_range(0.05, 0.2) if rest else rng.randf_range(0.5, 1.0)) * (0.35 + 0.65 * f["stamina"]) * (0.7 + 0.5 * f["size"])
	var power: float = f["power"]
	var reeling := Input.is_action_pressed("act")
	var tgt := power * 0.75 + (0.38 if reeling else 0.05)
	f["tension"] = lerpf(f["tension"], tgt, minf(1.0, delta * 3.0))
	var line: float = f["line"]
	if reeling:
		line -= delta * 30.0 * (1.0 - power * 0.8)
	else:
		line += delta * 36.0 * power * power
	line = clampf(line, 0.0, 240.0)
	f["line"] = line
	f["stamina"] = maxf(0.05, f["stamina"] - delta * (0.04 + f["tension"] * 0.09))

	var pos: Vector2 = f["pos"]
	pos += (f["run_dir"] as Vector2) * power * 28.0 * delta + current_at(pos) * 0.2 * delta
	pos = rod_tip + (pos - rod_tip).normalized() * line
	pos.y = clampf(pos.y, WATER_TOP + 4, WATER_BOT - 4)
	var ps := P(pos)
	if ps.x < 8 or ps.x > W - 8 or ps.y < 8 or ps.y > H - 8:
		pos = unP(Vector2(clampf(ps.x, 8, W - 8), clampf(ps.y, 8, H - 8)))
	f["pos"] = pos
	_aim_rod(pos - hand2, 0.95, delta, 4.0)

	f["jump_t"] -= delta
	if f["jump_t"] <= 0.0:
		f["jump_t"] = rng.randf_range(1.5, 4.0)
		if power > 0.6:
			_ring(pos, 8.0 + power * 6.0, 1.0, 1.2)
			if synth():
				synth().splash(0.4 * power)

	if synth():
		synth().reel_rate = (18.0 if reeling else 0.0) + (power * 30.0 if not reeling else 0.0)

	if f["tension"] > 1.0:
		f["over_t"] += delta
	else:
		f["over_t"] = maxf(0.0, f["over_t"] - delta)
	if f["over_t"] > 0.35:
		if synth():
			synth().reel_rate = 0.0
			synth().tick()
		_say("SNAP. TOO MUCH PRESSURE. IT'S OKAY.", 3.0)
		if not rise_fish.is_empty():
			_spook(rise_fish)
		air_pts = _ready_line()
		_set_state(S.READY)
		return
	if line < 20.0:
		if synth():
			synth().reel_rate = 0.0
			synth().splash(0.3)
		var sp: Dictionary = SPECIES[f["species"]]
		var inches := int(roundf(8.0 + f["size"] * 11.0 + rng.randf_range(-1.0, 1.0)))
		caught = {"species": f["species"], "inches": inches, "seed": rng.randi(), "name": sp["name"]}
		catch_count += 1
		var gs := game_state()
		(gs["fish"] as Array).append(caught.duplicate())
		_set_state(S.LANDED)


func _st_landed(delta: float) -> void:
	_aim_rod(target - hand2, E_READY, delta, 2.0)
	air_pts = _ready_line()
	if Input.is_action_just_pressed("act") and st_t > 0.6:
		_set_state(S.RELEASE)
		_ring(angler + Vector2(2, -16), 6.0, 1.4, 0.8)
		if synth():
			synth().splash(0.2)


func _st_release(delta: float) -> void:
	_aim_rod(target - hand2, E_READY, delta, 2.0)
	air_pts = _ready_line()
	if st_t > 1.8:
		if not rise_fish.is_empty():
			_spook(rise_fish)  # it swims off and settles elsewhere
		_say(["GO ON THEN.", "BACK TO THE SEAM.", "SEE YOU NEXT SPRING.", "GENTLE HANDS."][rng.randi() % 4], 2.0)
		_set_state(S.READY)


# =================================================================== drawing
func _draw_fg() -> void:
	var ci := fg
	var glow := clampf(sky_p - 0.6, 0.0, 1.0)
	_draw_distance(ci, glow)
	_draw_water(ci, glow)
	_draw_far_bank(ci, glow)
	_draw_near_bank(ci, true)
	if state in [S.DRIFT, S.RISE]:
		_draw_line3(ci, _drift_line3(), true)
	elif state == S.FIGHT:
		_draw_fight_line(ci)
	_draw_angler(ci)
	if state in [S.READY, S.BACKCAST, S.FORWARD, S.LAYDOWN, S.PICKUP, S.LANDED, S.RELEASE]:
		_draw_line3(ci, air_pts, false)
	_draw_cast_cues(ci)
	_draw_near_bank(ci, false)
	_draw_hud(ci)
	if state == S.LANDED:
		_draw_card(ci)


func _draw_distance(ci: CanvasItem, glow: float) -> void:
	var rim := Color(1.0, 0.62, 0.62, 0.3 + 0.5 * glow)
	Paint.hills(ci, 0, W, 40.0, 112, 52, 0.009, 2.2, Color(0.30, 0.20, 0.42).lerp(Color(0.52, 0.38, 0.58), glow), H, rim)
	Paint.hills(ci, 0, W, 120.0, 128, 30, 0.016, 5.1, Color(0.20, 0.14, 0.30).lerp(Color(0.36, 0.25, 0.42), glow), H, rim)


func _draw_water(ci: CanvasItem, glow: float) -> void:
	var y := WATER_TOP
	while y < WATER_BOT:
		var u := (y - WATER_TOP) / (WATER_BOT - WATER_TOP)
		var deep := exp(-pow((u - 0.56) / 0.28, 2.0))
		var c := Color(0.34, 0.33, 0.50).lerp(Color(0.13, 0.15, 0.30), deep)
		c = c.lerp(Color(0.85, 0.55, 0.66), (1.0 - u) * (1.0 - u) * 0.35 * (0.5 + glow))
		quad(ci, P(Vector2(-600, y)), P(Vector2(900, y)), P(Vector2(900, y + 2)), P(Vector2(-600, y + 2)), c)
		y += 2.0
	# reflections of the far-bank pines
	for t in trees:
		var tp: Vector2 = t["p"]
		if tp.y < 36.0:
			continue
		var base := P(Vector2(tp.x, WATER_TOP)) + Vector2(sin(time * 1.3 + tp.x) * 1.0, 0)
		Paint.pine(ci, base.x, base.y, t["h"] * 0.45, Color(0.10, 0.08, 0.20, 0.3), Color(0, 0, 0, 0), true)

	for s in streaks:
		var p: Vector2 = s["p"]
		var sp := current_at(p).x
		var l := clampf(sp * 0.4, 1.5, 14.0)
		ci.draw_line(P(p - Vector2(l, 0)), P(p), Color(0.88, 0.82, 0.96, 0.08 + sp / 38.0 * 0.3))

	for r in rocks:
		var rp: Vector2 = r["p"]
		var rr: float = r["r"]
		for k in 3:
			var wx := rr + 4 + k * 6
			for side in [-1.0, 1.0]:
				var w0 := rp + Vector2(wx, side * (rr * 0.6 + k * 1.5))
				ci.draw_line(P(w0), P(w0 + Vector2(4, 0)), Color(0.9, 0.85, 0.95, 0.3 - k * 0.08))
		var c0 := P(rp)
		Paint.ellipse(ci, c0 + Vector2(0, 1), rr * A * 1.4, rr * A * 0.75, Color(0.06, 0.05, 0.10))
		Paint.ellipse(ci, c0 - Vector2(0, 2), rr * A * 1.3, rr * A * 0.65, Color(0.28, 0.24, 0.32))
		Paint.ellipse(ci, c0 - Vector2(1, 3), rr * A * 0.8, rr * A * 0.35, Color(0.55, 0.45, 0.52))
		for k in 4:
			var pp := P(rp + Vector2(-rr - 2, -3 + k * 2))
			ci.draw_rect(Rect2(pp, Vector2(2, 1)), Color(1, 0.95, 1, 0.45))

	for f in fish:
		var a: float = f["alpha"] * (0.2 if f["spook"] <= 0.0 else 0.08)
		var fp: Vector2 = f["p"] + Vector2(sin(time * 1.7 + f["ph"]) * 1.5, cos(time * 0.9 + f["ph"]) * 0.8)
		var fs: float = 3.0 + f["size"] * 4.0
		var col := Color(0.03, 0.03, 0.08, a)
		ci.draw_line(P(fp - Vector2(fs, 0)), P(fp + Vector2(fs, 0)), col, 2.0)
		var tail := 1.5 if sin(time * 6.0 + f["ph"]) > 0.0 else -1.5
		ci.draw_line(P(fp + Vector2(fs, 0)), P(fp + Vector2(fs + 3, tail)), col, 1.0)

	for m in mists:
		Paint.ellipse(ci, P(m["p"]), m["w"] * A, 3, Color(0.92, 0.84, 0.95, 0.05 * (1.3 - glow)))

	for r in rings:
		var k: float = r["t"] / r["life"]
		for j in 2:
			var rr: float = (r["r"] * (0.3 + k) + j * 4.0) * A
			Paint.ring(ci, P(r["p"]), rr, Color(1, 0.95, 1, (1.0 - k) * 0.55 * r["s"] / (1.0 + j)), 0.5)
	if state == S.RISE and st_t < 0.3:
		Paint.ellipse(ci, P(fly), 3, 2, Color(1, 1, 1, 0.7))


func _draw_far_bank(ci: CanvasItem, glow: float) -> void:
	var z := BANK_FAR_Z
	var grass := Color(0.11, 0.10, 0.16).lerp(Color(0.20, 0.17, 0.24), glow)
	quad(ci, P(Vector2(-600, -30), z), P(Vector2(900, -30), z), P(Vector2(900, WATER_TOP), z), P(Vector2(-600, WATER_TOP), z), grass)
	quad(ci, P(Vector2(-600, WATER_TOP), z), P(Vector2(900, WATER_TOP), z), P(Vector2(900, WATER_TOP), 0), P(Vector2(-600, WATER_TOP), 0), Color(0.16, 0.12, 0.18))
	ci.draw_line(P(Vector2(-600, WATER_TOP), z), P(Vector2(900, WATER_TOP), z), Color(0.55, 0.42, 0.45, 0.6))
	var rim := Color(1.0, 0.62, 0.6, 0.18 + 0.2 * glow)
	for t in trees:
		var tp: Vector2 = t["p"]
		var base := P(tp, z)
		if base.x < -30 or base.x > W + 30 or base.y < -10 or base.y > H + 60:
			continue
		var depth := clampf((tp.y + 26.0) / 84.0, 0.0, 1.0)   # back rows hazier
		var col := Color(0.20, 0.15, 0.30).lerp(Color(0.08, 0.06, 0.14), depth)
		Paint.pine(ci, base.x, base.y, t["h"], col, rim if depth > 0.4 else Color(0, 0, 0, 0))


## Near bank. `behind` draws the ground and the tufts behind the angler; the
## second call draws the tufts in front so the angler sits inside the grass.
func _draw_near_bank(ci: CanvasItem, behind: bool) -> void:
	var z := BANK_NEAR_Z
	var adepth := angler.x + angler.y
	if behind:
		var y := WATER_BOT
		while y < 560.0:
			var k := clampf((y - WATER_BOT) / 200.0, 0.0, 1.0)
			quad(ci, P(Vector2(-600, y), z), P(Vector2(900, y), z), P(Vector2(900, y + 12), z), P(Vector2(-600, y + 12), z),
				Color(0.26, 0.31, 0.23).lerp(Color(0.12, 0.15, 0.14), k))
			y += 12.0
		ci.draw_line(P(Vector2(-600, WATER_BOT), z), P(Vector2(900, WATER_BOT), z), Color(0.34, 0.27, 0.28), 2.0)
		for i in 26:
			var sp := Vector2(-60 + Paint.h1(i + 500) * 480.0, WATER_BOT + 2 + Paint.h1(i + 600) * 6.0)
			Paint.ellipse(ci, P(sp, z), 2 + Paint.h1(i) * 2, 1, Color(0.45, 0.40, 0.45))
		# rock with the morning espresso
		var cup := P(Vector2(262, 226), z)
		Paint.ellipse(ci, cup + Vector2(0, 2), 8, 4, Color(0.38, 0.34, 0.40))
		ci.draw_rect(Rect2(cup + Vector2(-2, -5), Vector2(4, 4)), Color(0.92, 0.88, 0.80))
		for i in 3:
			var k := fmod(time * 0.5 + i * 0.33, 1.0)
			ci.draw_rect(Rect2(cup + Vector2(sin(time * 2.0 + i) * 1.5, -7 - k * 10.0), Vector2.ONE), Color(1, 1, 1, 0.4 * (1.0 - k)))
	for t in tufts:
		var tp: Vector2 = t["p"]
		if (tp.x + tp.y < adepth) != behind:
			continue
		var b := P(tp, z)
		if b.x < -4 or b.x > W + 4 or b.y > H + 8 or b.y < 0:
			continue
		if t["bush"]:
			var bh: float = t["h"]
			Paint.ellipse(ci, b + Vector2(0, 1), bh * 1.3, bh * 0.5, Color(0.05, 0.07, 0.07, 0.5))
			Paint.ellipse(ci, b - Vector2(0, bh * 0.5), bh, bh * 0.7, Color(0.14, 0.20, 0.16))
			Paint.ellipse(ci, b - Vector2(-2, bh * 0.75), bh * 0.6, bh * 0.4, Color(0.22, 0.30, 0.20))
			ci.draw_rect(Rect2(b + Vector2(bh * 0.5, -bh), Vector2(1, 2)), Color(1.0, 0.65, 0.6, 0.7))
			continue
		var sway := 1.0 if sin(time * 1.2 + tp.x * 0.05) > 0.7 else 0.0
		ci.draw_line(b, b + Vector2(sway, -t["h"]), Color(0.42, 0.52, 0.32, 0.85))


func _draw_angler(ci: CanvasItem) -> void:
	var f := P(angler, BANK_NEAR_Z)
	var lean := (elev - E_READY) * 1.2   # the body follows the rod a little
	var bx := f.x + roundf(-lean)
	var rim := Color(1.0, 0.72, 0.65)
	Paint.ellipse(ci, f + Vector2(0, 1), 6, 2, Color(0.05, 0.06, 0.06, 0.5))
	ci.draw_rect(Rect2(f.x - 3, f.y - 8, 6, 8), Color(0.30, 0.36, 0.32))      # waders
	ci.draw_rect(Rect2(bx - 4, f.y - 16, 8, 8), Color(0.42, 0.42, 0.24))      # vest
	ci.draw_rect(Rect2(bx - 3, f.y - 14, 6, 4), Color(0.32, 0.32, 0.18))      # pack
	ci.draw_rect(Rect2(bx + 3, f.y - 16, 1, 8), rim)
	ci.draw_rect(Rect2(bx - 2, f.y - 20, 4, 4), Color(0.30, 0.20, 0.16))      # head
	ci.draw_rect(Rect2(bx - 4, f.y - 21, 8, 2), Color(0.66, 0.52, 0.34))      # hat brim
	ci.draw_rect(Rect2(bx - 2, f.y - 23, 4, 2), Color(0.58, 0.44, 0.28))      # crown
	ci.draw_rect(Rect2(bx + 1, f.y - 23, 1, 2), rim)
	var hs := P3(hand3)
	ci.draw_line(Vector2(bx + 3, f.y - 15), hs, Color(0.42, 0.42, 0.24))      # arm
	var bend := 0.0
	if state == S.FIGHT:
		bend = clampf(fight.get("tension", 0.0), 0.0, 1.2)
	elif state == S.BACKCAST:
		bend = smoothstep(0.6, 1.0, cast_t) * 0.5        # rod loading
	elif state == S.FORWARD:
		bend = (1.0 - smoothstep(0.0, 0.5, st_t / FWD_TIME)) * 0.6
	var ts := P3(tip3)
	var mid := hs.lerp(ts, 0.5) + (ts - hs).orthogonal().normalized() * bend * 4.0
	ci.draw_line(hs, mid, Color(0.28, 0.18, 0.12))
	ci.draw_line(mid, ts, Color(0.40, 0.28, 0.20))
	ci.draw_rect(Rect2(hs - Vector2(1, 0), Vector2(2, 2)), Color(0.15, 0.12, 0.12))


func _draw_line3(ci: CanvasItem, line: PackedVector3Array, on_water: bool) -> void:
	if line.size() != N + 1:
		return
	var line_c := Color(0.96, 0.90, 0.66)
	var shadow := Color(0.02, 0.02, 0.08, 0.22)
	# the line's shadow on the water sells the height
	for i in N:
		var a := line[i]
		var b := line[i + 1]
		if a.z > 0.8 and a.y > WATER_TOP and a.y < WATER_BOT:
			ci.draw_line(P(Vector2(a.x, a.y)), P(Vector2(b.x, b.y)), shadow)
	for i in N:
		var c := line_c
		if i >= N - 3:
			c.a = 0.5   # leader & tippet
		ci.draw_line(P3(line[i]), P3(line[i + 1]), c)
	var fp := P3(line[N])
	if on_water and state == S.DRIFT:
		if drag_level > 0.3:
			var back := (pts[N - 1] - fly).normalized()
			var side := back.orthogonal()
			for k in 3:
				var o := back * (3.0 + k * 3.0)
				ci.draw_rect(Rect2(P(fly + o + side * (2 + k * 2)), Vector2.ONE), Color(1, 1, 1, 0.5 - k * 0.12))
				ci.draw_rect(Rect2(P(fly + o - side * (2 + k * 2)), Vector2.ONE), Color(1, 1, 1, 0.5 - k * 0.12))
		ci.draw_rect(Rect2(fp - Vector2(1, 1), Vector2(3, 2)), Color(0.35, 0.25, 0.18))
		ci.draw_rect(Rect2(fp + Vector2(0, -2), Vector2(1, 2)), Color(1, 1, 1))
	elif not on_water:
		ci.draw_rect(Rect2(fp, Vector2(2, 1)), Color(1, 1, 1, 0.8))


func _draw_fight_line(ci: CanvasItem) -> void:
	var fp: Vector2 = fight["pos"]
	var t: float = fight["tension"]
	var sag := (1.0 - clampf(t, 0.0, 1.0)) * 8.0
	var col := Color(0.96, 0.90, 0.66) if t < 0.95 else Color(1, 0.6, 0.55)
	var prev := P3(tip3)
	for i in range(1, 13):
		var k := i / 12.0
		var xy := rod_tip.lerp(fp, k)
		var z := maxf(0.0, lerpf(tip3.z, 0.0, k) - sag * sin(k * PI))
		var p := P(xy, z)
		ci.draw_line(prev, p, col)
		prev = p
	var c := P(fp)
	ci.draw_line(c - Vector2(5, 2), c + Vector2(5, 2), Color(0.05, 0.04, 0.08, 0.55), 2.0)


func _draw_cast_cues(ci: CanvasItem) -> void:
	if state == S.READY or state == S.PICKUP:
		var c := Color(1, 0.95, 0.9, 0.35 + 0.15 * sin(time * 2.0))
		var tp := P(target)
		for d in [Vector2(-5, 0), Vector2(5, 0), Vector2(0, -3), Vector2(0, 3)]:
			ci.draw_rect(Rect2(tp + d, Vector2.ONE), c)
		ci.draw_rect(Rect2(tp, Vector2.ONE), Color(c.r, c.g, c.b, c.a * 0.6))
	elif state == S.BACKCAST:
		if absf(cast_t - 1.0) <= _cast_window() and air_pts.size() == N + 1:
			var g := P3(air_pts[N])
			ci.draw_rect(Rect2(g - Vector2(1, 0), Vector2(3, 1)), Color(1, 1, 0.9))
			ci.draw_rect(Rect2(g - Vector2(0, 1), Vector2(1, 3)), Color(1, 1, 0.9))
		Paint.ring(ci, P(angler, BANK_NEAR_Z) + Vector2(0, -2), 16.0, Color(1, 0.9, 0.85, 0.3), 0.5, clampf(cast_t, 0.0, 1.0))


func _draw_hud(ci: CanvasItem) -> void:
	var cream := Color(1.0, 0.92, 0.84, 0.9)
	var mins := 31 + int(time / 6.0)
	PixelFont.draw(ci, Vector2(W - 44, 6), "%d:%02d AM" % [6 + mins / 60, mins % 60], cream)
	PixelFont.draw(ci, Vector2(8, 6), "TROUT %d" % catch_count, cream)

	if msg_t < 0.0:
		var a := clampf(-msg_t, 0.0, 1.0)
		PixelFont.draw_centered(ci, W / 2.0, 20, msg, Color(1, 0.94, 0.86, a))

	if state == S.DRIFT or state == S.RISE:
		var r := Rect2(W - 78, H - 14, 60, 3)
		PixelFont.draw(ci, Vector2(r.position.x - 26, r.position.y - 1), "DRIFT", cream)
		ci.draw_rect(r, Color(0.1, 0.08, 0.14, 0.8))
		var col := Color(0.6, 0.88, 0.72).lerp(Color(0.98, 0.48, 0.45), drag_level)
		ci.draw_rect(Rect2(r.position, Vector2(maxf(2.0, r.size.x * drag_level), r.size.y)), col)
		var word := "NATURAL" if drag_level < 0.25 else ("SOME DRAG" if drag_level < 0.5 else "DRAGGING")
		PixelFont.draw(ci, Vector2(r.position.x, r.position.y - 8), word, Color(col.r, col.g, col.b, 0.9))
	elif state == S.FIGHT:
		var r := Rect2(W - 16, 80, 4, 100)
		var t: float = fight["tension"]
		ci.draw_rect(r, Color(0.1, 0.08, 0.14, 0.85))
		ci.draw_rect(Rect2(r.position.x, r.position.y, 4, r.size.y * 0.15), Color(0.55, 0.2, 0.2, 0.6))
		var fh := clampf(t / 1.15, 0.0, 1.0) * r.size.y
		var col := Color(0.6, 0.88, 0.72) if t < 0.85 else Color(0.98, 0.48, 0.45)
		ci.draw_rect(Rect2(r.position.x, r.end.y - fh, 4, fh), col)
		PixelFont.draw(ci, Vector2(r.position.x - 6, r.end.y + 4), "LINE", cream)

	if show_hints:
		var h := ""
		match state:
			S.READY: h = "AIM: MOUSE / ARROWS     HOLD SPACE: LIFT INTO THE BACKCAST"
			S.BACKCAST: h = "LET IT UNROLL BEHIND YOU... LET GO AS IT STRAIGHTENS"
			S.DRIFT: h = "A/D: MEND UP / DOWNSTREAM     HOLD SPACE: PICK UP AND RECAST"
			S.FIGHT: h = "HOLD SPACE: REEL     LET GO WHEN IT RUNS"
		if h != "":
			PixelFont.draw(ci, Vector2(8, H - 10), h, Color(1, 1, 1, 0.5))


func _draw_card(ci: CanvasItem) -> void:
	var r := Rect2(110, 62, 260, 128)
	panel(ci, r, 0.88)
	var sp: Dictionary = SPECIES[caught["species"]]
	PixelFont.draw_centered(ci, W / 2.0, r.position.y + 10, sp["name"], Color(1.0, 0.9, 0.78), 2)
	_draw_trout(ci, Vector2(W / 2.0, r.position.y + 58), 84, sp, caught["seed"], 2)
	PixelFont.draw_centered(ci, W / 2.0, r.position.y + 100, "%d INCHES" % caught["inches"], Color(0.95, 0.85, 0.85))
	if st_t > 0.6:
		PixelFont.draw_centered(ci, W / 2.0, r.position.y + 112, "SPACE - LET IT GO", Color(0.6, 0.9, 0.72))


func _draw_trout(ci: CanvasItem, c: Vector2, L: int, sp: Dictionary, seed: int, s: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var Hh := L * 0.15
	var x0 := c.x - L * s / 2.0
	var stripe: Color = sp["stripe"]
	for x in L:
		var u := float(x) / L
		var hb := 0.0
		if u < 0.84:
			hb = Hh * pow(sin(PI * clampf(u / 0.84 * 0.92 + 0.06, 0.0, 1.0)), 0.6)
		var tail := 0.0
		if u > 0.8:
			tail = Hh * (0.28 + maxf(0.0, (u - 0.88) / 0.12) * 0.75)
		hb = maxf(hb, tail)
		var iy := int(ceil(hb))
		for y in range(-iy, iy + 1):
			var v := y / maxf(hb, 0.001)
			if absf(v) > 1.0:
				continue
			if u > 0.94 and absf(y) < (u - 0.94) / 0.06 * Hh * 0.35:
				continue  # tail fork
			var col: Color
			if v < -0.25:
				col = (sp["back"] as Color).lerp(sp["side"], (v + 1.0) / 0.75)
			elif v < 0.45:
				col = sp["side"]
			else:
				col = (sp["side"] as Color).lerp(sp["belly"], (v - 0.45) / 0.55)
			if stripe.a > 0.0 and absf(v - 0.05) < 0.16 and u > 0.12 and u < 0.85:
				col = col.lerp(Color(stripe.r, stripe.g, stripe.b), stripe.a)
			if u > 0.18 and u < 0.2:
				col = col.darkened(0.25)  # gill plate
			if absf(v) > 0.85:
				col = col.darkened(0.2)
			ci.draw_rect(Rect2(x0 + x * s, c.y + y * s, s, s), col)
	for i in 46:
		var u := r.randf_range(0.12, 0.92)
		var v := r.randf_range(-0.9, 0.35)
		var hb := Hh * pow(sin(PI * clampf(u / 0.84 * 0.92 + 0.06, 0.0, 1.0)), 0.6)
		if u > 0.84:
			hb = Hh * 0.4
		var spot: Color = sp["spot"]
		var spot2: Color = sp["spot2"]
		if spot2.a > 0.0 and r.randf() < 0.3:
			spot = spot2
		ci.draw_rect(Rect2(x0 + floorf(u * L) * s, c.y + floorf(v * hb) * s, s, s), spot)
	ci.draw_rect(Rect2(x0 + floorf(0.07 * L) * s, c.y - floorf(Hh * 0.25) * s, s, s), Color(0.05, 0.04, 0.04))
	ci.draw_rect(Rect2(x0, c.y + s, 3 * s, s), (sp["back"] as Color).darkened(0.3))
	for k in 4:
		ci.draw_rect(Rect2(x0 + floorf((0.40 + k * 0.03) * L) * s, c.y - (Hh + 1 + k % 2) * s, s, s), (sp["back"] as Color).darkened(0.1))
		ci.draw_rect(Rect2(x0 + floorf((0.50 + k * 0.03) * L) * s, c.y + (Hh + k % 2) * s, s, s), (sp["belly"] as Color).darkened(0.15))
	if sp["slash"]:
		for k in 4:
			ci.draw_rect(Rect2(x0 + floorf((0.1 + k * 0.02) * L) * s, c.y + floorf(Hh * 0.75) * s, s, s), Color(0.9, 0.2, 0.15))
