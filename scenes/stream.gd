extends GameScene
## A named spot on a real river, as a walkable isometric diorama.
##
## World space: x runs downstream along the reach, y runs across the river
## (far bank -> near bank), z is height. P() projects to the screen (2:1 iso)
## relative to a camera that follows the angler along the near bank.
##
## Three methods, each suited to different water (see Rivers.SUIT):
##  DRY FLY   - cast, mend for a drag-free drift, wait a beat on the rise.
##              Watch for refusals (a small bulge, no take).
##  STREAMER  - cast across, tap SPACE to strip. Fish follow a moving fly and
##              eat on the pause. Strip-set (tap) on the thump.
##  EURO NYMPH- short lob upstream. Lead the flies with the rod tip (A/D):
##              too far ahead drags them off the bottom, behind leaves slack
##              and you can't see the sighter twitch. Set on the twitch.

enum S { READY, BACKCAST, FORWARD, LAYDOWN, DRIFT, STRIP, NYMPH, TAKE, FIGHT, LANDED, RELEASE, PICKUP, ROCK, STUDY, BOX, SIT, KNOT, REST, VIEW }

const A := 0.85
const OX := 182.9
const OY := 37.0
const WATER_TOP := 64.0
const WATER_BOT := 204.0
const BANK_FAR_Z := 6.0
const BANK_NEAR_Z := 3.0
const N := 22
const BACK_TIME := 1.7
const FWD_TIME := 1.4
const ROD := 30.0
const E_READY := 0.75
const E_TOP := 1.78
const E_STOP := 0.6
const E_FISH := 0.42
const E_NYMPH := 1.05
const MAX_CAST := [220.0, 230.0, 80.0]
const MIN_CAST := [30.0, 40.0, 22.0]
const RIG_COL := [Color(0.98, 0.85, 0.55), Color(0.95, 0.55, 0.45), Color(0.60, 0.85, 0.95)]
const WALK_SPEED := 45.0

var state := S.READY
var st_t := 0.0
var calm := 0.6
var rig := 0
var river: Dictionary
var spot: Dictionary
var env := "catskill"
var reach := Reach.new()
var water_tex: ImageTexture
var cam := 0.0
var cam_y := 0.0
var walk_t := 0.0
var walking := false
var start_x := 300.0

var angler := Vector2(300, 214)
var hand2 := Vector2(302, 212)
var hand3 := Vector3(302, 212, 17)
var rod_dir2 := Vector2(0.2, -1.0).normalized()
var elev := E_READY
var elev_start := E_READY
var tip3 := Vector3.ZERO
var rod_tip := Vector2.ZERO
var target := Vector2(300, 120)
var target_off := Vector2(-20, -90)
var mouse_aim := false

# line on the water (dry + streamer)
var pts := PackedVector2Array()
var seg := 5.0
var seg_max := 7.0
var mend_queue := 0.0
var mend_cd := 0.0
var lift := 0.0
var drag_level := 0.0
var fly_speed := 0.0
var drift_t := 0.0
var swing_t := 0.0
var fly := Vector2.ZERO
var fly_depth := 0.0
# streamer
var last_strip := -99.0
var strips: Array = []
var press_t := 0.0
var holding := false
var flash_t := 0.0
# nymph
var nym := Vector2.ZERO
var nym_depth := 0.0
var rod_angle := -PI * 0.5
var gap := 6.0
var twitch_t := 0.0

# line in the air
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
var sparkles: Array = []
var mists: Array = []
var far_props: Array = []
var near_props: Array = []
var peaks: Array = []
var fish: Array = []
var rise_fish: Dictionary = {}
var take_kind := ""
var take_seen := true
var fight: Dictionary = {}
var caught: Dictionary = {}
var catch_count := 0
var natural_rise_t := 3.0
var show_hints := true
var sky: ColorRect
var sky_p := 1.0
var rng := RandomNumberGenerator.new()

# flies + hatches
var fly_id := "adams"
var last_fly := ["adams", "bugger", "hares_ear"]
# knots: tied last night at the kitchen table, so decent to start
var knot: KnotGame = null
var knot_q := [0.8, 0.8, 0.8]     # fly knot per rig
var tippet_q := 0.8               # the surgeon's knot to the leader
var tippet_in := 30.0             # inches of tippet left
var pending_fly: Dictionary = {}
var pending_line := ""
var needs_retie := false
var fly_mult := 1.0
var food_base: Dictionary = {}
var hatches: Array = []
var air_bugs: Array = []
var ov_t := 0.0
var box_side := 0
var box_cur := 0
var rock_bugs: Array = []
var rock_food: Dictionary = {}
var rock_water := "riffle"
var air_close: Array = []
var drips: Array = []

# sitting by the river
var sit_phase := 0          # 0 settling in (fade out), 1 sitting, 2 getting up
var sit_t := 0.0
var sit_p := 0.42
var sit_line := 0
var sit_line_t := 12.0
var sit_text := ""
var sit_text_t := -1.0
var sit_streaks: Array = []
var sit_rings: Array = []
var sit_birds: Array = []
var sit_bird_t := 8.0
var sit_mists: Array = []
var sit_blades: Array = []
var unfade := 0.0


var day: Dictionary = {}
const BRIDGES := {"beaverkill": "THE COVERED BRIDGE", "madison": "VARNEY BRIDGE", "deschutes": "THE MAUPIN BRIDGE"}
# the season, and what you tied last night
var month := 6
var tied: Dictionary = {}
var tied_ok := {}
# taking a break: the menu, and whichever quiet view you're in
var rest_sel := 0
var rest_items: Array = []
var view_obj = null
var view_kind := ""
var ate := false
# weather that comes through
var rain_at := -1.0
var rain_end := -1.0
var raining := false
var rain_k := 0.0
var hat_id := "dad"
var rain: Array = []


func _ready() -> void:
	rng.randomize()
	var st := game_state()
	calm = float(st.get("calm", 0.6))
	var ri := int(st.get("river", 0))
	river = Rivers.river(ri)
	spot = Rivers.spot(ri, int(st.get("spot", 0)))
	env = river["env"]
	reach.build(spot, env, rng)
	# today's conditions, from the gauges and the forecast
	var days: Array = st.get("day", [])
	if days.size() > ri:
		day = days[ri]
		var ratio: float = day["ratio"]
		reach.flow = clampf(0.75 + 0.25 * ratio, 0.85, 1.25)
		reach.stain = clampf((ratio - 1.4) / 0.9, 0.0, 0.8)
	hat_id = str(st.get("hat", "dad"))
	var dev: Dictionary = st.get("dev", {})
	if dev.has("knot"):
		var kk: String = dev["knot"]
		knot = KnotGame.new(kk, "" if kk == "surgeon" else ("bugger" if kk == "loop" else "adams"), calm)
		knot.debug_skip(int(dev.get("kstep", "0")))
		pending_fly = {} if kk == "surgeon" else Bugs.fly("bugger" if kk == "loop" else "adams")
		pending_line = "TIED ON."
		state = S.KNOT
	water_tex = reach.bake()
	rig = int(spot["best"])
	fly_id = last_fly[rig]
	month = int((st.get("date", Season.tomorrow()) as Dictionary)["month"])
	food_base = Season.food(river["id"], month, Bugs.RIVER_FOOD[river["id"]]["food"])
	var pool := Season.hatch_pool(river["id"], month)
	var hl: Array = []
	for k in 4:
		hl.append(pool[rng.randi() % pool.size()])
	tied = st.get("tied", {})
	for id in tied:
		var tf := Bugs.fly(id)
		var ok := (tf["match"] as Array).is_empty() or int(tf["method"]) == Rivers.STREAMER
		for b in tf["match"]:
			if Season.chart(river["id"], month).has(b) and Season.size_ok(b, int(tied[id]["hook"])):
				ok = true
		tied_ok[id] = ok
	var sky_name := str(day.get("sky", ""))
	if sky_name == "DRIZZLE" or (sky_name in ["HIGH OVERCAST", "FOG THEN SUN"] and rng.randf() < 0.4) or (sky_name == "CLEAR" and rng.randf() < 0.1):
		rain_at = rng.randf_range(150.0, 330.0)
	if dev.has("rain"):
		rain_at = 3.0
	if dev.has("rest"):
		_open_view.call_deferred(str(dev["rest"]))
		if dev["rest"] == "truck":
			raining = true
			rain_k = 1.0
			rain_end = 9999.0
	var t0 := rng.randf_range(45.0, 100.0)
	var hatch_mult := 1.0
	match str(day.get("sky", "")):
		"HIGH OVERCAST", "DRIZZLE": hatch_mult = 1.3
		"FLURRIES": hatch_mult = 1.15
		"CLEAR": hatch_mult = 0.85
	for k in 4:
		var dur := rng.randf_range(170.0, 260.0) * hatch_mult
		hatches.append({"bug": hl[k % hl.size()], "t0": t0, "t1": t0 + dur})
		t0 += dur + rng.randf_range(50.0, 110.0)
	var sseg: Dictionary = reach.segs[clampi(int(spot.get("start", 0)), 0, reach.segs.size() - 1)]
	start_x = clampf((sseg["x0"] + sseg["x1"]) * 0.5, 80.0, reach.length - 80.0)
	angler.x = start_x
	cam = angler.x - 250.0
	cam_y = reach.warp_y(angler.x, angler.y) - angler.y
	_update_hand()

	sky = make_sky(Rect2(0, 0, W, H), 0.55, sky_p)
	(sky.material as ShaderMaterial).set_shader_parameter("sun_x", 0.84)
	make_fg()
	if synth():
		synth().set_mode(Synth.Mode.CREEK)
	_gen_decor()
	_gen_fish()
	for i in 220:
		streaks.append({"p": Vector2(cam + rng.randf_range(-260, 760), rng.randf_range(WATER_TOP + 2, WATER_BOT - 2))})
	for i in 520:
		var sx := rng.randf_range(-200, reach.length + 200)
		var t := reach.type_at(sx)
		if t == "riffle" or t == "pocket":
			sparkles.append(Vector2(sx, rng.randf_range(WATER_TOP + 4, WATER_BOT - 4)))
	for i in 10:
		mists.append({"p": Vector2(cam + rng.randf_range(-260, 760), rng.randf_range(WATER_TOP + 6, WATER_BOT - 20)), "w": rng.randf_range(40, 80)})
	_update_rod()
	air_pts = _ready_line()
	_say("%s  -  %s" % [spot["name"], river["name"]], 4.0)


# ================================================================ projection
func P(w: Vector2, z := 0.0) -> Vector2:
	var x := w.x - cam
	var y := reach.warp_y(w.x, w.y) - cam_y
	return Vector2(OX + (x - y) * A, OY + (x + y) * A * 0.5 - z * A).floor()


func P3(v: Vector3) -> Vector2:
	return P(Vector2(v.x, v.y), v.z)


func unP(s: Vector2) -> Vector2:
	var u := (s.x - OX) / A
	var v := (s.y - OY) / (A * 0.5)
	var dx := (u + v) * 0.5 + cam
	return Vector2(dx, reach.unwarp_y(dx, (v - u) * 0.5 + cam_y))


## Fills a band between two river-space rows (y0 at z0, y1 at z1), following the bends.
func fill_band(ci: CanvasItem, x0: float, x1: float, y0: float, z0: float, y1: float, z1: float, col: Color, step := 12.0) -> void:
	var cols := PackedColorArray([col, col, col, col])
	var x := x0
	var a0 := P(Vector2(x, y0), z0)
	var b0 := P(Vector2(x, y1), z1)
	while x < x1:
		var xn := minf(x + step, x1)
		var a1 := P(Vector2(xn, y0), z0)
		var b1 := P(Vector2(xn, y1), z1)
		ci.draw_primitive(PackedVector2Array([a0, a1, b1, b0]), cols, PackedVector2Array())
		a0 = a1
		b0 = b1
		x = xn


func edge_line(ci: CanvasItem, x0: float, x1: float, y: float, z: float, col: Color, width := 1.0, step := 12.0) -> void:
	var prev := P(Vector2(x0, y), z)
	var x := x0 + step
	while x <= x1:
		var p := P(Vector2(x, y), z)
		ci.draw_line(prev, p, col, width)
		prev = p
		x += step


