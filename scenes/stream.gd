extends GameScene
## The creek. Top-down 3/4 view, water flows left -> right.
##
## CAST:  aim with mouse / arrows. Hold SPACE to start the backcast, and let go
##        the moment the line straightens behind you (you'll hear a soft tick and
##        see a glint). Early = tailing loop, late = the line sags and slaps.
## MEND:  the line is a rope of points; every point drifts with the current
##        under it. The fast tongue in the middle bellies the line downstream
##        and drags your fly. A / LEFT flips the belly upstream, D / RIGHT
##        downstream. Over-mend and you twitch the fly yourself.
## TAKE:  a drag-free drift over a fish gets a rise. Wait a beat, then lift.

enum S { READY, BACKCAST, FORWARD, DRIFT, RISE, FIGHT, LANDED, RELEASE, PICKUP }

const WATER_TOP := 64.0
const WATER_BOT := 204.0
const N := 22
const BACK_TIME := 0.8
const FWD_TIME := 0.5
const MAX_CAST := 230.0
const FLY_W := 0.25
const ROD := 30.0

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
var angler := Vector2(240, 236)
var hand := Vector2(244, 223)
var rod_tip := Vector2(250, 196)
var rod_dir := Vector2(0.15, -1.0).normalized()
var target := Vector2(220, 110)
var mouse_aim := false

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

var cast_t := 0.0
var ticked := false
var fwd_angle := 0.0
var land := Vector2.ZERO
var land_slack := 1.08
var land_splash := 0.2
var pickup_from := PackedVector2Array()