func quad(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	ci.draw_primitive(PackedVector2Array([a, b, c, d]), PackedColorArray([col, col, col, col]), PackedVector2Array())


## Fan-fills a small convex shape without triangulation (never errors on thin shapes).
func fan(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	var cols := PackedColorArray([col, col, col])
	for i in range(1, pts.size() - 1):
		ci.draw_primitive(PackedVector2Array([pts[0], pts[i], pts[i + 1]]), cols, PackedVector2Array())


func on_screen(s: Vector2, margin := 40.0) -> bool:
	return s.x > -margin and s.x < W + margin and s.y > -margin and s.y < H + margin * 2.0


# ===================================================================== world
func current_at(p: Vector2) -> Vector2:
	return reach.current_at(p, time)


func _gen_decor() -> void:
	far_props.clear()
	near_props.clear()
	var x0 := -260.0
	var x1 := reach.length + 260.0
	var n := int((x1 - x0) / 5.0)
	for i in n:
		var px := x0 + i * 5.0 + rng.randf_range(0, 5)
		match env:
			"catskill":
				var ty := rng.randf_range(-26, 58)
				var kind := "pine" if rng.randf() < 0.35 else "hard"
				far_props.append({"p": Vector2(px, ty), "k": kind, "h": rng.randf_range(20, 34) + (58.0 - ty) * 0.22})
			"madison":
				if rng.randf() < 0.55:
					far_props.append({"p": Vector2(px, rng.randf_range(44, 60)), "k": "willow", "h": rng.randf_range(8, 14)})
				if rng.randf() < 0.5:
					far_props.append({"p": Vector2(px, rng.randf_range(-24, 44)), "k": "sage", "h": rng.randf_range(3, 5)})
				if rng.randf() < 0.05:
					far_props.append({"p": Vector2(px, rng.randf_range(10, 50)), "k": "cotton", "h": rng.randf_range(30, 42)})
			"deschutes":
				if rng.randf() < 0.18:
					far_props.append({"p": Vector2(px, rng.randf_range(-16, 40)), "k": "juniper", "h": rng.randf_range(7, 12)})
				if rng.randf() < 0.35:
					far_props.append({"p": Vector2(px, rng.randf_range(48, 61)), "k": "alder", "h": rng.randf_range(14, 22)})
				if rng.randf() < 0.4:
					far_props.append({"p": Vector2(px, rng.randf_range(-20, 46)), "k": "sage", "h": rng.randf_range(3, 4)})
	far_props.sort_custom(func(a, b): return a["p"].x + a["p"].y < b["p"].x + b["p"].y)
	var m := int((x1 - x0) / 2.4)
	for i in m:
		var p := Vector2(x0 + i * 2.4 + rng.randf_range(0, 2.4), rng.randf_range(WATER_BOT + 3, 430))
		near_props.append({"p": p, "k": "tuft", "h": rng.randf_range(2, 6)})
	for i in int((x1 - x0) / 30.0):
		var p := Vector2(rng.randf_range(x0, x1), rng.randf_range(WATER_BOT + 24, 420))
		var k := "bush"
		if env == "madison":
			k = "sage"
		elif env == "deschutes":
			k = "sage" if rng.randf() < 0.7 else "alder"
		near_props.append({"p": p, "k": k, "h": rng.randf_range(4, 9) if k != "alder" else rng.randf_range(16, 24)})
	near_props.append({"p": Vector2(start_x - 26, 224), "k": "sign", "h": 12.0})
	near_props.sort_custom(func(a, b): return a["p"].x + a["p"].y < b["p"].x + b["p"].y)
	peaks.clear()
	for i in 40:
		peaks.append({"x": i * 46.0 + rng.randf_range(-10, 10), "h": rng.randf_range(40, 90), "w": rng.randf_range(34, 60)})


func _gen_fish() -> void:
	fish.clear()
	var dens := {"riffle": 0.9, "run": 1.0, "pool": 1.1, "glassy": 0.8, "pocket": 1.1}
	for s in reach.segs:
		var L: float = s["x1"] - s["x0"]
		var count := maxi(1, int(roundf(L / 150.0 * dens[s["type"]])))
		for k in count:
			fish.append(_spawn_fish(s))


func _spawn_fish(s: Dictionary) -> Dictionary:
	var p := Vector2.ZERO
	var placed := false
	if s["type"] == "pocket" or rng.randf() < 0.3:
		var options: Array = reach.rocks.filter(func(r): return r["p"].x > s["x0"] and r["p"].x < s["x1"])
		if options.size() > 0:
			var r: Dictionary = options[rng.randi() % options.size()]
			p = (r["p"] as Vector2) + Vector2(8.0 + r["r"], rng.randf_range(-2, 2))
			placed = true
	if not placed and reach.logs.size() > 0 and rng.randf() < 0.3:
		var lgs: Array = reach.logs.filter(func(l): return l["p1"].x > s["x0"] and l["p1"].x < s["x1"])
		if lgs.size() > 0:
			var lg: Dictionary = lgs[rng.randi() % lgs.size()]
			p = (lg["p1"] as Vector2) + Vector2(10, 0)
			p.y = clampf(p.y, WATER_TOP + 6, WATER_BOT - 6)
			placed = true
	if not placed:
		var lanes := [0.22, 0.32, 0.40, 0.72, 0.80]
		p = Vector2(rng.randf_range(s["x0"] + 10, s["x1"] - 10), lerpf(WATER_TOP, WATER_BOT, lanes[rng.randi() % lanes.size()] + rng.randf_range(-0.03, 0.03)))
	return {"p": p, "home": p, "wtype": reach.type_at(p.x), "spook": 0.0, "wary": 0.0,
		"size": rng.randf_range(0.4, 1.0), "ph": rng.randf() * TAU, "alpha": 0.0,
		"mood": rng.randf_range(0.2, 1.0), "mood_t": rng.randf_range(10, 30), "chase": false}


func _suit(f: Dictionary, method: int) -> float:
	return Rivers.SUIT[f["wtype"]][method]


func _spook(f: Dictionary) -> void:
	f["spook"] = rng.randf_range(9.0, 15.0)
	f["dart"] = 1.0
	f["chase"] = false


func _ring(p: Vector2, r: float, life := 1.6, strength := 1.0) -> void:
	rings.append({"p": p, "r": r, "t": 0.0, "life": life, "s": strength})


func _say(text: String, life := 2.6) -> void:
	msg = text
	msg_t = -life


func _set_state(s: int) -> void:
	state = s
	st_t = 0.0


func _update_hand() -> void:
	hand2 = angler + Vector2(2, -2)
	hand3 = Vector3(hand2.x, hand2.y, BANK_NEAR_Z + 14.0)


func _update_rod() -> void:
	tip3 = hand3 + Vector3(rod_dir2.x * cos(elev) * ROD, rod_dir2.y * cos(elev) * ROD, sin(elev) * ROD)
	rod_tip = Vector2(tip3.x, tip3.y)


func _aim_rod(dir: Vector2, e: float, delta: float, rate := 4.0) -> void:
	rod_dir2 = rod_dir2.lerp(dir.normalized(), minf(1.0, delta * rate)).normalized()
	elev = lerpf(elev, e, minf(1.0, delta * rate * 0.6))
	_update_rod()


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


func _nymph_line3() -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(N + 1)
	for i in N + 1:
		var t := float(i) / N
		out[i] = tip3.lerp(Vector3(nym.x, nym.y, 0.0), t)
	return out


# ==================================================================== update
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_aim = true


func _process(delta: float) -> void:
	time += delta
	st_t += delta
	msg_t += delta
	flash_t = maxf(0.0, flash_t - delta)
	twitch_t = maxf(0.0, twitch_t - delta)
	sky_p = minf(1.45, sky_p + delta * 0.0015)
	if state == S.SIT and sit_phase >= 1 and not (sit_phase == 2 and sit_t > 1.2):
		set_sky(sky, sit_p)
	else:
		set_sky(sky, sky_p)
	unfade = maxf(0.0, unfade - delta)
	_weather(delta)
	if Input.is_action_just_pressed("hints"):
		show_hints = not show_hints
	if Input.is_action_just_pressed("back") and state in [S.READY, S.PICKUP]:
		done.emit("map")
	if OS.is_debug_build() and Input.is_key_pressed(KEY_F7) and hatches.size() > 0 and _hatch()["k"] < 0.5:
		time = hatches[0]["t0"] + 50.0  # dev: skip ahead to the first hatch
	if OS.is_debug_build() and Input.is_key_pressed(KEY_F6) and state == S.READY:
		fly = target
		rise_fish = fish[0]
		_hook()

	if Bugs.fly(fly_id)["method"] != rig:
		fly_id = last_fly[rig]
	var at := fly if state in [S.DRIFT, S.STRIP, S.NYMPH, S.TAKE] else target
	fly_mult = _fly_mult(at)
	_update_air(delta)
	_update_world(delta)
	match state:
		S.READY: _st_ready(delta)
		S.BACKCAST: _st_backcast(delta)
		S.FORWARD: _st_forward(delta)
		S.LAYDOWN: _st_laydown(delta)
		S.DRIFT: _st_drift(delta)
		S.STRIP: _st_strip(delta)
		S.NYMPH: _st_nymph(delta)
		S.TAKE: _st_take(delta)
		S.FIGHT: _st_fight(delta)
		S.LANDED: _st_landed(delta)
		S.RELEASE: _st_release(delta)
		S.PICKUP: _st_pickup(delta)
		S.ROCK, S.STUDY, S.BOX: _st_overlay(delta)
		S.SIT: _st_sit(delta)
		S.KNOT: _st_knot(delta)
		S.REST: _st_rest(delta)
		S.VIEW: _st_view(delta)
	cam = lerpf(cam, angler.x - 250.0, minf(1.0, delta * 3.0))
	cam_y = lerpf(cam_y, reach.warp_y(angler.x, angler.y) - angler.y, minf(1.0, delta * 3.0))
	fg.queue_redraw()


func _update_world(delta: float) -> void:
	for s in streaks:
		var p: Vector2 = s["p"]
		p += current_at(p) * delta
		if p.x > cam + 760.0:
			p = Vector2(p.x - 1020.0, rng.randf_range(WATER_TOP + 2, WATER_BOT - 2))
		elif p.x < cam - 260.0:
			p = Vector2(p.x + 1020.0, rng.randf_range(WATER_TOP + 2, WATER_BOT - 2))
		s["p"] = p
	for m in mists:
		var mp: Vector2 = m["p"]
		mp.x += delta * 3.0
		if mp.x > cam + 760.0:
			mp.x -= 1020.0
		elif mp.x < cam - 260.0:
			mp.x += 1020.0
		m["p"] = mp
	for r in rings:
		r["t"] += delta
	rings = rings.filter(func(r): return r["t"] < r["life"])

	for f in fish:
		f["alpha"] = minf(1.0, f["alpha"] + delta * 0.5)
		f["mood_t"] -= delta
		if f["mood_t"] <= 0.0:
			f["mood_t"] = rng.randf_range(12, 30)
			f["mood"] = clampf(f["mood"] + rng.randf_range(-0.4, 0.4), 0.1, 1.0)
		if f["spook"] > 0.0:
			f["spook"] -= delta
			if f.has("dart") and f["dart"] > 0.0:
				f["dart"] -= delta
				f["p"] += Vector2(-60, rng.randf_range(-20, 20)) * delta
			if f["spook"] <= 0.0:
				var segs := reach.segs.filter(func(s): return s["type"] == f["wtype"])
				var nf := _spawn_fish(segs[rng.randi() % segs.size()] if segs.size() > 0 else reach.segs[0])
				for k in ["p", "home", "wtype"]:
					f[k] = nf[k]
				f["wary"] = 0.0
				f["alpha"] = 0.0
				f.erase("dart")
		else:
			f["wary"] = maxf(0.0, f["wary"] - delta * 0.03)
			if not f["chase"]:
				f["p"] = (f["p"] as Vector2).move_toward(f["home"], delta * 12.0)

	natural_rise_t -= delta
	if natural_rise_t <= 0.0:
		var hk: float = _hatch()["k"]
		natural_rise_t = rng.randf_range(4.0, 10.0) / (1.0 + 4.0 * hk)
		var risers := fish.filter(func(f): return f["spook"] <= 0.0 and (f["mood"] > 0.6 or hk > 0.3) and f["wtype"] in ["glassy", "pool", "run", "riffle"])
		if risers.size() > 0 and state != S.FIGHT:
			var f: Dictionary = risers[rng.randi() % risers.size()]
			_ring(f["p"], 9.0, 2.4, 0.7)
			if synth() and absf(f["p"].x - angler.x) < 300:
				synth().plip(0.3)


func _walk(delta: float) -> void:
	var wdir := Input.get_axis("left", "right")
	walking = wdir != 0.0
	if walking:
		angler.x = clampf(angler.x + wdir * WALK_SPEED * delta, 60.0, reach.length - 60.0)
		walk_t += delta
		_update_hand()


func _aim(delta: float, keys := true) -> void:
	var dir := Vector2.ZERO
	if keys:
		dir = Vector2(Input.get_axis("aim_up_stream", "aim_down_stream"), Input.get_axis("up", "down"))
	if dir != Vector2.ZERO:
		mouse_aim = false
		target_off += dir * 90.0 * delta
	elif mouse_aim:
		target_off = unP(get_global_mouse_position()) - hand2
	target = hand2 + target_off
	target.y = clampf(target.y, WATER_TOP + 6, WATER_BOT - 10)
	var s := P(target)
	s.x = clampf(s.x, 12, W - 12)
	s.y = clampf(s.y, 30, H - 24)
	target = unP(s)
	target.y = clampf(target.y, WATER_TOP + 6, WATER_BOT - 10)
	var d := hand2.distance_to(target)
	var dir2 := (target - hand2).normalized()
	if d > MAX_CAST[rig]:
		target = hand2 + dir2 * MAX_CAST[rig]
	elif d < MIN_CAST[rig]:
		target = hand2 + dir2 * MIN_CAST[rig]
	target_off = target - hand2


func _cast_window() -> float:
	return 0.06 + 0.07 * calm


# ------------------------------------------------------------------- casting
func _st_ready(delta: float) -> void:
	_walk(delta)
	_aim(delta)
	_aim_rod(target - hand2, E_READY, delta, 3.0)
	air_pts = _ready_line()
	var new_rig := rig
	if Input.is_action_just_pressed("rig1"):
		new_rig = 0
	elif Input.is_action_just_pressed("rig2"):
		new_rig = 1
	elif Input.is_action_just_pressed("rig3"):
		new_rig = 2
	elif Input.is_action_just_pressed("rig_next"):
		new_rig = (rig + 1) % 3
	if new_rig != rig:
		rig = new_rig
		fly_id = last_fly[rig]
		var nf := Bugs.fly(fly_id)
		_say("RIGGED UP: %s  (%s #%d)" % [Rivers.METHOD_NAMES[rig], nf["name"], nf["hook"]], 2.0)
	if Input.is_action_just_pressed("flip"):
		_open_overlay(S.ROCK)
		return
	if Input.is_action_just_pressed("study"):
		_open_overlay(S.STUDY)
		return
	if Input.is_action_just_pressed("flybox"):
		_open_overlay(S.BOX)
		return
	if Input.is_action_just_pressed("sit"):
		_open_rest()
		return
	if Input.is_action_just_pressed("knot"):
		knot = KnotGame.new("surgeon", "", calm)
		pending_fly = {}
		_set_state(S.KNOT)
		return
	if Input.is_action_just_pressed("act") and needs_retie:
		_say("NOTHING ON THE END. TIE ON A FLY.", 2.4)
		_open_overlay(S.BOX)
		return
	if Input.is_action_just_pressed("act"):
		_begin_backcast(air_pts)


func _begin_backcast(from: PackedVector3Array) -> void:
	from_pts = from.duplicate()
	cast_axis = (target - hand2).normalized()
	back_len = clampf(hand2.distance_to(target) * 0.7, 30.0, 160.0)
	cast_t = 0.0
	ticked = false
	elev_start = elev
	holding = false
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
	var speed := 1.0 if rig != Rivers.NYMPH else 1.6   # a nymph lob is quicker
	cast_t += delta / BACK_TIME * speed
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
			_settle_to_ready()
		else:
			_release_cast()
	elif cast_t > 1.85:
		_release_cast()


func _release_cast() -> void:
	var dt := cast_t - 1.0
	var d := target - hand2
	var dist := minf(d.length(), MAX_CAST[rig])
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
	if rig == Rivers.NYMPH:
		lay_time *= 0.5
		land_splash = maxf(land_splash, 0.25)   # tungsten beads plop in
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
	var ft := FWD_TIME if rig != Rivers.NYMPH else FWD_TIME * 0.6
	var v := clampf(st_t / ft, 0.0, 1.0)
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
		var drop := smoothstep(0.0, 1.0, k * 1.5 - (1.0 - s01) * 0.5)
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
	var spooked := false
	for f in fish:
		if f["spook"] > 0.0:
			continue
		var fp: Vector2 = f["p"]
		var d := fp.distance_to(fly)
		var glassy_mult := 1.6 if f["wtype"] == "glassy" else 1.0   # flat water: fish see everything
		if (land_splash > 0.4 and d < (10.0 + 40.0 * land_splash) * glassy_mult) or d < 6.0 * glassy_mult:
			_spook(f)
			spooked = true
			continue
		if rig != Rivers.NYMPH:
			for i in range(2, N - 3):
				if pts[i].distance_to(fp) < 6.0:
					_spook(f)
					_say("YOU LINED A FISH. THE LINE LANDED RIGHT OVER IT.", 2.6)
					break
	if spooked:
		_say("A SHADOW BOLTS FOR COVER.", 2.2)
	drag_level = 0.0
	drift_t = 0.0
	swing_t = 0.0
	mend_queue = 0.0
	fly_depth = 0.0
	strips.clear()
	last_strip = -99.0
	match rig:
		Rivers.DRY:
			_set_state(S.DRIFT)
		Rivers.STREAMER:
			_set_state(S.STRIP)
		Rivers.NYMPH:
			nym = fly
			nym_depth = 0.0
			rod_angle = (nym + Vector2(6, 0) - hand2).angle()
			_set_state(S.NYMPH)


func _settle_to_ready() -> void:
	anim_from = air_pts.duplicate()
	if synth():
		synth().whoosh(0.3, 0.9)
	holding = false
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


func _end_drift(text: String) -> void:
	_say(text, 1.8)
	air_pts = _nymph_line3() if rig == Rivers.NYMPH else _drift_line3()
	_settle_to_ready()


# ------------------------------------------------------------- dry fly drift
func _st_drift(delta: float) -> void:
	drift_t += delta
	_aim(delta, false)
	_aim_rod(fly - hand2, E_FISH, delta, 1.5)
	_mend_input(delta)
	_simulate_line(delta, 0.25)
	_fish_dry(delta)
	if state != S.DRIFT:
		return
	swing_t = swing_t + delta if drag_level > 0.75 else 0.0
	if Input.is_action_just_pressed("act"):
		_begin_backcast(_drift_line3())
	elif swing_t > 1.5:
		_end_drift("THE FLY SWUNG ACROSS. PICK UP AND TRY AGAIN.")
	elif _drift_out():
		_end_drift("END OF THE DRIFT.")


func _drift_out() -> bool:
	var fs := P(fly)
	return fs.x > W - 4 or fs.y > H - 4 or drift_t > 25.0 or fly.y > WATER_BOT - 2


func _mend_input(delta: float) -> void:
	mend_cd -= delta
	if mend_cd <= 0.0:
		if Input.is_action_just_pressed("left"):
			_mend(-1.0)
		elif Input.is_action_just_pressed("right"):
			_mend(1.0)


func _mend(dir: float) -> void:
	mend_queue += dir * 26.0
	seg = minf(seg * 1.04, seg_max)
	mend_cd = 0.35
	lift = 1.0
	if synth():
		synth().whoosh(0.3, 0.6)


func _simulate_line(delta: float, fly_w: float) -> void:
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
			var c := current_at(pts[i])
			if i == N and rig == Rivers.STREAMER:
				c *= 1.0 - 0.35 * fly_depth   # a sunk streamer rides slower water
			pts[i] += c * delta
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
				var wb := fly_w if i + 1 == N else 0.5
				var sum := wa + wb
				pts[i] = a + d * excess * (wa / sum)
				pts[i + 1] = b - d * excess * (wb / sum)
	var disp := pts[N] - before
	fly = pts[N]
	fly_speed = disp.length() / maxf(delta, 0.001)
	var td := clampf((fly_speed - 4.0) / 14.0, 0.0, 1.0)
	drag_level = lerpf(drag_level, td, minf(1.0, delta * 6.0))


func _fish_dry(delta: float) -> void:
	for f in fish:
		if f["spook"] > 0.0:
			continue
		var d: float = (f["p"] as Vector2).distance_to(fly)
		if d > 20.0:
			continue
		if drag_level > 0.35:
			f["wary"] += delta * 1.6
			if f["wary"] > 1.0:
				_spook(f)
				_say("THE FLY DRAGGED. IT WASN'T FOOLED.", 2.4)
		elif drift_t > 0.5 and maxf(f["mood"], _hatch()["k"]) > 0.35:
			var mood := maxf(f["mood"], _hatch()["k"] * 0.95)
			var chance: float = delta * 1.15 * _suit(f, Rivers.DRY) * (1.0 - drag_level / 0.35) * (0.6 + 0.5 * calm) \
				* (1.0 - f["wary"] * 0.7) * mood * fly_mult
			if rng.randf() < chance:
				var refusal: bool = rng.randf() < 0.28 + f["wary"] * 0.4 + drag_level + clampf((1.4 - fly_mult) * 0.2, 0.0, 0.3)
				_start_take(f, "refusal" if refusal else "dry")
				return


# ----------------------------------------------------------------- streamers
func _st_strip(delta: float) -> void:
	drift_t += delta
	_aim(delta, false)
	_aim_rod(fly - hand2, E_FISH * 0.6, delta, 1.5)
	_mend_input(delta)
	if Input.is_action_just_pressed("act"):
		_strip()
		holding = true
		press_t = 0.0
	if holding:
		if Input.is_action_pressed("act"):
			press_t += delta
			if press_t > 0.35:
				_begin_backcast(_drift_line3())
				return
		else:
			holding = false
	fly_depth = minf(1.0, fly_depth + delta * 0.5)
	_simulate_line(delta, 0.55)
	if _snag_check(fly, fly_depth, delta):
		return
	_fish_streamer(delta)
	if state != S.STRIP:
		return
	if seg * N < 26.0 or fly.distance_to(rod_tip) < 18.0:
		_end_drift("STRIPPED IN TO YOUR FEET.")
	elif _drift_out():
		_end_drift("END OF THE SWING.")


func _strip() -> void:
	seg = maxf(1.0, seg - 7.0 / N)
	last_strip = time
	strips.append(time)
	strips = strips.filter(func(t): return time - t < 3.0)
	if synth():
		synth().whoosh(0.12, 0.18)


func _fish_streamer(delta: float) -> void:
	var since := time - last_strip
	for f in fish:
		if f["spook"] > 0.0:
			continue
		var fp: Vector2 = f["p"]
		var d := fp.distance_to(fly)
		var suit := _suit(f, Rivers.STREAMER)
		if f["chase"]:
			var away := (fly - rod_tip).normalized()
			f["p"] = fp.move_toward(fly + away * 7.0, 46.0 * delta)
			if fly.distance_to(rod_tip) < 34.0:
				if rng.randf() < delta * 3.0:
					f["chase"] = false
					f["wary"] += 0.4
					_say("IT FOLLOWED TO YOUR FEET AND TURNED AWAY.", 2.4)
			elif since > 0.25 and since < 0.9:
				var chance: float = delta * 2.2 * suit * (0.6 + 0.4 * calm) * (1.0 - f["wary"] * 0.6) * fly_mult
				if rng.randf() < chance:
					_start_take(f, "streamer")
					return
			elif since > 1.6 and rng.randf() < delta * 1.2:
				f["chase"] = false
				_say("IT LOST INTEREST. KEEP THE FLY MOVING.", 2.2)
			if strips.size() >= 9 and rng.randf() < delta * 0.8:
				f["chase"] = false
				_say("TOO FAST. IT GAVE UP THE CHASE. TRY PAUSING.", 2.4)
		elif d < 45.0 and fly_speed > 6.0 and fly_depth > 0.3 and f["mood"] > 0.3:
			var notice: float = delta * 1.3 * suit * f["mood"] * (1.0 - f["wary"]) * fly_mult
			if rng.randf() < notice:
				f["chase"] = true


# --------------------------------------------------------------- euro nymph
func _st_nymph(delta: float) -> void:
	drift_t += delta
	_nymph_sim(delta, true)
	if state != S.NYMPH:
		return
	if _snag_check(nym, nym_depth, delta):
		return
	if Input.is_action_just_pressed("act"):
		_begin_backcast(_nymph_line3())
	elif nym.x > hand2.x + 80.0 or nym.distance_to(hand2) > 115.0 or drift_t > 30.0 or nym.y > WATER_BOT - 4:
		_end_drift("END OF THE DRIFT. LOB IT BACK UPSTREAM.")


func _nymph_sim(delta: float, allow_takes: bool) -> void:
	rod_angle += Input.get_axis("left", "right") * 0.9 * delta
	rod_dir2 = Vector2.from_angle(rod_angle)
	elev = lerpf(elev, E_NYMPH, minf(1.0, delta * 3.0))
	_update_rod()
	var dist := hand2.distance_to(nym)
	var lead_pt := hand2 + rod_dir2 * dist
	gap = lead_pt.x - nym.x
	nym_depth = minf(1.0, nym_depth + delta * 0.55)
	nym.x += current_at(nym).x * (1.0 - 0.45 * nym_depth) * delta
	if gap > 16.0:
		nym.x += (gap - 16.0) * 1.5 * delta
		nym_depth = maxf(0.15, nym_depth - delta * (gap - 16.0) * 0.06)
	nym = nym.move_toward(hand2, delta * 1.5)
	fly = nym
	if not allow_takes:
		return
	for f in fish:
		if f["spook"] > 0.0:
			continue
		var d: float = (f["p"] as Vector2).distance_to(nym)
		if d > 16.0:
			continue
		if gap > 16.0:
			f["wary"] += delta * 0.8
		elif nym_depth > 0.6 and f["mood"] > 0.25:
			var chance: float = delta * 1.4 * _suit(f, Rivers.NYMPH) * maxf(f["mood"], _prehatch()["k"]) * (1.0 - f["wary"] * 0.7) * (0.7 + 0.4 * calm) * fly_mult
			if rng.randf() < chance:
				_start_take(f, "nymph")
				return


# --------------------------------------------------------------- takes
func _start_take(f: Dictionary, kind: String) -> void:
	rise_fish = f
	take_kind = kind
	take_seen = true
	match kind:
		"dry":
			_ring(fly, 12.0, 1.6, 1.3)
			if synth():
				synth().plip(1.0)
				synth().splash(0.25)
		"refusal":
			_ring(fly, 4.0, 0.9, 0.7)
		"streamer":
			flash_t = 0.3
			_ring(fly, 6.0, 0.8, 0.8)
			if synth():
				synth().tick()
				synth().splash(0.15)
		"nymph":
			take_seen = gap >= 2.0 and gap <= 16.0
			if take_seen:
				twitch_t = 0.35
				if synth():
					synth().tick()
	_set_state(S.TAKE)


func _st_take(delta: float) -> void:
	match rig:
		Rivers.NYMPH:
			_nymph_sim(delta, false)
		Rivers.STREAMER:
			_simulate_line(delta, 0.55)
		_:
			_simulate_line(delta, 0.25)
	var lo := 0.0
	var hi := 0.3
	match take_kind:
		"dry":
			lo = 0.15
			hi = 0.15 + 0.22 + 0.15 * calm
		"refusal":
			hi = 0.7
		"streamer":
			hi = 0.32 + 0.1 * calm
		"nymph":
			hi = 0.35 + 0.12 * calm
	if Input.is_action_just_pressed("act"):
		if take_kind == "refusal":
			rise_fish["wary"] += 0.6
			_miss("A REFUSAL. IT CHANGED ITS MIND AT THE LAST SECOND.", false)
		elif st_t < lo:
			_miss("TOO QUICK. YOU PULLED IT FROM ITS MOUTH.", true)
		elif take_kind == "nymph" and not take_seen and rng.randf() > 0.35:
			_miss("NOTHING THERE. SLACK LINE HIDES THE TAKES.", false)
		else:
			_hook()
		return
	if st_t > hi:
		match take_kind:
			"refusal":
				rise_fish["wary"] += 0.5
				_say("A REFUSAL. TOO MUCH DRAG, OR THE WRONG FLY.", 2.6)
				_set_state(S.DRIFT)
			"nymph":
				rise_fish["wary"] += 0.5
				_say("THE SIGHTER PAUSED. YOU MISSED IT." if take_seen else "A FISH ATE AND LET GO. TOO MUCH SLACK TO SEE IT.", 2.8)
				_set_state(S.NYMPH)
			"streamer":
				rise_fish["chase"] = false
				rise_fish["wary"] += 0.5
				_say("THUMP... AND GONE. STRIP-SET FASTER.", 2.4)
				_set_state(S.STRIP)
			_:
				_miss("TOO SLOW. IT SPAT THE FLY.", true)


func _miss(text: String, spook: bool) -> void:
	_say(text, 2.6)
	if spook and not rise_fish.is_empty():
		_spook(rise_fish)
	air_pts = _nymph_line3() if rig == Rivers.NYMPH else _drift_line3()
	_settle_to_ready()


# ------------------------------------------------------------------- fighting
func _pick_species() -> String:
	var opts: Array = river["species"]
	var total := 0.0
	for o in opts:
		total += float(o[1])
	var r := rng.randf() * total
	for o in opts:
		r -= float(o[1])
		if r <= 0.0:
			return o[0]
	return opts[0][0]


func _hook() -> void:
	var size: float = rise_fish.get("size", 0.7)
	fight = {
		"pos": fly, "line": fly.distance_to(rod_tip), "tension": 0.5, "stamina": 1.0,
		"run_dir": Vector2.UP, "run_t": 0.0, "power": 0.8, "over_t": 0.0,
		"species": _pick_species(), "size": size, "jump_t": 1.5,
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
		f["run_t"] = rng.randf_range(0.5, 1.6)
		var rest := rng.randf() < 0.32
		f["run_dir"] = Vector2.from_angle(rng.randf_range(-PI * 0.95, -PI * 0.05))
		f["power"] = (rng.randf_range(0.05, 0.2) if rest else rng.randf_range(0.55, 1.1)) * (0.35 + 0.65 * f["stamina"]) * (0.7 + 0.5 * f["size"])
	var power: float = f["power"]
	var reeling := Input.is_action_pressed("act")
	var tgt := power * 0.78 + (0.40 if reeling else 0.05)
	f["tension"] = lerpf(f["tension"], tgt, minf(1.0, delta * 3.5))
	var line: float = f["line"]
	if reeling:
		line -= delta * 26.0 * (1.0 - power * 0.8)
	else:
		line += delta * 38.0 * power * power
	line = clampf(line, 0.0, 240.0)
	f["line"] = line
	f["stamina"] = maxf(0.05, f["stamina"] - delta * (0.03 + f["tension"] * 0.07))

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

	if f["tension"] > _knot_limit():
		f["over_t"] += delta
	else:
		f["over_t"] = maxf(0.0, f["over_t"] - delta)
	if f["over_t"] > 0.28:
		if synth():
			synth().reel_rate = 0.0
			synth().tick()
		if knot_q[rig] < 0.6 or tippet_q < 0.55:
			_say("THE KNOT GAVE. A LITTLE PIGTAIL ON THE TIPPET. RETIE (F).", 3.6)
		else:
			_say("SNAP. TOO MUCH PRESSURE. IT'S OKAY. RETIE (F).", 3.6)
		needs_retie = true
		if not rise_fish.is_empty():
			_spook(rise_fish)
		air_pts = _ready_line()
		_set_state(S.READY)
		return
	if line < 20.0:
		if synth():
			synth().reel_rate = 0.0
			synth().splash(0.3)
		var sz: Array = river["size"]
		var inches := int(roundf(lerpf(sz[0], sz[1], f["size"]) + rng.randf_range(-1.0, 1.0)))
		var sp: Dictionary = Rivers.SPECIES[f["species"]]
		caught = {"species": f["species"], "inches": inches, "seed": rng.randi(), "name": sp["name"],
			"spot": spot["name"], "river": river["name"], "method": Rivers.METHOD_NAMES[rig]}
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
			_spook(rise_fish)
		_say(["GO ON THEN.", "BACK TO THE SEAM.", "SEE YOU NEXT SPRING.", "GENTLE HANDS."][rng.randi() % 4], 2.0)
		_set_state(S.READY)


# =================================================================== drawing
func _draw_fg() -> void:
	var ci := fg
	if state == S.VIEW and view_obj:
		var vg := clampf((sky_p - 0.5) / 0.6, 0.0, 1.0)
		if view_kind == "truck":
			view_obj.draw(ci, vg, Kit.VEHICLES[int(game_state().get("vehicle", 0))]["id"], str(game_state().get("hat", "dad")))
		else:
			view_obj.draw(ci, vg)
		if unfade > 0.0:
			ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.04, unfade))
		return
	if state == S.SIT and sit_phase >= 1 and not (sit_phase == 2 and sit_t > 1.2):
		_draw_sit(ci)
		_draw_sit_fade(ci)
		return
	var glow := clampf(sky_p - 0.6, 0.0, 1.0)
	_draw_backdrop(ci, glow)
	_draw_water(ci, glow)
	_draw_far_bank(ci, glow)
	_draw_near_bank(ci, true)
	if state in [S.DRIFT, S.STRIP] or (state == S.TAKE and rig != Rivers.NYMPH):
		_draw_line3(ci, _drift_line3(), true)
	elif state == S.NYMPH or (state == S.TAKE and rig == Rivers.NYMPH):
		_draw_nymph_line(ci)
	elif state == S.FIGHT:
		_draw_fight_line(ci)
	_draw_angler(ci)
	if state in [S.READY, S.BACKCAST, S.FORWARD, S.LAYDOWN, S.PICKUP, S.LANDED, S.RELEASE]:
		_draw_line3(ci, air_pts, false)
	_draw_cast_cues(ci)
	_draw_near_bank(ci, false)
	_draw_air(ci)
	_draw_weather(ci)
	_draw_hud(ci)
	if state == S.LANDED:
		_draw_card(ci)
	if state in [S.ROCK, S.STUDY, S.BOX]:
		_draw_overlay(ci)
	if state == S.KNOT and knot:
		knot.draw(ci, clampf(sky_p, 0.0, 1.0))
	if state == S.REST:
		_draw_rest(ci)
	if state == S.SIT:
		_draw_sit_fade(ci)
	if unfade > 0.0:
		ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.04, unfade))


func _draw_backdrop(ci: CanvasItem, glow: float) -> void:
	var rim := Color(1.0, 0.62, 0.62, 0.3 + 0.5 * glow)
	var par := cam * 0.08
	match env:
		"catskill":
			Paint.hills(ci, 0, W, par + 40.0, 108, 46, 0.008, 2.2, Color(0.30, 0.22, 0.40).lerp(Color(0.50, 0.40, 0.56), glow), H, rim)
			Paint.hills(ci, 0, W, par * 1.6 + 120.0, 124, 30, 0.013, 5.1, Color(0.20, 0.17, 0.28).lerp(Color(0.34, 0.28, 0.40), glow), H, rim)
		"madison":
			var far := Color(0.36, 0.28, 0.48).lerp(Color(0.56, 0.44, 0.62), glow)
			for pk in peaks:
				var x: float = fposmod(pk["x"] - par * 1.2, 46.0 * 40.0) - 60.0
				if x < -80 or x > W + 80:
					continue
				var top := Vector2(x, 128.0 - pk["h"])
				var w: float = pk["w"]
				fan(ci, PackedVector2Array([Vector2(x - w, 170), top, Vector2(x + w, 170)]), far)
				fan(ci, PackedVector2Array([top, Vector2(x + w, 170), Vector2(x + w * 0.4, 170)]), far.darkened(0.15))
				fan(ci, PackedVector2Array([top + Vector2(-w * 0.22, pk["h"] * 0.22), top, top + Vector2(w * 0.25, pk["h"] * 0.25), top + Vector2(0, pk["h"] * 0.14)]), Color(0.95, 0.88, 0.95).lerp(Color(1.0, 0.85, 0.80), glow))
			Paint.hills(ci, 0, W, par * 1.6 + 60.0, 150, 14, 0.012, 3.0, Color(0.26, 0.22, 0.30).lerp(Color(0.42, 0.36, 0.40), glow), H, rim)
		"deschutes":
			var c1 := Color(0.36, 0.22, 0.30).lerp(Color(0.60, 0.40, 0.42), glow)
			var x := 0
			while x < W:
				var y := Paint.hill_y(x + par + 30.0, 120, 40, 0.006, 1.7)
				y = maxf(y, 96.0)  # flat-topped mesas
				ci.draw_rect(Rect2(x, y, 2, H - y), c1)
				if y <= 96.5:
					ci.draw_rect(Rect2(x, y, 2, 1), rim)
				x += 2