var rings: Array = []
var msg := ""
var msg_t := 99.0
var streaks: Array = []
var mists: Array = []
var fish: Array = []
var rocks := [
	{"p": Vector2(300, 134), "r": 7.0},
	{"p": Vector2(140, 152), "r": 6.0},
	{"p": Vector2(394, 98), "r": 5.0},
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
	sky = make_sky(Rect2(0, 0, W, 44), 1.0, sky_p)
	make_fg()
	if synth():
		synth().set_mode(Synth.Mode.CREEK)
	for i in 160:
		streaks.append({"p": Vector2(rng.randf_range(0, W), rng.randf_range(WATER_TOP + 2, WATER_BOT - 2))})
	for i in 6:
		mists.append({"p": Vector2(rng.randf_range(0, W), rng.randf_range(WATER_TOP + 6, WATER_BOT - 20)), "w": rng.randf_range(40, 90)})
	for i in 4:
		fish.append(_new_fish())
	_say("CEDAR FORK. %d:%02d AM. BREATHE." % [6, 31], 4.0)


# ==================================================================== world
func current_at(p: Vector2) -> Vector2:
	if p.y < WATER_TOP or p.y > WATER_BOT:
		return Vector2.ZERO
	var u := (p.y - WATER_TOP) / (WATER_BOT - WATER_TOP)
	var s := 11.0 + 34.0 * exp(-pow((u - 0.56) / 0.18, 2.0))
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
	spots.append(Vector2(rng.randf_range(100, 420), lerpf(WATER_TOP, WATER_BOT, 0.22)))
	spots.append(Vector2(rng.randf_range(100, 420), lerpf(WATER_TOP, WATER_BOT, 0.34)))
	spots.append(Vector2(rng.randf_range(100, 420), lerpf(WATER_TOP, WATER_BOT, 0.80)))
	var p: Vector2 = spots[rng.randi() % spots.size()]
	for f in fish:
		if (f["p"] as Vector2).distance_to(p) < 20.0:
			p += Vector2(rng.randf_range(30, 60), 0)
	p.x = clampf(p.x, 60, 440)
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
		if p.x > W + 8:
			p = Vector2(-8, rng.randf_range(WATER_TOP + 2, WATER_BOT - 2))
		s["p"] = p
	for m in mists:
		var mp: Vector2 = m["p"]
		mp.x += delta * 4.0
		if mp.x > W + 60:
			mp.x = -90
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
			_ring(f["p"], 10.0, 2.2, 0.7)
			if synth():
				synth().plip(0.35)


func _aim(delta: float) -> void:
	var dir := Vector2(Input.get_axis("left", "right"), Input.get_axis("up", "down"))
	if dir != Vector2.ZERO:
		mouse_aim = false
		target += dir * 130.0 * delta
	elif mouse_aim:
		target = get_global_mouse_position()
	target.x = clampf(target.x, 16, W - 16)
	target.y = clampf(target.y, WATER_TOP + 6, WATER_BOT - 12)


func _rod_toward(p: Vector2, delta: float, rate := 6.0) -> void:
	rod_dir = rod_dir.lerp((p - hand).normalized(), minf(1.0, delta * rate)).normalized()
	rod_tip = hand + rod_dir * ROD


func _st_ready(delta: float) -> void:
	_aim(delta)
	_rod_toward(target, delta)
	if Input.is_action_just_pressed("act"):
		cast_t = 0.0
		ticked = false
		fwd_angle = (target - hand).angle()
		if synth():
			synth().whoosh(0.7)
		_set_state(S.BACKCAST)


func _cast_window() -> float:
	return 0.06 + 0.07 * calm


func _st_backcast(delta: float) -> void:
	cast_t += delta / BACK_TIME
	var k := Paint.ease_out(cast_t * 1.6)
	rod_dir = Vector2.from_angle(fwd_angle + k * PI * 0.8)
	rod_tip = hand + rod_dir * ROD * (1.0 - 0.45 * sin(k * PI * 0.5))
	if cast_t >= 1.0 and not ticked:
		ticked = true
		if synth():
			synth().tick()
	if not Input.is_action_pressed("act") or cast_t > 1.7:
		_release_cast()


func _release_cast() -> void:
	var dt := cast_t - 1.0
	var d := target - hand
	var dist := minf(d.length(), MAX_CAST)
	var dir := d.normalized()
	var ideal := hand + dir * dist
	var q := ""
	if absf(dt) <= _cast_window():
		land = ideal
		land_slack = 1.14
		land_splash = 0.15
		q = "TIGHT LOOP."
	elif dt < 0.0 and dt > -0.35:
		land = hand + dir * dist * 0.85 + Vector2(rng.randf_range(-8, 8), rng.randf_range(-6, 6))
		land_slack = 1.28
		land_splash = 0.4
		q = "A LITTLE EARLY. TAILING LOOP."
	elif dt <= -0.35:
		land = hand + dir * dist * 0.55 + Vector2(rng.randf_range(-10, 10), rng.randf_range(-6, 6))
		land_slack = 1.3
		land_splash = 0.5
		q = "TOO SOON. THE ROD NEVER LOADED."
	elif dt < 0.35:
		land = hand + dir * dist * 0.8 + Vector2(rng.randf_range(-14, 14), rng.randf_range(-8, 8))
		land_slack = 1.1
		land_splash = 0.9
		q = "LATE. THE LINE SLAPPED DOWN."
	else:
		land = hand + dir * dist * 0.5 + Vector2(rng.randf_range(-10, 10), 0)
		land_slack = 1.15
		land_splash = 1.0
		q = "THE LINE COLLAPSED BEHIND YOU."
	land.x = clampf(land.x, 10, W - 10)
	land.y = clampf(land.y, WATER_TOP + 4, WATER_BOT - 6)
	_say(q, 2.2)
	if synth():
		synth().whoosh(1.0)
	_set_state(S.FORWARD)


func _st_forward(delta: float) -> void:
	var k := clampf(st_t / FWD_TIME, 0.0, 1.0)
	var rk := Paint.ease_out(k * 2.5)
	rod_dir = Vector2.from_angle(fwd_angle + (1.0 - rk) * PI * 0.8)
	rod_tip = hand + rod_dir * ROD
	fly = rod_tip.lerp(land, Paint.ease_out(k))
	if k >= 1.0:
		_land_line()


func _land_line() -> void:
	fly = land
	var straight := land - rod_tip
	var L := straight.length() * land_slack
	seg = L / N
	seg_max = seg * 1.45
	pts.resize(N + 1)
	var perp := straight.orthogonal().normalized()
	var amp := (land_slack - 1.0) * straight.length() * 0.25
	for i in N + 1:
		var t := float(i) / N
		pts[i] = rod_tip.lerp(land, t) + perp * sin(t * PI * 3.0) * amp * sin(t * PI)
	_ring(land, 4.0 + land_splash * 10.0, 1.0, 0.6 + land_splash)
	if synth():
		synth().splash(0.2 + land_splash * 0.8)
	for f in fish:
		if f["spook"] > 0.0:
			continue
		var d: float = (f["p"] as Vector2).distance_to(land)
		if (land_splash > 0.5 and d < 10.0 + 40.0 * land_splash) or d < 6.0:
			_spook(f)
			_say("A SHADOW BOLTS FOR COVER.", 2.2)
	drag_level = 0.0
	drift_t = 0.0
	swing_t = 0.0
	mend_queue = 0.0
	_set_state(S.DRIFT)


func _st_drift(delta: float) -> void:
	drift_t += delta
	_rod_toward(fly, delta, 1.5)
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
	if Input.is_action_just_pressed("act"):
		_pickup()
	elif swing_t > 1.5:
		_say("THE FLY SWUNG ACROSS. PICK UP AND TRY AGAIN.", 2.2)
		_pickup()
	elif fly.x > W - 6 or drift_t > 30.0 or fly.y > WATER_BOT - 2:
		_say("END OF THE DRIFT.", 1.6)
		_pickup()


func _mend(dir: float) -> void:
	mend_queue += dir * 26.0
	# a mend also shakes a little slack out of the rod tip (up to +45% line)
	seg = minf(seg * 1.04, seg_max)
	mend_cd = 0.3
	lift = 1.0
	if synth():
		synth().whoosh(0.35)


func _simulate_line(delta: float) -> void:
	pts[0] = rod_tip
	if absf(mend_queue) > 0.05:
		var stp := mend_queue * minf(1.0, delta * 12.0)
		mend_queue -= stp
		for i in range(1, N):
			var t := float(i) / N
			var q := pts[i]
			q.x += stp * sin(PI * t * 0.95)
			pts[i] = q
	lift = maxf(0.0, lift - delta * 3.0)
	for i in range(1, N + 1):
		if pts[i].distance_to(rod_tip) > 14.0:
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
	var td := clampf((dspeed - 5.0) / 18.0, 0.0, 1.0)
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
				_ring(fly, 12.0, 1.4, 1.3)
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
	_pickup()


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
	line = clampf(line, 0.0, 260.0)
	f["line"] = line
	f["stamina"] = maxf(0.05, f["stamina"] - delta * (0.04 + f["tension"] * 0.09))

	var pos: Vector2 = f["pos"]
	pos += (f["run_dir"] as Vector2) * power * 28.0 * delta + current_at(pos) * 0.2 * delta
	pos = rod_tip + (pos - rod_tip).normalized() * line
	pos.x = clampf(pos.x, 8, W - 8)
	pos.y = clampf(pos.y, WATER_TOP + 4, WATER_BOT - 4)
	f["pos"] = pos
	_rod_toward(pos, delta, 4.0)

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


func _st_landed(_delta: float) -> void:
	if Input.is_action_just_pressed("act") and st_t > 0.6:
		_set_state(S.RELEASE)
		_ring(hand + Vector2(0, -24), 6.0, 1.0, 0.8)
		if synth():
			synth().splash(0.2)


func _st_release(_delta: float) -> void:
	if st_t > 1.8:
		if not rise_fish.is_empty():
			_spook(rise_fish)  # it swims off and settles elsewhere
		_say(["GO ON THEN.", "BACK TO THE SEAM.", "SEE YOU NEXT SPRING.", "GENTLE HANDS."][rng.randi() % 4], 2.0)
		_set_state(S.READY)


func _pickup() -> void:
	pickup_from = pts.duplicate()
	if synth():
		synth().whoosh(0.5)
	_set_state(S.PICKUP)


func _st_pickup(delta: float) -> void:
	_rod_toward(target, delta, 4.0)
	if st_t > 0.35:
		_set_state(S.READY)


# ==================================================================== drawing
func _draw_fg() -> void:
	var ci := fg
	var glow := clampf(sky_p - 0.6, 0.0, 1.0)
	_draw_far_bank(ci, glow)
	_draw_water(ci, glow)
	_draw_near_bank(ci)
	_draw_line_and_fly(ci)
	_draw_angler(ci)
	_draw_hud(ci)
	if state == S.LANDED:
		_draw_card(ci)


func _draw_far_bank(ci: CanvasItem, glow: float) -> void:
	var rim := Color(1.0, 0.62, 0.6, 0.5 + 0.4 * glow)
	for i in 40:
		var x := i * 12.5 + Paint.h1(i) * 9.0 - 6.0
		Paint.pine(ci, x, 58, 22.0 + Paint.h1(i + 40) * 22.0, Color(0.20, 0.15, 0.30), Color(0, 0, 0, 0))
	for i in 34:
		var x := i * 15.0 + Paint.h1(i + 11) * 10.0
		Paint.pine(ci, x, 62, 18.0 + Paint.h1(i + 90) * 26.0, Color(0.09, 0.07, 0.15), rim)
	ci.draw_rect(Rect2(0, 56, W, 8), Color(0.22, 0.20, 0.22).lerp(Color(0.40, 0.33, 0.32), glow))


func _draw_water(ci: CanvasItem, glow: float) -> void:
	for y in range(int(WATER_TOP), int(WATER_BOT)):
		var u := (y - WATER_TOP) / (WATER_BOT - WATER_TOP)
		var deep := exp(-pow((u - 0.56) / 0.28, 2.0))
		var c := Color(0.34, 0.33, 0.50).lerp(Color(0.13, 0.15, 0.30), deep)
		c = c.lerp(Color(0.85, 0.55, 0.66), (1.0 - u) * (1.0 - u) * 0.35 * (0.5 + glow))
		ci.draw_rect(Rect2(0, y, W, 1), c)
	# tree reflections
	for i in 34:
		var x := i * 15.0 + Paint.h1(i + 11) * 10.0 + sin(time * 1.3 + i) * 1.0
		Paint.pine(ci, x, WATER_TOP, (18.0 + Paint.h1(i + 90) * 26.0) * 0.5, Color(0.10, 0.08, 0.20, 0.35), Color(0, 0, 0, 0), true)
	# far shore lip
	for x in range(0, W, 3):
		ci.draw_rect(Rect2(x, WATER_TOP - 1 + floorf(Paint.h1(x) * 3.0), 3, 2), Color(0.28, 0.22, 0.26))

	# current streaks - the visual language for speed
	for s in streaks:
		var p: Vector2 = s["p"]
		var sp := current_at(p).x
		var l := clampf(sp * 0.3, 1.0, 14.0)
		ci.draw_rect(Rect2(floorf(p.x - l), floorf(p.y), l, 1), Color(0.88, 0.82, 0.96, 0.08 + sp / 50.0 * 0.28))

	# rocks with pillows and wakes
	for r in rocks:
		var rp: Vector2 = r["p"]
		var rr: float = r["r"]
		for k in 3:
			var wx := rp.x + rr + 4 + k * 6
			ci.draw_rect(Rect2(wx, rp.y - rr * 0.6 - k * 1.5, 4, 1), Color(0.9, 0.85, 0.95, 0.3 - k * 0.08))
			ci.draw_rect(Rect2(wx, rp.y + rr * 0.6 + k * 1.5, 4, 1), Color(0.9, 0.85, 0.95, 0.3 - k * 0.08))
		Paint.ellipse(ci, rp + Vector2(1, 1), rr * 1.2, rr * 0.75, Color(0.06, 0.05, 0.10))
		Paint.ellipse(ci, rp, rr * 1.15, rr * 0.7, Color(0.28, 0.24, 0.32))
		Paint.ellipse(ci, rp + Vector2(-1, -1), rr * 0.7, rr * 0.35, Color(0.55, 0.45, 0.52))
		for k in 4:
			ci.draw_rect(Rect2(rp.x - rr * 1.2 - 2, rp.y - 3 + k * 2, 2, 1), Color(1, 0.95, 1, 0.45))

	# trout shadows
	for f in fish:
		var a: float = f["alpha"] * (0.18 if f["spook"] <= 0.0 else 0.08)
		var fp: Vector2 = f["p"] + Vector2(sin(time * 1.7 + f["ph"]) * 1.5, cos(time * 0.9 + f["ph"]) * 0.8)
		var fs: float = 3.0 + f["size"] * 4.0
		Paint.ellipse(ci, fp, fs, 1.5, Color(0.03, 0.03, 0.08, a))
		var tail := 1.0 if sin(time * 6.0 + f["ph"]) > 0.0 else -1.0
		ci.draw_rect(Rect2(fp.x + fs, fp.y - 1 + tail * 0.5, 2, 2), Color(0.03, 0.03, 0.08, a))

	# drifting mist
	for m in mists:
		var mp: Vector2 = m["p"]
		Paint.ellipse(ci, mp, m["w"], 3, Color(0.92, 0.84, 0.95, 0.05 * (1.3 - glow)))

	# rings
	for r in rings:
		var k: float = r["t"] / r["life"]
		for j in 2:
			var rr: float = r["r"] * (0.3 + k) + j * 4.0
			Paint.ring(ci, r["p"], rr, Color(1, 0.95, 1, (1.0 - k) * 0.55 * r["s"] / (1.0 + j)))
	if state == S.RISE and st_t < 0.3:
		Paint.ellipse(ci, fly, 3, 2, Color(1, 1, 1, 0.7))


func _draw_near_bank(ci: CanvasItem) -> void:
	for y in range(int(WATER_BOT), H):
		var k := (y - WATER_BOT) / (H - WATER_BOT)
		ci.draw_rect(Rect2(0, y, W, 1), Color(0.24, 0.30, 0.22).lerp(Color(0.12, 0.15, 0.14), k))
	for x in range(0, W, 2):
		ci.draw_rect(Rect2(x, WATER_BOT - 1 + floorf(Paint.h1(x + 300) * 3.0), 2, 3), Color(0.32, 0.26, 0.28))
	for i in 18:
		var sp := Vector2(Paint.h1(i + 500) * W, WATER_BOT + 4 + Paint.h1(i + 600) * 8.0)
		Paint.ellipse(ci, sp, 2 + Paint.h1(i) * 2, 1, Color(0.45, 0.40, 0.45))
	for i in 140:
		var gx := floorf(Paint.h1(i + 700) * W)
		var gy := WATER_BOT + 10 + Paint.h1(i + 800) * (H - WATER_BOT - 10)
		var gh := 2.0 + Paint.h1(i + 900) * 4.0
		var sway := 1.0 if sin(time * 1.2 + gx * 0.05) > 0.7 else 0.0
		ci.draw_line(Vector2(gx, gy), Vector2(gx + sway, gy - gh), Color(0.42, 0.52, 0.32, 0.8))
	# a rock with the morning espresso on it
	Paint.ellipse(ci, Vector2(278, 246), 8, 4, Color(0.38, 0.34, 0.40))
	ci.draw_rect(Rect2(276, 239, 4, 4), Color(0.92, 0.88, 0.80))
	for i in 3:
		var k := fmod(time * 0.5 + i * 0.33, 1.0)
		ci.draw_rect(Rect2(278 + sin(time * 2.0 + i) * 1.5, 237 - k * 10.0, 1, 1), Color(1, 1, 1, 0.4 * (1.0 - k)))


func _draw_angler(ci: CanvasItem) -> void:
	var a := angler
	var rim := Color(1.0, 0.72, 0.65)
	Paint.ellipse(ci, a + Vector2(0, 1), 6, 2, Color(0.05, 0.06, 0.06, 0.5))
	ci.draw_rect(Rect2(a.x - 3, a.y - 8, 6, 8), Color(0.30, 0.36, 0.32))      # waders
	ci.draw_rect(Rect2(a.x - 4, a.y - 16, 8, 8), Color(0.42, 0.42, 0.24))     # vest
	ci.draw_rect(Rect2(a.x - 3, a.y - 14, 6, 4), Color(0.32, 0.32, 0.18))     # pack
	ci.draw_rect(Rect2(a.x + 3, a.y - 16, 1, 8), rim)
	ci.draw_rect(Rect2(a.x - 2, a.y - 20, 4, 4), Color(0.30, 0.20, 0.16))     # head
	ci.draw_rect(Rect2(a.x - 4, a.y - 21, 8, 2), Color(0.66, 0.52, 0.34))     # hat brim
	ci.draw_rect(Rect2(a.x - 2, a.y - 23, 4, 2), Color(0.58, 0.44, 0.28))     # crown
	ci.draw_rect(Rect2(a.x + 1, a.y - 23, 1, 2), rim)
	ci.draw_line(a + Vector2(3, -15), hand, Color(0.42, 0.42, 0.24))          # arm
	# rod: bends toward the fish under tension
	var bend := 0.0
	if state == S.FIGHT:
		bend = clampf(fight.get("tension", 0.0), 0.0, 1.2)
	var mid := hand.lerp(rod_tip, 0.5) + rod_dir.orthogonal() * bend * 4.0
	ci.draw_line(hand, mid, Color(0.28, 0.18, 0.12))
	ci.draw_line(mid, rod_tip, Color(0.40, 0.28, 0.20))
	ci.draw_rect(Rect2(hand.x - 1, hand.y, 2, 2), Color(0.15, 0.12, 0.12))


func _draw_line_and_fly(ci: CanvasItem) -> void:
	var line_c := Color(0.96, 0.90, 0.66)
	match state:
		S.DRIFT, S.RISE:
			for i in N:
				var c := line_c
				if i >= N - 3:
					c.a = 0.45  # leader & tippet
				var off := Vector2(0, -lift * sin(PI * float(i) / N) * 3.0)
				ci.draw_line(pts[i] + off, pts[i + 1] + off, c)
			if state == S.DRIFT:
				if drag_level > 0.3:
					var back := (pts[N - 1] - fly).normalized()
					var side := back.orthogonal()
					for k in 3:
						var o := back * (3.0 + k * 3.0)
						ci.draw_rect(Rect2((fly + o + side * (2 + k * 2)).floor(), Vector2.ONE), Color(1, 1, 1, 0.5 - k * 0.12))
						ci.draw_rect(Rect2((fly + o - side * (2 + k * 2)).floor(), Vector2.ONE), Color(1, 1, 1, 0.5 - k * 0.12))
				ci.draw_rect(Rect2(fly.floor() - Vector2(1, 1), Vector2(3, 2)), Color(0.35, 0.25, 0.18))
				ci.draw_rect(Rect2(fly.floor() + Vector2(0, -2), Vector2(1, 2)), Color(1, 1, 1))
		S.BACKCAST:
			var back := Vector2.from_angle(fwd_angle + PI)
			var vis := (back.rotated(-0.9) * Vector2(1.0, 0.5)).normalized()
			_draw_loop(ci, rod_tip, vis, 70.0, clampf(cast_t, 0.0, 1.0), maxf(0.0, cast_t - 1.08) * 30.0, line_c)
			# timing glint when the line is straight
			if absf(cast_t - 1.0) <= _cast_window():
				var tipp := rod_tip + vis * 70.0
				ci.draw_rect(Rect2(tipp.floor() - Vector2(1, 0), Vector2(3, 1)), Color(1, 1, 0.9))
				ci.draw_rect(Rect2(tipp.floor() - Vector2(0, 1), Vector2(1, 3)), Color(1, 1, 0.9))
			# thin timing arc around the angler
			Paint.ring(ci, angler + Vector2(0, -10), 18.0, Color(1, 0.9, 0.85, 0.35), 0.6, clampf(cast_t, 0.0, 1.0))
		S.FORWARD:
			var k := clampf(st_t / FWD_TIME, 0.0, 1.0)
			var d := land - rod_tip
			_draw_loop(ci, rod_tip, d.normalized(), d.length(), Paint.ease_out(k), 0.0, line_c, -sin(k * PI) * 10.0)
		S.FIGHT:
			var fp: Vector2 = fight["pos"]
			var t: float = fight["tension"]
			var sag := (1.0 - clampf(t, 0.0, 1.0)) * 10.0
			var prev := rod_tip
			for i in range(1, 11):
				var k := i / 10.0
				var p := rod_tip.lerp(fp, k) + Vector2(sag * sin(k * PI), 0)
				ci.draw_line(prev, p, line_c if t < 0.95 else Color(1, 0.6, 0.55))
				prev = p
			Paint.ellipse(ci, fp, 5, 2, Color(0.05, 0.04, 0.08, 0.55))
		S.PICKUP:
			var k := clampf(st_t / 0.35, 0.0, 1.0)
			if pickup_from.size() == N + 1:
				for i in N:
					var a := pickup_from[i].lerp(rod_tip, k)
					var b := pickup_from[i + 1].lerp(rod_tip, k)
					ci.draw_line(a + Vector2(0, -k * 6), b + Vector2(0, -k * 6), line_c)
		S.READY:
			var c := Color(1, 0.95, 0.9, 0.35 + 0.15 * sin(time * 3.0))
			var tp := target.floor()
			ci.draw_rect(Rect2(tp.x - 4, tp.y, 2, 1), c)
			ci.draw_rect(Rect2(tp.x + 3, tp.y, 2, 1), c)
			ci.draw_rect(Rect2(tp.x, tp.y - 3, 1, 2), c)
			ci.draw_rect(Rect2(tp.x, tp.y + 2, 1, 2), c)


## Fly line loop: the rod leg runs out to the loop, the fly leg trails back.
func _draw_loop(ci: CanvasItem, start: Vector2, dir: Vector2, length: float, unroll: float,
		sag: float, c: Color, lift_y := 0.0) -> void:
	var a := length * (0.5 + 0.5 * unroll)
	var b := length - a
	var perp := dir.orthogonal() * 3.0
	var loop_p := start + dir * a
	var prev := start
	for i in range(1, 9):
		var k := i / 8.0
		var p := start + dir * a * k + Vector2(0, sag * k * k + lift_y * sin(k * PI))
		ci.draw_line(prev, p, c)
		prev = p
	if b > 1.0:
		var lp := loop_p + Vector2(0, sag + lift_y * 0.0)
		ci.draw_line(lp, lp + perp, c)
		ci.draw_line(lp + perp, lp + perp - dir * b, Color(c.r, c.g, c.b, 0.7))


func _draw_hud(ci: CanvasItem) -> void:
	var cream := Color(1.0, 0.92, 0.84, 0.9)
	var mins := 31 + int(time / 6.0)
	PixelFont.draw(ci, Vector2(W - 44, 6), "%d:%02d AM" % [6 + mins / 60, mins % 60], cream)
	PixelFont.draw(ci, Vector2(8, 6), "TROUT %d" % catch_count, cream)

	if msg_t < 0.0:
		var a := clampf(-msg_t, 0.0, 1.0)
		PixelFont.draw_centered(ci, W / 2.0, 48, msg, Color(1, 0.94, 0.86, a))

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
			S.READY: h = "AIM: MOUSE / ARROWS     HOLD SPACE: BACKCAST     LET GO: FORWARD CAST"
			S.BACKCAST: h = "WAIT FOR THE LINE TO STRAIGHTEN... THEN LET GO"
			S.DRIFT: h = "A / LEFT: MEND UPSTREAM     D / RIGHT: MEND DOWNSTREAM     SPACE: PICK UP"
			S.RISE: h = "..."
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
				col = col.darkened(0.2)   # outline-ish edge
			ci.draw_rect(Rect2(x0 + x * s, c.y + y * s, s, s), col)
	# spots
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
	# eye, mouth, fins
	ci.draw_rect(Rect2(x0 + floorf(0.07 * L) * s, c.y - floorf(Hh * 0.25) * s, s, s), Color(0.05, 0.04, 0.04))
	ci.draw_rect(Rect2(x0, c.y + s, 3 * s, s), (sp["back"] as Color).darkened(0.3))
	for k in 4:
		ci.draw_rect(Rect2(x0 + floorf((0.40 + k * 0.03) * L) * s, c.y - (Hh + 1 + k % 2) * s, s, s), (sp["back"] as Color).darkened(0.1))
		ci.draw_rect(Rect2(x0 + floorf((0.50 + k * 0.03) * L) * s, c.y + (Hh + k % 2) * s, s, s), (sp["belly"] as Color).darkened(0.15))
	if sp["slash"]:
		for k in 4:
			ci.draw_rect(Rect2(x0 + floorf((0.1 + k * 0.02) * L) * s, c.y + floorf(Hh * 0.75) * s, s, s), Color(0.9, 0.2, 0.15))