func _draw_water(ci: CanvasItem, glow: float) -> void:
	# baked water colors, drawn as textured columns that follow the bends
	var x0 := cam - 260.0
	var x1 := cam + 760.0
	var tw := float(water_tex.get_width())
	var white4 := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var cx := floorf((cam - 300.0) / 8.0) * 8.0
	while cx < cam + 800.0:
		var cx2 := cx + 8.0
		var quadp := PackedVector2Array([P(Vector2(cx, WATER_TOP)), P(Vector2(cx2, WATER_TOP)), P(Vector2(cx2, WATER_BOT)), P(Vector2(cx, WATER_BOT))])
		var u0 := (cx + Reach.PAD) / 2.0 / tw
		var u1 := (cx2 + Reach.PAD) / 2.0 / tw
		ci.draw_primitive(quadp, white4, PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]), water_tex)
		cx = cx2
	_draw_logs(ci, glow)
	# far-bank reflections (strongest on glassy water)
	for t in far_props:
		var tp: Vector2 = t["p"]
		if tp.x < x0 or tp.x > x1 or tp.y < 36.0:
			continue
		var wt := reach.type_at(tp.x)
		var ra := 0.42 if wt == "glassy" else (0.25 if wt == "pool" else 0.12)
		var base := P(Vector2(tp.x, WATER_TOP)) + Vector2(sin(time * 1.3 + tp.x) * 1.0, 0)
		Paint.pine(ci, base.x, base.y, t["h"] * 0.45, Color(0.10, 0.08, 0.20, ra), Color(0, 0, 0, 0), true)

	for s in streaks:
		var p: Vector2 = s["p"]
		if p.x < x0 or p.x > x1:
			continue
		var sp := current_at(p).x
		var l := clampf(sp * 0.4, 1.5, 14.0)
		var wt := reach.type_at(p.x)
		var a := 0.08 + sp / 38.0 * 0.3
		if wt == "glassy":
			a *= 0.5
		ci.draw_line(P(p - Vector2(l, 0)), P(p), Color(0.88, 0.82, 0.96, a))

	# riffle + pocket chop: twinkling specks
	for i in sparkles.size():
		var sp: Vector2 = sparkles[i]
		if sp.x < x0 or sp.x > x1:
			continue
		var twk := Paint.h1(i * 1.7 + floorf(time * 6.0 + i * 0.37))
		if twk > 0.55:
			ci.draw_rect(Rect2(P(sp), Vector2(1 if twk < 0.85 else 2, 1)), Color(1, 0.96, 1, 0.25 + (twk - 0.55)))

	for r in reach.rocks:
		var rp: Vector2 = r["p"]
		if rp.x < x0 or rp.x > x1 or r["hidden"]:
			continue
		var rr: float = r["r"]
		var fast := current_at(rp - Vector2(rr + 2, 0)).x > 25.0
		for k in 3:
			var wx := rr + 4 + k * 6
			for side in [-1.0, 1.0]:
				var w0 := rp + Vector2(wx, side * (rr * 0.6 + k * 1.5))
				ci.draw_line(P(w0), P(w0 + Vector2(4, 0)), Color(0.9, 0.85, 0.95, (0.4 if fast else 0.25) - k * 0.08))
		var c0 := P(rp)
		Paint.ellipse(ci, c0 + Vector2(0, 1), rr * A * 1.4, rr * A * 0.75, Color(0.06, 0.05, 0.10))
		Paint.ellipse(ci, c0 - Vector2(0, 2), rr * A * 1.3, rr * A * 0.65, Color(0.28, 0.24, 0.32))
		Paint.ellipse(ci, c0 - Vector2(1, 3), rr * A * 0.8, rr * A * 0.35, Color(0.55, 0.45, 0.52))
		var pillow := 6 if fast else 3
		for k in pillow:
			var pp := P(rp + Vector2(-rr - 2 - (k % 2), -rr * 0.7 + k * rr * 1.4 / pillow))
			ci.draw_rect(Rect2(pp, Vector2(2, 1)), Color(1, 0.97, 1, 0.55 if fast else 0.4))

	# trout: visible in clear, slow water; hidden in broken water unless chasing
	for f in fish:
		var fp0: Vector2 = f["p"]
		if fp0.x < x0 or fp0.x > x1:
			continue
		var wt := reach.type_at(fp0.x)
		var vis := {"glassy": 1.0, "pool": 0.6, "run": 0.4, "riffle": 0.12, "pocket": 0.12}[wt] as float
		if f["chase"]:
			vis = 1.4
		var a: float = f["alpha"] * vis * (0.2 if f["spook"] <= 0.0 else 0.08)
		if a < 0.02:
			continue
		var fp: Vector2 = fp0 + Vector2(sin(time * 1.7 + f["ph"]) * 1.5, cos(time * 0.9 + f["ph"]) * 0.8)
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
	if state == S.TAKE and take_kind == "dry" and st_t < 0.3:
		Paint.ellipse(ci, P(fly), 3, 2, Color(1, 1, 1, 0.7))


func _draw_logs(ci: CanvasItem, glow: float) -> void:
	for lg in reach.logs:
		var p0: Vector2 = lg["p0"]
		var p1: Vector2 = lg["p1"]
		if maxf(p0.x, p1.x) < cam - 300.0 or minf(p0.x, p1.x) > cam + 800.0:
			continue
		var r: float = lg["r"]
		var bark := Color(0.22, 0.15, 0.13).lerp(Color(0.36, 0.25, 0.20), glow)
		# wake + foam on the downstream side
		for k in 5:
			var q := p0.lerp(p1, 0.2 + k * 0.18)
			if q.y > WATER_TOP and q.y < WATER_BOT:
				ci.draw_line(P(q + Vector2(r + 1, 0)), P(q + Vector2(r + 6 + k % 2 * 3, 0)), Color(0.95, 0.9, 1.0, 0.3))
		var a := P(p0, 1.0)
		var b := P(p1, 0.0)
		ci.draw_line(a + Vector2(0, 2), b + Vector2(0, 2), Color(0.05, 0.04, 0.08, 0.5), r * 2.0)
		ci.draw_line(a, b, bark, r * 2.0)
		ci.draw_line(a - Vector2(0, r * 0.6), b - Vector2(0, r * 0.6), bark.lightened(0.25), 1.0)
		ci.draw_line(a - Vector2(0, r * 0.9), b - Vector2(0, r * 0.9), Color(1.0, 0.7, 0.6, 0.25 + 0.3 * glow), 1.0)
		# root ball on the bank end + a couple of broken branches
		Paint.ellipse(ci, a, r * 2.4, r * 1.8, bark.darkened(0.25))
		var rr := RandomNumberGenerator.new()
		rr.seed = lg["seed"]
		for k in 3:
			var q := a.lerp(b, rr.randf_range(0.3, 0.9))
			ci.draw_line(q, q + Vector2(rr.randf_range(-6, 6), -rr.randf_range(3, 7)), bark, 1.0)
		for k in 4:
			var q := a.lerp(b, rr.randf_range(0.2, 1.0))
			ci.draw_rect(Rect2(q + Vector2(0, r * 0.5), Vector2(2, 1)), Color(1, 0.97, 1, 0.5))


func _snag_check(p: Vector2, depth01: float, delta: float) -> bool:
	if depth01 < 0.5 or reach.log_dist(p) > 4.0:
		return false
	if rng.randf() < delta * 1.1 * depth01:
		_say("SNAGGED ON THE LOG. BROKE OFF. TIE ON ANOTHER (F).", 3.2)
		needs_retie = true
		if synth():
			synth().tick()
		air_pts = _nymph_line3() if rig == Rivers.NYMPH else _drift_line3()
		_settle_to_ready()
		return true
	return false


func _draw_far_bank(ci: CanvasItem, glow: float) -> void:
	var z := BANK_FAR_Z
	var x0 := cam - 300.0
	var x1 := cam + 800.0
	var ground := Color(0.11, 0.10, 0.16).lerp(Color(0.20, 0.17, 0.24), glow)
	if env == "madison":
		ground = Color(0.20, 0.18, 0.18).lerp(Color(0.38, 0.34, 0.30), glow)
	elif env == "deschutes":
		ground = Color(0.24, 0.17, 0.18).lerp(Color(0.44, 0.32, 0.28), glow)
	fill_band(ci, x0, x1, -30, z, WATER_TOP, z, ground)
	fill_band(ci, x0, x1, WATER_TOP, z, WATER_TOP, 0.0, Color(0.16, 0.12, 0.18))
	edge_line(ci, x0, x1, WATER_TOP, z, Color(0.55, 0.42, 0.45, 0.6))
	if env == "deschutes":
		# basalt rimrock wall
		var cz := 70.0
		var wall := Color(0.20, 0.13, 0.17).lerp(Color(0.36, 0.22, 0.24), glow)
		fill_band(ci, x0, x1, -28, cz, -28, z, wall)
		var cx := floorf(x0 / 7.0) * 7.0
		while cx < x1:
			var hh := cz - 6.0 + Paint.h1(cx) * 6.0
			ci.draw_line(P(Vector2(cx, -28), z + 3), P(Vector2(cx, -28), hh), wall.darkened(0.3))
			ci.draw_line(P(Vector2(cx, -28), hh), P(Vector2(cx + 7, -28), cz - 6.0 + Paint.h1(cx + 7) * 6.0), Color(1.0, 0.62, 0.55, 0.35 + 0.4 * glow))
			cx += 7.0
		# talus slope
		fill_band(ci, x0, x1, -28, z, -6, z, wall.lightened(0.08))
	var rim := Color(1.0, 0.62, 0.6, 0.18 + 0.2 * glow)
	for t in far_props:
		var tp: Vector2 = t["p"]
		if tp.x < x0 or tp.x > x1:
			continue
		var base := P(tp, z)
		if not on_screen(base, 50.0):
			continue
		var depthk := clampf((tp.y + 26.0) / 84.0, 0.0, 1.0)
		_draw_prop(ci, t["k"], base, t["h"], depthk, rim, glow)


func _draw_prop(ci: CanvasItem, kind: String, b: Vector2, h: float, depthk: float, rim: Color, glow: float) -> void:
	match kind:
		"pine":
			var col := Color(0.20, 0.15, 0.30).lerp(Color(0.08, 0.06, 0.14), depthk)
			Paint.pine(ci, b.x, b.y, h, col, rim if depthk > 0.4 else Color(0, 0, 0, 0))
		"hard", "cotton", "alder":
			var col := Color(0.17, 0.15, 0.22).lerp(Color(0.08, 0.08, 0.11), depthk)
			if kind == "cotton":
				col = Color(0.28, 0.26, 0.24).lerp(Color(0.46, 0.40, 0.32), glow * 0.6)
			elif kind == "alder":
				col = Color(0.18, 0.20, 0.16).lerp(Color(0.30, 0.32, 0.22), glow * 0.6)
			ci.draw_rect(Rect2(b.x - 1, b.y - h * 0.45, 2, h * 0.45), Color(0.10, 0.08, 0.10))
			Paint.ellipse(ci, b - Vector2(0, h * 0.62), h * 0.32, h * 0.30, col)
			Paint.ellipse(ci, b - Vector2(-h * 0.08, h * 0.75), h * 0.2, h * 0.17, col.lightened(0.08))
			ci.draw_rect(Rect2(b.x + h * 0.26, b.y - h * 0.72, 1, 3), rim)
		"willow":
			var col := Color(0.24, 0.26, 0.22).lerp(Color(0.40, 0.42, 0.30), glow * 0.7)
			for k in 3:
				Paint.ellipse(ci, b + Vector2(-4 + k * 4, -h * (0.4 + 0.12 * k)), h * 0.35, h * 0.4, col.darkened(0.1 * k))
			ci.draw_rect(Rect2(b.x + 3, b.y - h, 1, 2), rim)
		"sage":
			var col := Color(0.38, 0.40, 0.34).lerp(Color(0.56, 0.56, 0.44), glow * 0.6)
			Paint.ellipse(ci, b - Vector2(0, h * 0.4), h * 0.9, h * 0.5, col)
		"juniper":
			ci.draw_rect(Rect2(b.x, b.y - 2, 1, 2), Color(0.12, 0.08, 0.08))
			Paint.ellipse(ci, b - Vector2(0, h * 0.55), h * 0.38, h * 0.45, Color(0.14, 0.18, 0.16))
		"bush":
			Paint.ellipse(ci, b + Vector2(0, 1), h * 1.3, h * 0.5, Color(0.05, 0.07, 0.07, 0.5))
			Paint.ellipse(ci, b - Vector2(0, h * 0.5), h, h * 0.7, Color(0.14, 0.20, 0.16))
			Paint.ellipse(ci, b - Vector2(-2, h * 0.75), h * 0.6, h * 0.4, Color(0.22, 0.30, 0.20))
			ci.draw_rect(Rect2(b + Vector2(h * 0.5, -h), Vector2(1, 2)), Color(1.0, 0.65, 0.6, 0.7))
		"sign":
			ci.draw_rect(Rect2(b.x - 1, b.y - 12, 2, 12), Color(0.30, 0.20, 0.14))
			var nm: String = spot["name"]
			var w := PixelFont.width(nm) + 8
			ci.draw_rect(Rect2(b.x - w / 2.0, b.y - 22, w, 11), Color(0.32, 0.22, 0.14))
			ci.draw_rect(Rect2(b.x - w / 2.0 + 1, b.y - 21, w - 2, 9), Color(0.85, 0.75, 0.55), false, 1.0)
			PixelFont.draw(ci, Vector2(b.x - w / 2.0 + 4, b.y - 19), nm, Color(0.95, 0.88, 0.7), 1, false)


func _draw_near_bank(ci: CanvasItem, behind: bool) -> void:
	var z := BANK_NEAR_Z
	var adepth := angler.x + angler.y
	var x0 := cam - 300.0
	var x1 := cam + 800.0
	if behind:
		var top := Color(0.26, 0.31, 0.23)
		var bot := Color(0.12, 0.15, 0.14)
		if env == "madison":
			top = Color(0.34, 0.34, 0.26)
			bot = Color(0.18, 0.18, 0.15)
		elif env == "deschutes":
			top = Color(0.42, 0.36, 0.24)
			bot = Color(0.22, 0.18, 0.14)
		var y := WATER_BOT
		while y < 560.0:
			var k := clampf((y - WATER_BOT) / 200.0, 0.0, 1.0)
			fill_band(ci, x0, x1, y, z, y + 24.0, z, top.lerp(bot, k), 16.0)
			y += 24.0
		edge_line(ci, x0, x1, WATER_BOT, z, Color(0.34, 0.27, 0.28), 2.0)
		# a little rock with the morning espresso, near where you started
		var cup := P(Vector2(start_x + 20, 226), z)
		Paint.ellipse(ci, cup + Vector2(0, 2), 8, 4, Color(0.38, 0.34, 0.40))
		ci.draw_rect(Rect2(cup + Vector2(-2, -5), Vector2(4, 4)), Color(0.92, 0.88, 0.80))
	var tuft_col := Color(0.42, 0.52, 0.32, 0.85)
	if env == "deschutes":
		tuft_col = Color(0.70, 0.60, 0.36, 0.85)
	elif env == "madison":
		tuft_col = Color(0.55, 0.56, 0.38, 0.85)
	var rim := Color(1.0, 0.62, 0.6, 0.5)
	for t in near_props:
		var tp: Vector2 = t["p"]
		if tp.x < x0 or tp.x > x1:
			continue
		if (tp.x + tp.y < adepth) != behind:
			continue
		var b := P(tp, z)
		if not on_screen(b, 30.0):
			continue
		if t["k"] == "tuft":
			var sway := 1.0 if sin(time * 1.2 + tp.x * 0.05) > 0.7 else 0.0
			ci.draw_line(b, b + Vector2(sway, -t["h"]), tuft_col)
		else:
			_draw_prop(ci, t["k"], b, t["h"], 0.5, rim, 0.6)


func _draw_angler(ci: CanvasItem) -> void:
	var f := P(angler, BANK_NEAR_Z)
	var lean := (elev - E_READY) * 1.2
	var bx := f.x + roundf(-lean)
	var step := 0.0
	if walking and state in [S.READY, S.PICKUP]:
		step = 1.0 if fmod(walk_t * 6.0, 2.0) < 1.0 else -1.0
	var rim := Color(1.0, 0.72, 0.65)
	Paint.ellipse(ci, f + Vector2(0, 1), 6, 2, Color(0.05, 0.06, 0.06, 0.5))
	ci.draw_rect(Rect2(f.x - 3 + step, f.y - 8, 3, 8), Color(0.30, 0.36, 0.32))
	ci.draw_rect(Rect2(f.x - step, f.y - 8, 3, 8), Color(0.27, 0.33, 0.30))
	ci.draw_rect(Rect2(bx - 4, f.y - 16 - absf(step) * 0.0, 8, 8), Color(0.42, 0.42, 0.24))
	ci.draw_rect(Rect2(bx - 3, f.y - 14, 6, 4), Color(0.32, 0.32, 0.18))
	ci.draw_rect(Rect2(bx + 3, f.y - 16, 1, 8), rim)
	ci.draw_rect(Rect2(bx - 2, f.y - 20, 4, 4), Color(0.30, 0.20, 0.16))
	if hat_id == "none":
		ci.draw_rect(Rect2(bx - 2, f.y - 21, 4, 2), Color(0.25, 0.18, 0.14))
	else:
		Kit.draw_hat(ci, Vector2(bx, f.y - 20), 0.55, hat_id, 1.0, 0.9, Color(0, 0, 0, 0), true)
		ci.draw_rect(Rect2(bx + 1, f.y - 22, 1, 1), rim)
	var hs := P3(hand3)
	ci.draw_line(Vector2(bx + 3, f.y - 15), hs, Color(0.42, 0.42, 0.24))
	var bend := 0.0
	if state == S.FIGHT:
		bend = clampf(fight.get("tension", 0.0), 0.0, 1.2)
	elif state == S.BACKCAST:
		bend = smoothstep(0.6, 1.0, cast_t) * 0.5
	elif state == S.FORWARD:
		bend = (1.0 - smoothstep(0.0, 0.5, st_t / FWD_TIME)) * 0.6
	elif flash_t > 0.0:
		bend = 0.6
	var ts := P3(tip3)
	var mid := hs.lerp(ts, 0.5) + (ts - hs).orthogonal().normalized() * bend * 4.0
	ci.draw_line(hs, mid, Color(0.28, 0.18, 0.12))
	ci.draw_line(mid, ts, Color(0.40, 0.28, 0.20))
	ci.draw_rect(Rect2(hs - Vector2(1, 0), Vector2(2, 2)), Color(0.15, 0.12, 0.12))


func _draw_line3(ci: CanvasItem, line: PackedVector3Array, on_water: bool) -> void:
	if line.size() != N + 1:
		return
	var line_c := Color(0.96, 0.90, 0.66)
	if flash_t > 0.0:
		line_c = Color(1, 1, 1)
	var shadow := Color(0.02, 0.02, 0.08, 0.22)
	for i in N:
		var a := line[i]
		var b := line[i + 1]
		if a.z > 0.8 and a.y > WATER_TOP and a.y < WATER_BOT:
			ci.draw_line(P(Vector2(a.x, a.y)), P(Vector2(b.x, b.y)), shadow)
	for i in N:
		var c := line_c
		if i >= N - 3:
			c.a = 0.5
		ci.draw_line(P3(line[i]), P3(line[i + 1]), c)
	var fp := P3(line[N])
	if on_water and rig == Rivers.DRY and state == S.DRIFT:
		if drag_level > 0.3:
			var back := (pts[N - 1] - fly).normalized()
			var side := back.orthogonal()
			for k in 3:
				var o := back * (3.0 + k * 3.0)
				ci.draw_rect(Rect2(P(fly + o + side * (2 + k * 2)), Vector2.ONE), Color(1, 1, 1, 0.5 - k * 0.12))
				ci.draw_rect(Rect2(P(fly + o - side * (2 + k * 2)), Vector2.ONE), Color(1, 1, 1, 0.5 - k * 0.12))
		ci.draw_rect(Rect2(fp - Vector2(1, 1), Vector2(3, 2)), Color(0.35, 0.25, 0.18))
		ci.draw_rect(Rect2(fp + Vector2(0, -2), Vector2(1, 2)), Color(1, 1, 1))
	elif on_water and rig == Rivers.STREAMER:
		var a := 1.0 - fly_depth * 0.6
		var wig := 1.0 if sin(time * 14.0) > 0.0 else 0.0
		ci.draw_rect(Rect2(fp - Vector2(1, 1), Vector2(3, 2)), Color(0.20, 0.24, 0.14, a))
		ci.draw_rect(Rect2(fp + Vector2(2, -wig), Vector2(2, 1)), Color(0.10, 0.10, 0.08, a))
	elif not on_water:
		ci.draw_rect(Rect2(fp, Vector2(2, 1)), Color(1, 1, 1, 0.8))


func _draw_nymph_line(ci: CanvasItem) -> void:
	var entry := nym + (hand2 - nym).normalized() * (4.0 + 6.0 * nym_depth)
	var slack := gap < 2.0
	var a := P3(tip3)
	var prev := a
	var sighter := Color(1.0, 0.55, 0.25) if twitch_t <= 0.0 else Color(1.0, 0.95, 0.4)
	for i in range(1, 13):
		var k := i / 12.0
		var xy := rod_tip.lerp(entry, k)
		var z := lerpf(tip3.z, 0.0, k)
		if slack:
			z -= sin(k * PI) * 4.0 * clampf(2.0 - gap, 0.0, 4.0) / 4.0
			xy.x += sin(k * PI) * clampf(2.0 - gap, 0.0, 8.0)
		var p := P(xy, maxf(0.0, z))
		if twitch_t > 0.0 and k > 0.6:
			p += Vector2(0, -1 if int(twitch_t * 40.0) % 2 == 0 else 0)
		var col := sighter if k > 0.62 else Color(0.96, 0.90, 0.66, 0.9)
		ci.draw_line(prev, p, col)
		prev = p
	# tippet down to the flies (fainter the deeper they go)
	var e := P(entry)
	var n := P(nym)
	var dc := Color(0.9, 0.9, 1.0, 0.35 * (1.0 - nym_depth * 0.6))
	for i in 4:
		var k0 := i / 4.0
		var k1 := (i + 0.5) / 4.0
		ci.draw_line(e.lerp(n, k0), e.lerp(n, k1), dc)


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
		if state == S.READY:
			var wt := reach.type_at(target.x)
			var s: float = Rivers.SUIT[wt][rig]
			var qc := Color(0.6, 0.9, 0.7) if s >= 0.8 else (Color(0.95, 0.85, 0.6) if s >= 0.5 else Color(0.75, 0.65, 0.7))
			PixelFont.draw(ci, tp + Vector2(7, -3), Rivers.WATER[wt]["name"], Color(qc.r, qc.g, qc.b, 0.85))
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
	PixelFont.draw(ci, Vector2(W - 44, 14), "TROUT %d" % catch_count, cream)
	PixelFont.draw(ci, Vector2(8, 6), spot["name"], cream)
	var cf := Bugs.fly(fly_id)
	PixelFont.draw(ci, Vector2(8, 38), "ON: %s #%d" % [cf["name"], cf["hook"]], Color(0.9, 0.85, 0.8, 0.8))
	# rig selector
	for i in 3:
		var on := i == rig
		var c: Color = RIG_COL[i]
		c.a = 1.0 if on else 0.55
		var lbl := ("> " if on else "  ") + "%d %s" % [i + 1, Rivers.METHOD_NAMES[i]]
		PixelFont.draw(ci, Vector2(4, 15 + i * 7), lbl, c, 1, true)

	if msg_t < 0.0:
		var a := clampf(-msg_t, 0.0, 1.0)
		PixelFont.draw_centered(ci, W / 2.0 + 30, 30, msg, Color(1, 0.94, 0.86, a))

	var r := Rect2(W - 78, H - 14, 60, 3)
	if state == S.DRIFT or (state == S.TAKE and rig == Rivers.DRY):
		PixelFont.draw(ci, Vector2(r.position.x - 26, r.position.y - 1), "DRIFT", cream)
		ci.draw_rect(r, Color(0.1, 0.08, 0.14, 0.8))
		var col := Color(0.6, 0.88, 0.72).lerp(Color(0.98, 0.48, 0.45), drag_level)
		ci.draw_rect(Rect2(r.position, Vector2(maxf(2.0, r.size.x * drag_level), r.size.y)), col)
		var word := "NATURAL" if drag_level < 0.2 else ("SOME DRAG" if drag_level < 0.35 else "DRAGGING")
		PixelFont.draw(ci, Vector2(r.position.x, r.position.y - 8), word, Color(col.r, col.g, col.b, 0.9))
	elif state == S.STRIP or (state == S.TAKE and rig == Rivers.STREAMER):
		PixelFont.draw(ci, Vector2(r.position.x - 34, r.position.y - 1), "STRIPS", cream)
		ci.draw_rect(r, Color(0.1, 0.08, 0.14, 0.8))
		for t in strips:
			var k: float = clampf((time - t) / 3.0, 0.0, 1.0)
			ci.draw_rect(Rect2(r.end.x - k * r.size.x - 1, r.position.y - 1, 2, 5), Color(0.95, 0.6, 0.5, 1.0 - k * 0.7))
		var since := time - last_strip
		PixelFont.draw(ci, Vector2(r.position.x, r.position.y - 8), "PAUSE..." if since > 0.25 and since < 1.2 else "", Color(0.95, 0.85, 0.7, 0.8))
	elif state == S.NYMPH or (state == S.TAKE and rig == Rivers.NYMPH):
		PixelFont.draw(ci, Vector2(r.position.x - 38, r.position.y - 1), "CONTACT", cream)
		ci.draw_rect(r, Color(0.1, 0.08, 0.14, 0.8))
		var gx := func(g: float) -> float: return r.position.x + clampf((g + 10.0) / 40.0, 0.0, 1.0) * r.size.x
		ci.draw_rect(Rect2(gx.call(2.0), r.position.y, gx.call(16.0) - gx.call(2.0), r.size.y), Color(0.35, 0.6, 0.45, 0.8))
		ci.draw_rect(Rect2(gx.call(gap) - 1, r.position.y - 2, 2, 7), cream)
		var word := "SLACK" if gap < 2.0 else ("DRAGGING" if gap > 16.0 else "IN TOUCH")
		PixelFont.draw(ci, Vector2(r.position.x, r.position.y - 8), word, cream)
	elif state == S.FIGHT:
		var fr := Rect2(W - 16, 80, 4, 100)
		var t: float = fight["tension"]
		ci.draw_rect(fr, Color(0.1, 0.08, 0.14, 0.85))
		ci.draw_rect(Rect2(fr.position.x, fr.position.y, 4, fr.size.y * 0.15), Color(0.55, 0.2, 0.2, 0.6))
		var fh := clampf(t / 1.15, 0.0, 1.0) * fr.size.y
		var col := Color(0.6, 0.88, 0.72) if t < 0.85 else Color(0.98, 0.48, 0.45)
		ci.draw_rect(Rect2(fr.position.x, fr.end.y - fh, 4, fh), col)
		PixelFont.draw(ci, Vector2(fr.position.x - 6, fr.end.y + 4), "LINE", cream)

	if show_hints:
		var h := ""
		match state:
			S.READY: h = "A/D WALK  MOUSE/WSQE AIM  SPACE CAST  R ROCK  B BUGS  F FLY BOX  K TIPPET  T TAKE A BREAK  ESC MAP"
			S.BACKCAST: h = "LET IT UNROLL BEHIND YOU... LET GO AS IT STRAIGHTENS"
			S.DRIFT: h = "A/D MEND UP / DOWNSTREAM   SPACE PICK UP AND RECAST"
			S.STRIP: h = "TAP SPACE TO STRIP, THEN PAUSE   A/D MEND   HOLD SPACE RECAST"
			S.NYMPH: h = "A/D LEAD THE FLIES WITH THE ROD TIP   SPACE SET OR RECAST"
			S.FIGHT: h = "HOLD SPACE REEL   LET GO WHEN IT RUNS"
		if h != "":
			PixelFont.draw(ci, Vector2(8, H - 10), h, Color(1, 1, 1, 0.5))


func _draw_card(ci: CanvasItem) -> void:
	var r := Rect2(100, 52, 280, 150)
	panel(ci, r, 0.9)
	var sp: Dictionary = Rivers.SPECIES[caught["species"]]
	PixelFont.draw_centered(ci, W / 2.0, r.position.y + 10, sp["name"], Color(1.0, 0.9, 0.78), 2)
	_draw_trout(ci, Vector2(W / 2.0, r.position.y + 58), 84, sp, caught["seed"], 2)
	PixelFont.draw_centered(ci, W / 2.0, r.position.y + 98, "%d INCHES   %s" % [caught["inches"], caught["method"]], Color(0.95, 0.85, 0.85))
	PixelFont.draw_centered(ci, W / 2.0, r.position.y + 108, "%s, %s" % [caught["spot"], caught["river"]], Color(0.8, 0.75, 0.8))
	if st_t > 1.4:
		var cl: String = Thoughts.CATCH[int(caught["seed"]) % Thoughts.CATCH.size()]
		PixelFont.draw_centered(ci, W / 2.0, r.position.y + 122, cl, Color(1.0, 0.94, 0.86, clampf(st_t - 1.4, 0.0, 1.0)), 1, false)
	if st_t > 0.6:
		PixelFont.draw_centered(ci, W / 2.0, r.position.y + 136, "SPACE - LET IT GO", Color(0.6, 0.9, 0.72))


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
				continue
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
				col = col.darkened(0.25)
			if absf(v) > 0.85:
				col = col.darkened(0.2)
			ci.draw_rect(Rect2(x0 + x * s, c.y + y * s, s, s), col)
	var spot_c: Color = sp["spot"]
	if spot_c.a > 0.0:
		for i in 46:
			var u := r.randf_range(0.12, 0.92)
			var v := r.randf_range(-0.9, 0.35)
			var hb := Hh * pow(sin(PI * clampf(u / 0.84 * 0.92 + 0.06, 0.0, 1.0)), 0.6)
			if u > 0.84:
				hb = Hh * 0.4
			var spc := spot_c
			var spot2: Color = sp["spot2"]
			if spot2.a > 0.0 and r.randf() < 0.3:
				spc = spot2
			ci.draw_rect(Rect2(x0 + floorf(u * L) * s, c.y + floorf(v * hb) * s, s, s), spc)
	ci.draw_rect(Rect2(x0 + floorf(0.07 * L) * s, c.y - floorf(Hh * 0.25) * s, s, s), Color(0.05, 0.04, 0.04))
	ci.draw_rect(Rect2(x0, c.y + s, 3 * s, s), (sp["back"] as Color).darkened(0.3))
	for k in 4:
		ci.draw_rect(Rect2(x0 + floorf((0.40 + k * 0.03) * L) * s, c.y - (Hh + 1 + k % 2) * s, s, s), (sp["back"] as Color).darkened(0.1))
		ci.draw_rect(Rect2(x0 + floorf((0.50 + k * 0.03) * L) * s, c.y + (Hh + k % 2) * s, s, s), (sp["belly"] as Color).darkened(0.15))


# ================================================================ hatches
func _hatch() -> Dictionary:
	for h in hatches:
		var k := smoothstep(h["t0"], h["t0"] + 40.0, time) * (1.0 - smoothstep(h["t1"] - 40.0, h["t1"], time))
		if k > 0.01:
			return {"bug": h["bug"], "k": k}
	return {"bug": "", "k": 0.0}


## Nymphs get active and drift before (and during) their hatch.
func _prehatch() -> Dictionary:
	for h in hatches:
		var k := smoothstep(h["t0"] - 70.0, h["t0"], time) * (1.0 - smoothstep(h["t1"] - 30.0, h["t1"], time))
		if k > 0.01:
			return {"bug": h["bug"], "k": k}
	return {"bug": "", "k": 0.0}


func _food_at(x: float) -> Dictionary:
	var wt := reach.type_at(x)
	var out := {}
	for b in food_base:
		out[b] = float(food_base[b]) * float(Bugs.HABITAT[Bugs.BUGS[b]["order"]][wt])
	var ph := _prehatch()
	if ph["k"] > 0.0:
		out[ph["bug"]] = float(out.get(ph["bug"], 0.5)) * (1.0 + 4.0 * ph["k"]) + 2.0 * ph["k"]
	return out


func _fly_mult(at: Vector2) -> float:
	var m := _fly_mult_base(at)
	if tied.has(fly_id):
		var q: float = tied[fly_id]["q"]
		m *= (1.0 + 0.3 * q) if tied_ok.get(fly_id, false) else (0.92 + 0.1 * q)
	return m * (1.0 - 0.4 * rain_k)


func _fly_mult_base(at: Vector2) -> float:
	var f := Bugs.fly(fly_id)
	if f["method"] == Rivers.DRY:
		var h := _hatch()
		var base := 0.75 if f.get("attractor", false) and reach.type_at(at.x) in ["riffle", "pocket", "run"] else 0.5
		if h["k"] < 0.05:
			return base
		return lerpf(base, Bugs.score(f, h["bug"]), h["k"])
	return Bugs.score_food(f, _food_at(at.x))


# ======================================================== bugs in the air
func _update_air(delta: float) -> void:
	var h := _hatch()
	var want := 4 + int(34.0 * h["k"])
	while air_bugs.size() < want:
		var id: String = h["bug"] if h["k"] > 0.05 and rng.randf() < 0.85 else "midge"
		var p := Vector2(cam + rng.randf_range(-100, 650), rng.randf_range(WATER_TOP + 4, WATER_BOT - 4))
		air_bugs.append({"p": p, "z": rng.randf_range(0.0, 6.0), "id": id, "ph": rng.randf() * TAU, "life": rng.randf_range(4.0, 10.0)})
	for b in air_bugs:
		var order: String = Bugs.BUGS[b["id"]]["order"]
		var p: Vector2 = b["p"]
		b["life"] -= delta
		match order:
			"mayfly":
				p += current_at(p) * delta * 0.4
				b["z"] += delta * 3.0
				p.y += sin(time * 2.0 + b["ph"]) * delta * 4.0
			"caddis":
				p += Vector2(sin(time * 9.0 + b["ph"]), cos(time * 7.0 + b["ph"] * 2.0)) * delta * 40.0
				b["z"] = 3.0 + absf(sin(time * 5.0 + b["ph"])) * 10.0
			"stone":
				p += Vector2(cos(b["ph"]), sin(b["ph"])) * delta * 12.0
				b["z"] = 8.0 + sin(time * 1.5 + b["ph"]) * 4.0
			_:
				p += Vector2(sin(time * 13.0 + b["ph"]), cos(time * 11.0 + b["ph"])) * delta * 10.0
				b["z"] = 4.0 + sin(time * 3.0 + b["ph"]) * 2.0
		b["p"] = p
	air_bugs = air_bugs.filter(func(b): return b["life"] > 0.0 and b["z"] < 40.0)


func _draw_air(ci: CanvasItem) -> void:
	for b in air_bugs:
		var sp := P(b["p"], b["z"])
		if not on_screen(sp, 4.0):
			continue
		var bug: Dictionary = Bugs.BUGS[b["id"]]
		var flap := int(time * 14.0 + b["ph"] * 3.0) % 2
		if bug["order"] == "midge":
			ci.draw_rect(Rect2(sp, Vector2.ONE), Color(0.15, 0.12, 0.15, 0.8))
		else:
			Bugs.draw_tiny(ci, b["id"], sp, flap, 1.0 if sin(b["ph"]) > 0.0 else -1.0)
	# swallows work the hatch
	var hk: float = _hatch()["k"]
	if hk > 0.3:
		for i in 3:
			var x := W * 0.55 + cos(time * 0.6 + i * 2.1) * 170.0
			var y := 125.0 + sin(time * 1.1 + i * 1.3) * 45.0 + absf(sin(time * 0.9 + i)) * 20.0
			var fl := 1.0 if int(time * 8.0 + i) % 2 == 0 else -1.0
			var c := Color(0.08, 0.06, 0.12, clampf((hk - 0.3) * 3.0, 0.0, 0.9))
			ci.draw_line(Vector2(x - 4, y - 2 * fl), Vector2(x, y), c)
			ci.draw_line(Vector2(x, y), Vector2(x + 4, y - 2 * fl), c)


# ============================================= rock flip / bug study / fly box
func _box_list(side: int) -> Array:
	var out: Array = []
	for f in Bugs.FLIES:
		if (side == 0 and f["method"] == Rivers.DRY) or (side == 1 and f["method"] != Rivers.DRY):
			out.append(f)
	return out


func _open_overlay(st: int) -> void:
	ov_t = 0.0
	box_side = 0 if rig == Rivers.DRY else 1
	if st == S.ROCK:
		box_side = 1
		rock_water = reach.type_at(angler.x)
		rock_food = _food_at(angler.x)
		rock_bugs.clear()
		var keys: Array = rock_food.keys()
		var tot := 0.0
		for k in keys:
			tot += float(rock_food[k])
		var n := rng.randi_range(6, 9)
		var cells: Array = []
		for cy in 3:
			for cx in 3:
				cells.append(Vector2(-56 + cx * 56, -34 + cy * 34))
		cells.shuffle()
		for i in n:
			var r := rng.randf() * tot
			var pick: String = keys[0]
			for k in keys:
				r -= float(rock_food[k])
				if r <= 0.0:
					pick = k
					break
			rock_bugs.append({"id": pick, "p": (cells[i] as Vector2) + Vector2(rng.randf_range(-8, 8), rng.randf_range(-5, 5)),
				"d": 1.0 if rng.randf() < 0.5 else -1.0, "v": rng.randf_range(2.0, 6.0), "ph": rng.randf() * TAU,
				"cased": rng.randf() < 0.4})
		drips.clear()
		if synth():
			synth().splash(0.2)
	elif st == S.STUDY:
		box_side = 0
		var h := _hatch()
		air_close.clear()
		var n := 1 + int(round(h["k"] * 9.0))
		for i in n:
			var id: String = h["bug"] if h["k"] > 0.05 and i > 0 else "midge"
			air_close.append({"id": id, "p": Vector2(rng.randf_range(-70, 70), rng.randf_range(-60, 60)), "ph": rng.randf() * TAU,
				"v": Vector2(rng.randf_range(-12, 12), rng.randf_range(-14, -4))})
	var lst := _box_list(box_side)
	box_cur = 0
	for i in lst.size():
		if lst[i]["id"] == fly_id:
			box_cur = i
	_set_state(st)


func _slot_rect(i: int) -> Rect2:
	var col := i % 4
	var row := i / 4
	return Rect2(272 + col * 48, 72 + row * 42, 44, 39)


func _st_overlay(delta: float) -> void:
	ov_t += delta
	var lst := _box_list(box_side)
	if Input.is_action_just_pressed("rig_next") or Input.is_action_just_pressed("aim_up_stream") or Input.is_action_just_pressed("aim_down_stream"):
		box_side = 1 - box_side
		box_cur = 0
		lst = _box_list(box_side)
	if Input.is_action_just_pressed("left"):
		box_cur = maxi(0, box_cur - 1)
	elif Input.is_action_just_pressed("right"):
		box_cur = mini(lst.size() - 1, box_cur + 1)
	elif Input.is_action_just_pressed("up"):
		box_cur = maxi(0, box_cur - 4) if box_cur >= 4 else box_cur
	elif Input.is_action_just_pressed("down"):
		box_cur = mini(lst.size() - 1, box_cur + 4) if box_cur + 4 < lst.size() else box_cur
	var mp := get_global_mouse_position()
	var hovered := -1
	for i in lst.size():
		if _slot_rect(i).has_point(mp):
			hovered = i
	if hovered >= 0 and mouse_aim:
		box_cur = hovered
	for t in 2:
		if Rect2(266 + t * 98, 52, 96, 14).has_point(mp) and Input.is_action_just_pressed("act"):
			box_side = t
			box_cur = 0
			return
	# rock critters crawl, water drips off the rock
	for b in rock_bugs:
		var bp: Vector2 = b["p"]
		bp.x += b["d"] * b["v"] * 0.4 * delta * (0.5 + 0.5 * sin(time * 2.0 + b["ph"]))
		bp.y += sin(time * 1.3 + b["ph"]) * delta * 1.5
		if absf(bp.x) > 66.0:
			b["d"] = -b["d"]
		b["p"] = bp
	for b in air_close:
		var ap: Vector2 = b["p"]
		ap += (b["v"] as Vector2) * delta + Vector2(sin(time * 3.0 + b["ph"]), cos(time * 2.0 + b["ph"])) * delta * 8.0
		if ap.length() > 82.0:
			ap = Vector2(randf_range(-60, 60), 70)
		b["p"] = ap
	if state == S.ROCK and rng.randf() < delta * 4.0:
		drips.append({"x": rng.randf_range(-70, 70), "t": 0.0})
	for d in drips:
		d["t"] += delta
	drips = drips.filter(func(d): return d["t"] < 0.8)

	if Input.is_action_just_pressed("act") and ov_t > 0.25 and box_cur < lst.size():
		if hovered >= 0 or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_tie_on(lst[box_cur])
			return
	if (Input.is_action_just_pressed("back") or Input.is_action_just_pressed("flip") or Input.is_action_just_pressed("study")
			or Input.is_action_just_pressed("flybox")) and ov_t > 0.15:
		_set_state(S.READY)


## Picking a fly in the box opens the knot close-up; the fly is on once it's tied.
func _tie_on(f: Dictionary, instant := false) -> void:
	var prev_state := state
	var line := "TIED ON A %s #%d." % [f["name"], f["hook"]]
	if prev_state == S.ROCK and f["method"] != Rivers.DRY:
		line += "  " + Bugs.verdict(Bugs.score_food(f, _rock_counts()))
	elif prev_state == S.STUDY and f["method"] == Rivers.DRY:
		var h := _hatch()
		if h["k"] > 0.15:
			line += "  " + Bugs.verdict(Bugs.score(f, h["bug"]))
		else:
			line += "  NOT MUCH IN THE AIR YET."
	if instant:
		_finish_tie(f, line, 0.75)
		return
	pending_fly = f
	pending_line = line
	knot = KnotGame.new("loop" if int(f["method"]) == Rivers.STREAMER else "clinch", f["id"], calm)
	_set_state(S.KNOT)


func _finish_tie(f: Dictionary, line: String, q: float) -> void:
	fly_id = f["id"]
	rig = int(f["method"])
	last_fly[rig] = fly_id
	knot_q[rig] = q
	needs_retie = false
	tippet_in = maxf(6.0, tippet_in - 2.5)
	if tippet_in < 18.0:
		line += "  TIPPET'S GETTING SHORT (K)."
	_say(line, 3.4)
	if synth():
		synth().tick()
	air_pts = _ready_line()
	_set_state(S.READY)


func _st_knot(delta: float) -> void:
	_aim_rod(target - hand2, E_READY, delta, 3.0)
	var res := knot.update(delta, get_global_mouse_position(), mouse_aim, synth())
	if res == "":
		return
	if res == "cancel":
		knot = null
		if pending_fly.is_empty():
			_set_state(S.READY)
		else:
			_open_overlay(S.BOX)
		return
	var q := knot.quality
	var kname := knot.knot_name()
	knot = null
	if pending_fly.is_empty():
		tippet_q = q
		tippet_in = 30.0
		_say("FRESH TIPPET. %s, %d%%." % [kname, int(round(q * 100.0))], 3.0)
		_set_state(S.READY)
	else:
		_finish_tie(pending_fly, pending_line + ("" if res == "quick" else "  KNOT %d%%." % int(round(q * 100.0))), q)
		pending_fly = {}


## How hard a fish can pull before something gives: the knots matter.
func _knot_limit() -> float:
	var short := clampf((tippet_in - 8.0) / 12.0, 0.0, 1.0)
	return lerpf(0.86, 1.05, knot_q[rig]) * lerpf(0.93, 1.02, tippet_q) * lerpf(0.94, 1.0, short)


func _rock_counts() -> Dictionary:
	var out := {}
	for b in rock_bugs:
		out[b["id"]] = int(out.get(b["id"], 0)) + 1
	return out


func _draw_overlay(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.02, 0.06, 0.78))
	var k := Paint.ease_out(ov_t / 0.45)
	if state == S.ROCK:
		_draw_rock(ci, k)
	elif state == S.STUDY:
		_draw_air_close(ci, k)
	_draw_flybox(ci, k)
	PixelFont.draw_centered(ci, W / 2.0, H - 10, "ARROWS / MOUSE PICK   SPACE TIE ON   TAB OTHER SIDE   ESC PUT IT AWAY", Color(1, 1, 1, 0.5))


func _draw_rock(ci: CanvasItem, k: float) -> void:
	var c := Vector2(128, 132)
	PixelFont.draw_centered(ci, c.x, 18, "UNDER A ROCK FROM THE " + Rivers.WATER[rock_water]["name"], Color(1, 0.92, 0.82))
	# the rock, flipping over (vertical squash)
	var rt := Bugs.tex("rock_under")
	ci.draw_set_transform(c, 0.0, Vector2(1, maxf(0.08, k)))
	ci.draw_texture(rt, -(rt.get_size() / 2.0).floor())
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if k > 0.9:
		for b in rock_bugs:
			Bugs.draw_nymph(ci, b["id"], c + (b["p"] as Vector2), 1, time * (0.5 + b["v"] * 0.15) + b["ph"], b["d"], b["cased"])
	for d in drips:
		var y: float = c.y + 70.0 * k + d["t"] * 120.0
		ci.draw_rect(Rect2(c.x + d["x"] * 0.6, y, 1, 2), Color(0.7, 0.75, 0.95, 0.7 * (1.0 - d["t"] / 0.8)))


func _draw_air_close(ci: CanvasItem, k: float) -> void:
	var c := Vector2(128, 128)
	var r := 92.0 * k
	PixelFont.draw_centered(ci, c.x, 18, "WATCHING THE AIR OVER THE WATER", Color(1, 0.92, 0.82))
	ci.draw_circle(c, r + 3, Color(0.10, 0.08, 0.12))
	for i in 12:
		var t := float(i) / 12.0
		ci.draw_circle(c, r * (1.0 - t), Color(0.42, 0.30, 0.55).lerp(Color(0.98, 0.70, 0.62), t))
	# water at the bottom of the view
	for y in range(int(c.y + r * 0.45), int(c.y + r)):
		var hw := sqrt(maxf(0.0, r * r - (y - c.y) * (y - c.y)))
		ci.draw_rect(Rect2(c.x - hw, y, hw * 2.0, 1), Color(0.24, 0.22, 0.40))
	if k > 0.9:
		for b in air_close:
			var bp: Vector2 = b["p"]
			if bp.length() < r - 8.0:
				var vx: float = (b["v"] as Vector2).x
				Bugs.draw_adult(ci, b["id"], c + bp, 1, int(time * 10.0 + b["ph"] * 4.0) % 2, 1.0 if vx >= 0.0 else -1.0)
	Paint.ring(ci, c, r + 2, Color(0.9, 0.85, 0.8, 0.6), 1.0)
	# fish rising in the view during a hatch
	var hk: float = _hatch()["k"]
	if hk > 0.2 and fmod(time + 0.3, 2.5 / (0.5 + hk)) < 0.6:
		Paint.ring(ci, c + Vector2(20, r * 0.7), 8.0 + fmod(time, 0.6) * 20.0, Color(1, 1, 1, 0.5), 0.35)


func _draw_flybox(ci: CanvasItem, k: float) -> void:
	var slide := (1.0 - k) * 220.0
	var bx := Rect2(262 + slide, 46, 206, 182)
	ci.draw_rect(Rect2(bx.position - Vector2(0, 26), Vector2(bx.size.x, 26)), Color(0.20, 0.22, 0.26))   # open lid
	ci.draw_rect(Rect2(bx.position + Vector2(4, -22), Vector2(bx.size.x - 8, 18)), Color(0.28, 0.30, 0.34))
	ci.draw_rect(bx, Color(0.24, 0.26, 0.30))
	ci.draw_rect(Rect2(bx.position + Vector2(4, 4), bx.size - Vector2(8, 8)), Color(0.80, 0.78, 0.72))   # foam
	for t in 2:
		var tr := Rect2(266 + t * 98 + slide, 52, 96, 14)
		var on := t == box_side
		ci.draw_rect(tr, Color(0.30, 0.24, 0.34) if on else Color(0.55, 0.52, 0.50))
		PixelFont.draw_centered(ci, tr.get_center().x, tr.position.y + 5, ["DRIES", "NYMPHS + STREAMERS"][t], Color(1, 0.95, 0.85) if on else Color(0.25, 0.22, 0.26), 1, false)
	var lst := _box_list(box_side)
	for i in 12:
		var sr := _slot_rect(i)
		sr.position.x += slide
		ci.draw_rect(sr, Color(0.72, 0.70, 0.64))
		ci.draw_rect(sr, Color(0.55, 0.53, 0.50), false, 1.0)
		if i < lst.size():
			var f: Dictionary = lst[i]
			Bugs.draw_fly(ci, f, sr.get_center() + Vector2(0, -1), 1)
			if f["id"] == fly_id:
				ci.draw_rect(Rect2(sr.position + Vector2(2, 2), Vector2(3, 3)), Color(0.3, 0.7, 0.4))
			if tied.has(f["id"]):
				ci.draw_rect(Rect2(sr.end - Vector2(5, sr.size.y - 2), Vector2(3, 3)), Color(0.85, 0.2, 0.18))
			if i == box_cur:
				ci.draw_rect(Rect2(sr.position - Vector2(1, 1), sr.size + Vector2(2, 2)), Color(1, 0.85, 0.35), false, 2.0)
	if box_cur < lst.size():
		var f: Dictionary = lst[box_cur]
		var nm := "%s  #%d" % [f["name"], f["hook"]]
		if tied.has(f["id"]):
			nm = "%s  #%d  - TIED LAST NIGHT" % [f["name"], int(tied[f["id"]]["hook"])]
		PixelFont.draw_centered(ci, bx.get_center().x, bx.end.y - 23, nm, Color(0.15, 0.12, 0.16), 1, false)
		PixelFont.draw_centered(ci, bx.get_center().x, bx.end.y - 14, Rivers.METHOD_NAMES[f["method"]], RIG_COL[f["method"]].darkened(0.45), 1, false)



# ======================================================== sit and think
func _begin_sit() -> void:
	sit_phase = 0
	sit_t = 0.0
	sit_p = 0.42
	sit_text_t = -1.0
	sit_line_t = 14.0
	sit_rings.clear()
	sit_birds.clear()
	sit_streaks.clear()
	sit_mists.clear()
	sit_blades.clear()
	for i in 70:
		sit_streaks.append(Vector2(rng.randf_range(0, W), rng.randf()))
	for i in 6:
		sit_mists.append(Vector3(rng.randf_range(-100, W), rng.randf_range(0.0, 0.35), rng.randf_range(60, 140)))
	for i in 90:
		var x := rng.randf_range(-6, 150) if i % 2 == 0 else rng.randf_range(330, W + 6)
		sit_blades.append(Vector4(x, rng.randf_range(18, 58), rng.randf() * TAU, rng.randf_range(0.6, 1.4)))
	_set_state(S.SIT)


func _sit_horizon() -> float:
	return 151.0


func _st_sit(delta: float) -> void:
	sit_t += delta
	match sit_phase:
		0:
			if sit_t > 1.2:
				sit_phase = 1
				sit_t = 0.0
				var m := sky.material as ShaderMaterial
				m.set_shader_parameter("horizon", 0.56)
				m.set_shader_parameter("sun_x", 0.62)
				if synth():
					synth().calm_birds = true
		1:
			sit_p = minf(1.32, sit_p + delta * 0.0036)   # about four minutes from dawn to morning
			if sit_t > 2.5 and (Input.is_action_just_pressed("act") or Input.is_action_just_pressed("back") or Input.is_action_just_pressed("sit")):
				sit_phase = 2
				sit_t = 0.0
		2:
			if sit_t > 1.2 and sit_t - delta <= 1.2:
				var m := sky.material as ShaderMaterial
				m.set_shader_parameter("horizon", 0.55)
				m.set_shader_parameter("sun_x", 0.84)
				if synth():
					synth().calm_birds = false
			if sit_t > 1.2:
				unfade = 1.0
				_set_state(S.READY)
				return
	if sit_phase == 0:
		return
	# thoughts drift by, with long pauses between them
	sit_line_t -= delta
	if sit_line_t <= 0.0 and sit_text_t < 0.0:
		sit_text = Thoughts.LINES[sit_line % Thoughts.LINES.size()]
		sit_line += 1
		sit_text_t = 0.0
	if sit_text_t >= 0.0:
		sit_text_t += delta
		if sit_text_t > 16.0:
			sit_text_t = -1.0
			sit_line_t = rng.randf_range(28.0, 45.0)
	# the river: current lines drift across, faster up close
	for i in sit_streaks.size():
		var s: Vector2 = sit_streaks[i]
		s.x += delta * (4.0 + 40.0 * s.y * s.y)
		if s.x > W + 12:
			s = Vector2(-12, rng.randf())
		sit_streaks[i] = s
	for i in sit_mists.size():
		var m: Vector3 = sit_mists[i]
		m.x += delta * 2.5
		if m.x > W + 150:
			m.x = -150
		sit_mists[i] = m
	if rng.randf() < delta * (0.12 + 0.5 * _hatch()["k"]):
		sit_rings.append({"x": rng.randf_range(30, W - 30), "d": rng.randf_range(0.15, 0.9), "t": 0.0})
		if synth():
			synth().plip(0.25)
	for r in sit_rings:
		r["t"] += delta
	sit_rings = sit_rings.filter(func(r): return r["t"] < 3.5)
	sit_bird_t -= delta
	if sit_bird_t <= 0.0:
		sit_bird_t = rng.randf_range(20.0, 45.0)
		var n := rng.randi_range(1, 5)
		var y0 := rng.randf_range(30, 95)
		var dir := 1.0 if rng.randf() < 0.6 else -1.0
		for k in n:
			sit_birds.append({"x": (-20.0 - k * 9.0) if dir > 0 else (W + 20.0 + k * 9.0), "y": y0 + absf(k - n / 2.0) * 5.0,
				"v": dir * rng.randf_range(22, 30), "ph": rng.randf() * TAU})
	for b in sit_birds:
		b["x"] += b["v"] * delta
		b["y"] += sin(time * 0.8 + b["ph"]) * delta * 2.0
	sit_birds = sit_birds.filter(func(b): return b["x"] > -60 and b["x"] < W + 60)


func _sky_cols(p: float) -> Array:
	var a := smoothstep(0.0, 0.6, p)
	var b := smoothstep(0.45, 1.1, p)
	var c := smoothstep(1.05, 1.5, p)
	var mid := Color(0.09, 0.06, 0.22).lerp(Color(0.42, 0.20, 0.52), a).lerp(Color(0.74, 0.42, 0.64), b).lerp(Color(0.86, 0.62, 0.70), c)
	var hor := Color(0.20, 0.11, 0.32).lerp(Color(0.93, 0.47, 0.52), a).lerp(Color(1.0, 0.76, 0.56), b).lerp(Color(1.0, 0.86, 0.66), c)
	return [mid, hor]


func _draw_sit(ci: CanvasItem) -> void:
	var p := sit_p
	var glow := clampf((p - 0.35) / 0.9, 0.0, 1.0)
	var hz := _sit_horizon()
	var cols := _sky_cols(p)
	var mid: Color = cols[0]
	var hor: Color = cols[1]
	var sunx := W * 0.62
	var suny := (0.56 + 0.10 - p * 0.32) * H
	var sun_up := clampf((hz - 6.0 - suny) / 30.0, 0.0, 1.0)
	var rim := Color(1.0, 0.66, 0.58, 0.25 + 0.6 * glow)

	# --- far country, different on each river
	match env:
		"catskill":
			Paint.hills(ci, 0, W, 30.0, hz - 6, 40, 0.010, 1.3, Color(0.26, 0.20, 0.36).lerp(Color(0.46, 0.36, 0.52), glow), hz + 4, rim)
			Paint.hills(ci, 0, W, 210.0, hz + 2, 22, 0.017, 4.2, Color(0.17, 0.13, 0.24).lerp(Color(0.30, 0.24, 0.36), glow), hz + 8, rim)
		"madison":
			var far := Color(0.34, 0.27, 0.46).lerp(Color(0.56, 0.44, 0.62), glow)
			for i in 9:
				var x := -20.0 + i * 64.0 + Paint.h1(i) * 20.0
				var h := 40.0 + Paint.h1(i + 9) * 55.0
				var w := 40.0 + Paint.h1(i + 3) * 30.0
				var top := Vector2(x, hz - h)
				fan(ci, PackedVector2Array([Vector2(x - w, hz + 4), top, Vector2(x + w, hz + 4)]), far)
				fan(ci, PackedVector2Array([top, Vector2(x + w, hz + 4), Vector2(x + w * 0.35, hz + 4)]), far.darkened(0.12))
				fan(ci, PackedVector2Array([top + Vector2(-w * 0.22, h * 0.24), top, top + Vector2(w * 0.25, h * 0.26)]),
					Color(0.92, 0.88, 0.95).lerp(Color(1.0, 0.82, 0.78), glow))
			Paint.hills(ci, 0, W, 90.0, hz + 2, 14, 0.015, 2.0, Color(0.22, 0.20, 0.26).lerp(Color(0.40, 0.36, 0.38), glow), hz + 8, rim)
		"deschutes":
			var wall := Color(0.24, 0.14, 0.20).lerp(Color(0.48, 0.30, 0.30), glow)
			var x := 0
			while x < W:
				var t := float(x) / W
				var y := hz - 8.0 - 70.0 * pow(absf(t - 0.55) * 1.8, 1.6) - Paint.h1(floorf(x / 6.0)) * 4.0
				y = minf(y, hz - 6.0)
				ci.draw_rect(Rect2(x, y, 2, hz + 8 - y), wall)
				ci.draw_rect(Rect2(x, y, 2, 1), rim)
				if int(x / 6.0) % 2 == 0:
					ci.draw_rect(Rect2(x, y + 6, 1, hz - y - 6), wall.darkened(0.18))
				x += 2

	# --- far-bank trees, sun peeking between them
	var tree := Color(0.08, 0.06, 0.12).lerp(Color(0.16, 0.12, 0.20), glow)
	var tx := -4.0
	var i := 0
	while tx < W + 8:
		var h := 6.0 + Paint.h1(i * 3.1) * 14.0
		match env:
			"catskill":
				if Paint.h1(i) < 0.4:
					Paint.pine(ci, tx, hz + 6, h + 6, tree, Color(rim.r, rim.g, rim.b, rim.a * 0.5))
				else:
					Paint.ellipse(ci, Vector2(tx, hz + 4 - h * 0.5), h * 0.5, h * 0.45, tree)
			"madison":
				Paint.ellipse(ci, Vector2(tx, hz + 4 - h * 0.25), h * 0.55, h * 0.3, tree)
			"deschutes":
				if Paint.h1(i) < 0.5:
					Paint.ellipse(ci, Vector2(tx, hz + 4 - h * 0.45), h * 0.4, h * 0.42, tree)
		tx += 5.0 + Paint.h1(i * 7.7) * 6.0
		i += 1
	ci.draw_rect(Rect2(0, hz + 4, W, 3), tree)

	# --- the water: sky reflected, darker as it comes toward you
	var deep := Color(0.10, 0.10, 0.22).lerp(Color(0.18, 0.18, 0.32), glow)
	var wb := 232.0
	for y in range(int(hz + 7), int(wb)):
		var k := (y - hz - 7) / (wb - hz - 7)
		var c := hor.lerp(mid, minf(1.0, k * 1.6)).lerp(deep, pow(k, 0.7) * 0.85)
		ci.draw_rect(Rect2(0, y, W, 1), c)
	# trees reflected, wavering
	for y in range(int(hz + 7), int(hz + 20)):
		var wob := sin(y * 1.7 + time * 1.6) * 1.5
		ci.draw_rect(Rect2(wob, y, W, 1), Color(tree.r, tree.g, tree.b, 0.45 * (1.0 - (y - hz - 7) / 13.0)))
	# sun glitter
	if sun_up > 0.0:
		for g in 110:
			var gk := Paint.h1(g * 1.3)
			var y := hz + 8 + gk * gk * (wb - hz - 24)
			var spread := 5.0 + (y - hz) * 0.55
			var x := sunx + (Paint.h1(g * 2.9) - 0.5) * 2.0 * spread
			var tw := Paint.h1(g * 0.7 + floorf(time * 5.0 + g * 0.31))
			if tw > 0.55:
				var L := 1.0 + (y - hz) / 20.0
				var fade := 1.0 - smoothstep(hz + 20.0, wb - 14.0, y) * 0.7
				ci.draw_rect(Rect2(floorf(x), floorf(y), L, 1), Color(1.0, 0.92, 0.75, (0.4 + 0.6 * (tw - 0.55) / 0.45) * sun_up * fade))
	# current lines drifting across
	for s: Vector2 in sit_streaks:
		var y: float = hz + 9 + s.y * s.y * (wb - hz - 12)
		var L: float = 2.0 + s.y * 10.0
		ci.draw_rect(Rect2(floorf(s.x), floorf(y), L, 1), Color(0.95, 0.88, 1.0, 0.07 + 0.18 * s.y))
	# rises
	for r in sit_rings:
		var y: float = hz + 9 + r["d"] * r["d"] * (wb - hz - 12)
		var rr: float = (2.0 + r["t"] * 6.0) * (0.4 + r["d"])
		Paint.ring(ci, Vector2(r["x"], y), rr, Color(1, 0.95, 1, 0.5 * (1.0 - r["t"] / 3.5)), 0.22)
	# low mist burning off
	for m: Vector3 in sit_mists:
		var y: float = hz + 8 + m.y * 40.0
		Paint.ellipse(ci, Vector2(m.x, y), m.z, 3.0, Color(0.95, 0.86, 0.95, 0.09 * (1.2 - glow)))
	# bugs catching the light
	var hk: float = _hatch()["k"]
	for b in int(4 + hk * 30.0):
		var bx := fposmod(Paint.h1(b * 3.3) * W + sin(time * 0.7 + b) * 20.0 + time * 3.0, W)
		var by := hz - 4 + Paint.h1(b * 5.1) * 40.0 + sin(time * 2.0 + b * 1.7) * 6.0
		ci.draw_rect(Rect2(floorf(bx), floorf(by), 1, 1), Color(1.0, 0.95, 0.80, 0.5 + 0.4 * sin(time * 9.0 + b)))
	# birds crossing the sky
	for b in sit_birds:
		var flap := 2.0 if int(time * 6.0 + b["ph"]) % 2 == 0 else -1.0
		var bp := Vector2(b["x"], b["y"]).floor()
		var bc := Color(0.10, 0.07, 0.14, 0.85)
		ci.draw_line(bp + Vector2(-4, -flap), bp, bc)
		ci.draw_line(bp, bp + Vector2(4, -flap), bc)

	# --- your bank: grass, a rock with the coffee, the rod leaning beside you
	var bank := Color(0.08, 0.08, 0.09).lerp(Color(0.16, 0.16, 0.14), glow)
	if env == "deschutes":
		bank = Color(0.12, 0.09, 0.08).lerp(Color(0.26, 0.20, 0.14), glow)
	for x in range(0, W, 2):
		var y := wb - 4.0 + sin(x * 0.03) * 3.0 + Paint.h1(x) * 3.0
		ci.draw_rect(Rect2(x, y, 2, H - y), bank)
	Paint.ellipse(ci, Vector2(92, 252), 26, 11, bank.lightened(0.12))
	Paint.ellipse(ci, Vector2(88, 248), 18, 6, bank.lightened(0.2))
	ci.draw_rect(Rect2(94, 233, 8, 12), Color(0.62, 0.62, 0.66))
	ci.draw_rect(Rect2(94, 233, 8, 2), Color(0.80, 0.80, 0.84))
	ci.draw_rect(Rect2(95, 235, 1, 9), Color(1.0, 0.85, 0.75, 0.5 * glow + 0.2))
	for st in 6:
		var k := fmod(time * 0.25 + st * 0.17, 1.0)
		var sx := 98.0 + sin(time * 0.9 + st * 1.4) * 3.0 * k
		ci.draw_rect(Rect2(floorf(sx), floorf(230.0 - k * 26.0), 1, 2), Color(1, 1, 1, 0.35 * (1.0 - k)))
	var r0 := Vector2(W - 6, H + 2)
	var r1 := Vector2(W - 150, 172)
	ci.draw_line(r0, r1, Color(0.16, 0.10, 0.08), 2.0)
	ci.draw_line(r0, r0.lerp(r1, 0.12), Color(0.70, 0.56, 0.38), 3.0)
	ci.draw_circle(r0.lerp(r1, 0.03), 4.0, Color(0.20, 0.20, 0.22))
	ci.draw_line(r0.lerp(r1, 0.3), r1, Color(1.0, 0.78, 0.6, 0.25 * glow), 1.0)
	var line_pts := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		line_pts.append(r1.lerp(Vector2(r1.x + 30, 214), t) + Vector2(0, sin(t * PI) * 8.0))
	ci.draw_polyline(line_pts, Color(0.95, 0.90, 0.66, 0.5))
	# grass blades in front of you, swaying
	for bl: Vector4 in sit_blades:
		var base := Vector2(bl.x, H + 2)
		var sway := sin(time * 0.8 * bl.w + bl.z) * 4.0
		var tip := base + Vector2(sway, -bl.y)
		ci.draw_line(base, base.lerp(tip, 0.5) + Vector2(sway * 0.2, 0), Color(0.06, 0.07, 0.07), 1.0)
		ci.draw_line(base.lerp(tip, 0.5) + Vector2(sway * 0.2, 0), tip, Color(0.08, 0.09, 0.08), 1.0)
		if glow > 0.3:
			ci.draw_rect(Rect2(tip.floor(), Vector2.ONE), Color(1.0, 0.75, 0.6, 0.4 * glow))

	# a thought, drifting by
	if sit_text_t >= 0.0:
		var a := smoothstep(0.0, 4.0, sit_text_t) * (1.0 - smoothstep(11.0, 16.0, sit_text_t))
		PixelFont.draw_centered(ci, W / 2.0, 52, sit_text, Color(1.0, 0.95, 0.88, a * 0.95))
	if sit_phase == 1 and sit_t < 9.0:
		var a := smoothstep(2.0, 4.0, sit_t) * (1.0 - smoothstep(7.0, 9.0, sit_t))
		PixelFont.draw_centered(ci, W / 2.0, H - 10, "SPACE OR T TO GET UP", Color(1, 1, 1, 0.4 * a), 1, false)


func _draw_sit_fade(ci: CanvasItem) -> void:
	var a := 0.0
	match sit_phase:
		0:
			a = smoothstep(0.0, 1.2, sit_t)
		1:
			a = 1.0 - smoothstep(0.0, 3.0, sit_t)
		2:
			a = smoothstep(0.0, 1.2, sit_t)
	if a > 0.0:
		ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.04, a))


## Soft rain on drizzly days, fog low over the water early on foggy ones.
func _draw_weather(ci: CanvasItem) -> void:
	if rain_k > 0.01:
		ci.draw_rect(Rect2(0, 0, W, H), Color(0.10, 0.12, 0.16, 0.28 * rain_k))
		for i in int(220 * rain_k):
			var x := fposmod(Paint.h1(i * 3.1) * W + time * 30.0, W)
			var y := fposmod(Paint.h1(i * 7.7) * H + time * 300.0 * (0.8 + 0.4 * Paint.h1(i)), H)
			ci.draw_line(Vector2(x, y), Vector2(x - 2, y + 7), Color(0.85, 0.88, 1.0, 0.3))
	match str(day.get("sky", "")):
		"FLURRIES":
			for i in 60:
				var x := fposmod(Paint.h1(i * 3.1) * W + sin(time * 0.7 + i) * 14.0 + time * 6.0, W)
				var y := fposmod(Paint.h1(i * 7.7) * H + time * 22.0 * (0.6 + 0.6 * Paint.h1(i)), H)
				ci.draw_rect(Rect2(floorf(x), floorf(y), 1 + int(Paint.h1(i) * 1.5), 1 + int(Paint.h1(i) * 1.5)), Color(1, 1, 1, 0.75))
		"DRIZZLE":
			for i in 70:
				var x := fposmod(Paint.h1(i * 3.1) * W + time * 14.0, W)
				var y := fposmod(Paint.h1(i * 7.7) * H + time * 160.0 * (0.8 + 0.4 * Paint.h1(i)), H)
				ci.draw_line(Vector2(x, y), Vector2(x - 1, y + 4), Color(0.85, 0.88, 1.0, 0.22))
		"FOG THEN SUN":
			var a := clampf(1.0 - time / 420.0, 0.0, 1.0) * 0.28
			if a > 0.01:
				for i in 6:
					var y := 80.0 + i * 22.0
					var x := fposmod(time * (3.0 + i) + i * 90.0, W + 200.0) - 100.0
					Paint.ellipse(ci, Vector2(x, y), 160, 10, Color(0.92, 0.88, 0.95, a))


# ============================================================ taking a break
func _open_rest() -> void:
	rest_items = []
	if raining:
		rest_items.append({"id": "truck", "label": "WAIT OUT THE RAIN IN THE TRUCK"})
	rest_items.append({"id": "sit", "label": "SIT AND THINK ABOUT DAD"})
	rest_items.append({"id": "lunch", "label": "SIT ON THE TAILGATE A WHILE" if ate else "LUNCH ON THE TAILGATE"})
	rest_items.append({"id": "bridge", "label": "WALK UP TO " + BRIDGES.get(river["id"], "THE BRIDGE")})
	rest_items.append({"id": "back", "label": "BACK TO FISHING"})
	rest_sel = 0
	_set_state(S.REST)


func _st_rest(_delta: float) -> void:
	if Input.is_action_just_pressed("up"):
		rest_sel = (rest_sel + rest_items.size() - 1) % rest_items.size()
	elif Input.is_action_just_pressed("down"):
		rest_sel = (rest_sel + 1) % rest_items.size()
	elif Input.is_action_just_pressed("back") or Input.is_action_just_pressed("sit"):
		_set_state(S.READY)
	elif Input.is_action_just_pressed("act") and st_t > 0.2:
		_open_view(rest_items[rest_sel]["id"])


func _open_view(id: String) -> void:
	var st := game_state()
	match id:
		"back":
			_set_state(S.READY)
			return
		"sit":
			_begin_sit()
			return
		"lunch":
			view_obj = LunchView.new({"ate": ate, "vehicle": Kit.VEHICLES[int(st.get("vehicle", 0))]["id"], "river": river["name"]})
		"bridge":
			var h := _hatch()
			var ph := _prehatch()
			view_obj = BridgeView.new({"bridge": BRIDGES.get(river["id"], "THE BRIDGE"), "bug": h["bug"], "k": h["k"], "pre": ph["k"]})
		"truck":
			view_obj = TruckView.new({"reached_out": st.get("reached_out", "")})
			if synth():
				synth().set_mode(Synth.Mode.RADIO)
				synth().parked = true
				synth().radio_vol = 0.35
	view_kind = id
	unfade = 1.0
	_set_state(S.VIEW)


func _st_view(delta: float) -> void:
	var res := ""
	match view_kind:
		"lunch":
			res = view_obj.update(delta, synth())
		"bridge":
			var h := _hatch()
			var ph := _prehatch()
			view_obj.set_hatch(h["bug"] if h["k"] > 0.05 else ph["bug"], h["k"], ph["k"])
			res = view_obj.update(delta, synth())
		"truck":
			if not raining:
				view_obj.let_up()
			res = view_obj.update(delta, get_global_mouse_position(), synth())
	if res != "done":
		return
	if view_kind == "lunch" and not ate:
		ate = true
		var st := game_state()
		st["calm"] = minf(1.0, float(st.get("calm", 0.6)) + 0.04)
	if view_kind == "truck" and synth():
		synth().parked = false
		synth().set_mode(Synth.Mode.CREEK)
	view_obj = null
	view_kind = ""
	unfade = 1.0
	_set_state(S.READY)


func _draw_rest(ci: CanvasItem) -> void:
	var r := Rect2(140, 150, 200, 16 + rest_items.size() * 12)
	panel(ci, r, 0.86)
	for i in rest_items.size():
		var on := i == rest_sel
		var y := r.position.y + 8 + i * 12
		if on:
			ci.draw_rect(Rect2(r.position.x + 4, y - 2, r.size.x - 8, 10), Color(0.30, 0.24, 0.34, 0.9))
		PixelFont.draw(ci, Vector2(r.position.x + 10, y), rest_items[i]["label"], Color(1, 0.95, 0.85) if on else Color(0.72, 0.65, 0.72), 1, false)


# ================================================================ weather
func _weather(delta: float) -> void:
	if rain_at > 0.0 and time > rain_at and not raining:
		raining = true
		rain_at = -1.0
		rain_end = time + rng.randf_range(170.0, 250.0)
		_say("THE SKY OPENS UP.  (T) WAIT IT OUT IN THE TRUCK.", 4.5)
	if raining:
		rain_k = minf(1.0, rain_k + delta * 0.25)
		if time > rain_end:
			_end_rain()
	else:
		rain_k = maxf(0.0, rain_k - delta * 0.2)
	if synth() and view_kind != "truck":
		synth().rain = rain_k * 0.8


func _end_rain() -> void:
	raining = false
	rain_end = -1.0
	var c := Season.chart(river["id"], month)
	var bug := "bwo" if c.has("bwo") else ("midge" if c.has("midge") else str(c.keys()[0]))
	hatches.append({"bug": bug, "t0": time + 25.0, "t1": time + 260.0})
	hatches.sort_custom(func(a, b): return a["t0"] < b["t0"])
	if state != S.VIEW:
		_say("IT'S LETTING UP. AFTER RAIN, WATCH THE SOFT WATER.", 4.0)
