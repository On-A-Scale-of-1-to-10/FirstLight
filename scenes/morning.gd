extends GameScene
## 5:12 AM. Wake up and make the coffee your way: espresso, an old percolator on
## the stove, the drip machine, a French press, or skip it and get truck stop
## swill on the drive. Each method is a handful of small hands-on steps. Then
## the morning is yours: sit at the window with the first cup, check the forecast
## and the stream gauges, fill a second cup for the road, pick a hat, grab the keys.

enum P { WAKE, OPEN, CHOOSE, STEP, RESULT, HUB, SIT, INFO, HAT }

const WIN := Rect2(52, 44, 120, 88)
const MUG := Vector2(432, 178)        # bottom-center of the mug on the counter
const STEPS := {
	"espresso": [
		{"k": "grind", "dial": 2, "dose": 18.0, "max": 24.0},
		{"k": "tamp"},
		{"k": "pull"},
	],
	"perc": [
		{"k": "fill", "target": 0.75, "title": "FILL THE POT", "what": "COLD WATER TO THE LINE INSIDE."},
		{"k": "grind", "dial": 7, "dose": 30.0, "max": 40.0},
		{"k": "perk"},
		{"k": "pour"},
	],
	"drip": [
		{"k": "fold"},
		{"k": "grind", "dial": 5, "dose": 36.0, "max": 48.0},
		{"k": "fill", "target": 0.8, "title": "FILL THE TANK", "what": "WATER TO THE 8-CUP LINE."},
		{"k": "drip"},
		{"k": "pour"},
	],
	"press": [
		{"k": "grind", "dial": 9, "dose": 30.0, "max": 40.0},
		{"k": "kettle"},
		{"k": "fill", "target": 0.25, "title": "BLOOM", "what": "A SPLASH TO WET THE GROUNDS. STOP AT THE FIRST LINE."},
		{"k": "wait", "secs": 4.0, "title": "LET IT BLOOM", "what": "THE GROUNDS PUFF UP AND BREATHE."},
		{"k": "stir"},
		{"k": "fill", "target": 0.85, "title": "TOP IT OFF", "what": "THE REST OF THE WATER, TO THE TOP LINE."},
		{"k": "steep"},
		{"k": "plunge"},
		{"k": "pour"},
	],
	"swill": [],
}

var phase := P.WAKE
var phase_t := 0.0
var sky: ColorRect
var rng := RandomNumberGenerator.new()
var dawn := 0.12

# brewing
var method := "espresso"
var choice := 0
var steps: Array = []
var si := 0
var step_t := 0.0
var scores: Array = []
var feedback := ""
var result_text := ""
var quality := 0.0
var stepping := false     # an action is underway within the step

var dial := 5
var dose := 0.0
var pressure := 0.0
var level_x := 0.0
var level_v := 0.0
var shot_s := 0.0
var pulling := false
var water := 0.0          # water in the current vessel, 0..1
var flame := 0.4
var temp := 0.0           # percolator heat 0..1.2, or kettle degrees F
var perk_i := 0.0
var strength := 0.0
var bitter := 0.0
var fold_m := 0.0
var folds: Array = []
var drip_on := false
var carafe := 0.0
var kettle_on := false
var stirs := 0
var last_stir := 0
var steep_left := 240.0
var plunge := 0.0
var spurts := 0
var spurt_t := 0.0
var coffee := 0.0          # darkness of the brew in the vessel
var mug := 0.0             # level of the first cup
var pouring := false
var drip_drops: Array = []

# the morning hub
var hub_sel := 0
var hub_items: Array = []
var sat := 0.0
var sit_bonus := false
var finish_bonus := false
var sip_k := 0.0
var sip_state := 0
var sip_hold := 0.0
var thought := -1
var thought_t := 6.0
var birds: Array = []
var bird_t := 4.0
var feeder_swing := 0.0
var info_tab := 0
var info_river := 0
var hat_sel := 0
var note := ""
var note_t := 0.0


func _ready() -> void:
	rng.randomize()
	make_bg()
	sky = make_sky(WIN, 0.82, dawn)
	make_fg()
	if synth():
		synth().set_mode(Synth.Mode.KITCHEN)
	var st := game_state()
	info_river = int(st.get("river", 0))
	hat_sel = Kit.hat_index(str(st.get("hat", "dad")))
	thought = rng.randi() % Thoughts.MORNING.size()
	var dev: Dictionary = st.get("dev", {})
	if dev.has("brew"):
		_start_brew(dev["brew"])
		for i in int(dev.get("step", "0")):
			_next_step()
		match dev.get("mphase", ""):
			"hub": _finish_brew(); _open_hub()
			"sit": _finish_brew(); _set_phase(P.SIT); thought_t = -3.0
			"info": _finish_brew(); _set_phase(P.INFO); info_tab = int(dev.get("tab", "0"))
			"hat": _finish_brew(); _set_phase(P.HAT)
			"choose": _set_phase(P.CHOOSE)


func _set_phase(p: int) -> void:
	phase = p
	phase_t = 0.0
	var m := sky.material as ShaderMaterial
	if p == P.SIT:
		sky.position = Vector2(0, 0)
		sky.size = Vector2(W, H)
		m.set_shader_parameter("px_size", sky.size)
		m.set_shader_parameter("horizon", 0.7)
		m.set_shader_parameter("sun_x", 0.62)
		if synth():
			synth().calm_birds = true
	else:
		sky.position = WIN.position
		sky.size = WIN.size
		m.set_shader_parameter("px_size", sky.size)
		m.set_shader_parameter("horizon", 0.82)
		m.set_shader_parameter("sun_x", 0.7)
		if synth():
			synth().calm_birds = false


func _process(delta: float) -> void:
	time += delta
	phase_t += delta
	dawn = minf(0.85, dawn + delta * (0.0035 if phase == P.SIT else 0.0011))
	set_sky(sky, dawn)
	note_t = maxf(0.0, note_t - delta)
	var s := synth()
	match phase:
		P.WAKE:
			if Input.is_action_just_pressed("act"):
				_set_phase(P.OPEN)
		P.OPEN:
			if phase_t > 2.4:
				_set_phase(P.CHOOSE)
		P.CHOOSE:
			if Input.is_action_just_pressed("up"):
				choice = (choice + Kit.BREWS.size() - 1) % Kit.BREWS.size()
			elif Input.is_action_just_pressed("down"):
				choice = (choice + 1) % Kit.BREWS.size()
			elif Input.is_action_just_pressed("act") and phase_t > 0.3:
				_start_brew(Kit.BREWS[choice]["id"])
		P.STEP:
			step_t += delta
			_step(delta)
		P.RESULT:
			if Input.is_action_just_pressed("act") and phase_t > 0.8:
				_open_hub()
		P.HUB:
			_hub(delta)
		P.SIT:
			_sit(delta)
		P.INFO:
			_info(delta)
		P.HAT:
			_hat(delta)
	# the mug cools, the steam thins
	_update_sip(delta)
	for d in drip_drops:
		d["y"] += delta * 60.0
	drip_drops = drip_drops.filter(func(d): return d["y"] < d["end"])
	if s and phase != P.STEP:
		s.pour = 0.0
		s.grinder = 0.0
		s.machine = 0.0
		s.boil = maxf(0.0, s.boil - delta)
		s.perk = 0.0
		s.whistle = 0.0
		s.drip = 0.0
	bg.queue_redraw()
	fg.queue_redraw()


# =================================================================== brewing
func _start_brew(id: String) -> void:
	method = id
	game_state()["brew"] = id
	steps = (STEPS[id] as Array).duplicate(true)
	si = -1
	scores.clear()
	feedback = ""
	if steps.is_empty():
		quality = 0.0
		mug = 0.0
		result_text = "NO COFFEE AT HOME. THE TRUCK STOP IT IS."
		feedback = "THERE'S ALWAYS A POT ON THE WARMER OFF EXIT 12."
		game_state()["calm"] = 0.55
		game_state()["road_cup"] = false
		_set_phase(P.RESULT)
		return
	_next_step()
	_set_phase(P.STEP)


func _next_step() -> void:
	si += 1
	step_t = 0.0
	stepping = false
	if si >= steps.size():
		_finish_brew()
		return
	var st: Dictionary = steps[si]
	match st["k"]:
		"grind":
			dose = 0.0
			dial = 5
		"tamp":
			pressure = 0.0
			level_x = rng.randf_range(-0.4, 0.4)
		"fill":
			if method != "press":
				water = 0.0
		"perk":
			temp = 0.0
			flame = 0.4
		"kettle":
			temp = 58.0
			kettle_on = true
		"steep":
			steep_left = 240.0
		"plunge":
			plunge = 0.0
			pressure = 0.0
		"pour":
			mug = 0.0


func _done_step(score: float, text: String) -> void:
	if score >= 0.0:
		scores.append(clampf(score, 0.0, 1.0))
	feedback = text
	var s := synth()
	if s:
		s.grinder = 0.0
		s.machine = 0.0
		s.pour = 0.0
		s.perk = 0.0
		s.drip = 0.0
		s.whistle = 0.0
	_next_step()


func _finish_brew() -> void:
	var tot := 0.0
	for v: float in scores:
		tot += v
	quality = tot / maxf(1.0, scores.size())
	var vessel: String = {"espresso": "SHOT", "perc": "POT", "drip": "POT", "press": "PRESS"}[method]
	if quality > 0.85:
		result_text = {"espresso": "SYRUPY. BRIGHT. A PERFECT SHOT.", "perc": "STRONG AND HONEST. LIKE CAMP COFFEE SHOULD BE.",
			"drip": "CLEAN AND HOT. THE WHOLE KITCHEN SMELLS RIGHT.", "press": "HEAVY, SWEET, ROUND. WORTH THE FUSS."}[method]
	elif quality > 0.62:
		result_text = "A GOOD %s. A GOOD WAY TO START." % vessel
	elif quality > 0.4:
		result_text = "A LITTLE OFF. STILL, IT'S COFFEE."
	else:
		result_text = "ROUGH. THE CREEK WON'T MIND."
	var st := game_state()
	st["espresso"] = quality
	st["coffee"] = quality
	st["calm"] = 0.45 + 0.55 * quality
	if method == "espresso":
		mug = 1.0
	if synth():
		synth().boil = 0.0
	_set_phase(P.RESULT)


func _grade(v: float, a: String, b: String, c: String) -> String:
	if v > 0.8:
		return a
	if v > 0.45:
		return b
	return c


func _step(delta: float) -> void:
	var st: Dictionary = steps[si]
	var s := synth()
	var held := Input.is_action_pressed("act") and step_t > 0.25
	var released := Input.is_action_just_released("act")
	var pressed := Input.is_action_just_pressed("act") and step_t > 0.25
	match st["k"]:
		"grind":
			if not stepping:
				if Input.is_action_just_pressed("left"):
					dial = maxi(1, dial - 1)
					if s: s.tick()
				elif Input.is_action_just_pressed("right"):
					dial = mini(10, dial + 1)
					if s: s.tick()
			if held:
				stepping = true
				dose = minf(st["max"], dose + delta * float(st["dose"]) / 4.0)
			if s:
				s.grinder = 1.0 if held and dose < st["max"] else 0.0
			if stepping and ((released and dose > 2.0) or dose >= st["max"]):
				var dial_score := clampf(1.0 - absf(dial - int(st["dial"])) / 3.0, 0.0, 1.0)
				var dose_score := clampf(1.0 - maxf(0.0, absf(dose - float(st["dose"])) - float(st["dose"]) * 0.04) / (float(st["dose"]) * 0.18), 0.0, 1.0)
				var size_word := "SPOT ON" if dial == int(st["dial"]) else ("TOO FINE" if dial < int(st["dial"]) else "TOO COARSE")
				_done_step(dial_score * 0.45 + dose_score * 0.55, "GRIND %d: %s. %.0f G." % [dial, size_word, dose])
		"tamp":
			level_v += rng.randf_range(-1.0, 1.0) * delta * 2.0
			level_v *= 0.97
			if Input.is_action_pressed("left"):
				level_x -= delta * 0.9
			if Input.is_action_pressed("right"):
				level_x += delta * 0.9
			level_x = clampf(level_x + level_v * delta * (1.0 + pressure), -1.0, 1.0)
			if held:
				stepping = true
				pressure = minf(1.3, pressure + delta * 0.55)
			if stepping and released:
				var ps := clampf(1.0 - maxf(0.0, absf(pressure - 0.7) - 0.08) / 0.3, 0.0, 1.0)
				var ls := clampf(1.0 - maxf(0.0, absf(level_x) - 0.12) / 0.5, 0.0, 1.0)
				_done_step(ps * 0.6 + ls * 0.4, "TAMP: " + _grade(ps * 0.6 + ls * 0.4, "LEVEL AND FIRM.", "A LITTLE UNEVEN.", "CHANNELING, PROBABLY."))
		"pull":
			if held:
				pulling = true
			if pulling:
				shot_s += delta * 3.5
				if s: s.machine = 1.0
			if pulling and (not Input.is_action_pressed("act") or shot_s > 45.0) and shot_s > 2.0:
				pulling = false
				var off := 0.0
				if shot_s < 25.0:
					off = 25.0 - shot_s
				elif shot_s > 30.0:
					off = shot_s - 30.0
				var sc := clampf(1.0 - off / 10.0, 0.0, 1.0)
				scores.append(sc)   # the pull counts double
				_done_step(sc, "%d SECONDS. " % int(shot_s) + _grade(sc, "RIGHT AS IT BLONDED.", "CLOSE.", "OFF THE MARK."))
		"fill":
			if held:
				stepping = true
				water = minf(1.08, water + delta * (0.22 if st["target"] > 0.5 else 0.12))
			if s: s.pour = 1.0 if held else 0.0
			if stepping and (released or water >= 1.05):
				var err := absf(water - float(st["target"]))
				var sc := clampf(1.0 - maxf(0.0, err - 0.03) / 0.18, 0.0, 1.0)
				var t := "RIGHT ON THE LINE." if sc > 0.8 else ("A BIT SHORT." if water < float(st["target"]) else "A BIT OVER.")
				if water >= 1.05:
					t = "OVERFLOWED. GRAB A TOWEL."
				_done_step(sc, t)
		"perk":
			if Input.is_action_pressed("left"):
				flame = maxf(0.0, flame - delta * 0.5)
			if Input.is_action_pressed("right"):
				flame = minf(1.0, flame + delta * 0.5)
			temp += (flame * 1.2 - temp) * delta * 0.3
			perk_i = clampf((temp - 0.45) / 0.45, 0.0, 1.3)
			strength += delta * perk_i * 0.045
			if perk_i > 0.85:
				bitter += delta * (perk_i - 0.85) * 0.25
			coffee = clampf(strength, 0.0, 1.4)
			if s:
				s.perk = perk_i
				s.boil = clampf(temp, 0.0, 1.0) * 0.7
			if (pressed and strength > 0.15) or strength > 1.9:
				var sc := clampf(1.0 - absf(strength - 1.0) * 1.3 - bitter, 0.0, 1.0)
				var t := "OFF THE HEAT. " + ("BOILED HARD. BITTER." if bitter > 0.25 else ("STRONG AS DAD MADE IT." if strength > 0.85 and strength < 1.2 else ("PALE." if strength < 0.85 else "STEWED.")))
				_done_step(sc, t)
		"fold":
			fold_m = fmod(step_t * 0.55, 1.0)
			if pressed:
				var target := 0.3 if folds.size() == 0 else 0.7
				folds.append(1.0 - minf(1.0, absf(fold_m - target) / 0.15))
				if s: s.tick()
				if folds.size() >= 2:
					var sc: float = (folds[0] + folds[1]) * 0.5
					_done_step(sc, "FILTER: " + _grade(sc, "CRISP SEAMS.", "IT'LL HOLD.", "LOOKS LIKE A PAPER BOAT."))
		"drip":
			if not drip_on and pressed:
				drip_on = true
				if s: s.tick()
			if drip_on:
				carafe = minf(1.0, carafe + delta / 14.0)
				water = maxf(0.0, 0.8 - carafe * 0.8)
				coffee = 1.0
				if s: s.drip = 1.0 if carafe < 1.0 else 0.0
				if rng.randf() < delta * 8.0 and carafe < 1.0:
					drip_drops.append({"x": 302.0 + rng.randf_range(-1, 1), "y": 136.0, "end": 174.0 - carafe * 24.0})
				if carafe >= 1.0 and step_t > 1.0:
					drip_on = false
					_done_step(-1.0, "CLICK. THE LAST GURGLE.")
		"kettle":
			temp = minf(214.0, temp + delta * (12.0 if temp < 205.0 else 3.0))
			if s:
				s.boil = clampf((temp - 120.0) / 90.0, 0.0, 1.0)
				s.whistle = clampf((temp - 207.0) / 4.0, 0.0, 1.0)
			if pressed:
				kettle_on = false
				var sc := clampf(1.0 - maxf(0.0, absf(temp - 200.0) - 5.0) / 12.0, 0.0, 1.0)
				_done_step(sc, "%d F. " % int(temp) + _grade(sc, "JUST OFF THE BOIL.", "CLOSE ENOUGH.", "TOO HOT. SCORCHED." if temp > 200.0 else "LUKEWARM."))
		"wait":
			if s: s.boil = 0.2
			if step_t > float(st["secs"]):
				coffee = 0.6
				_done_step(-1.0, "BLOOMED.")
		"stir":
			var dir := 0
			if Input.is_action_just_pressed("left"):
				dir = -1
			elif Input.is_action_just_pressed("right"):
				dir = 1
			if dir != 0 and dir != last_stir:
				stirs += 1
				last_stir = dir
				if s: s.plip(0.3)
			if stirs >= 6:
				coffee = 0.75
				_done_step(-1.0, "CRUST BROKEN. LID ON.")
		"steep":
			steep_left -= delta * 12.0
			coffee = clampf(0.75 + (240.0 - steep_left) / 240.0 * 0.5, 0.0, 1.4)
			if pressed or steep_left < -150.0:
				var sc := clampf(1.0 - maxf(0.0, absf(steep_left) - 12.0) / 60.0, 0.0, 1.0)
				var t := "%s. " % _clock(steep_left) + _grade(sc, "FOUR MINUTES ON THE NOSE.", "CLOSE.", "MUDDY." if steep_left < 0.0 else "THIN.")
				_done_step(sc, t)
		"plunge":
			spurt_t = maxf(0.0, spurt_t - delta)
			if held:
				pressure += delta * 0.8
				plunge = minf(1.0, plunge + delta * 0.11)
			else:
				pressure = maxf(0.0, pressure - delta * 1.6)
			if pressure > 1.0:
				spurts += 1
				pressure = 0.45
				spurt_t = 0.7
				if s: s.splash(0.3)
			if plunge >= 1.0:
				_done_step(1.0 - 0.3 * spurts, "PLUNGED. " + ("SLOW AND EVEN." if spurts == 0 else "COFFEE ON THE COUNTER."))
		"pour":
			if held:
				stepping = true
				mug = minf(1.12, mug + delta * 0.32)
				pouring = true
			else:
				pouring = false
			if s: s.pour = 0.6 if held else 0.0
			if stepping and (released or mug >= 1.1):
				pouring = false
				var sc := clampf(1.0 - maxf(0.0, absf(mug - 0.88) - 0.05) / 0.25, 0.0, 1.0)
				var t := "ROOM FOR THE WALK TO THE TABLE." if sc > 0.75 else ("A SHORT POUR." if mug < 0.88 else "OVER THE RIM.")
				if mug >= 1.1:
					mug = 1.0
				_done_step(sc, t)


func _clock(secs: float) -> String:
	var neg := secs < 0.0
	var a := int(absf(secs))
	return ("-" if neg else "") + "%d:%02d" % [a / 60, a % 60]


# ====================================================================== hub
func _open_hub() -> void:
	_set_phase(P.HUB)
	_build_hub()


func _build_hub() -> void:
	var st := game_state()
	hub_items = []
	hub_items.append({"id": "sit", "label": "SIT WITH THE FIRST CUP" if method != "swill" else "SIT A MINUTE BY THE WINDOW"})
	hub_items.append({"id": "info", "label": "CHECK THE FORECAST AND THE GAUGES"})
	if method != "swill":
		hub_items.append({"id": "road", "label": ("(X) " if st.get("road_cup", false) else "( ) ") + "FILL A SECOND CUP FOR THE ROAD"})
	hub_items.append({"id": "hat", "label": "PICK A HAT: " + Kit.hat(str(st.get("hat", "dad")))["name"]})
	hub_items.append({"id": "go", "label": "GRAB THE KEYS"})
	hub_sel = clampi(hub_sel, 0, hub_items.size() - 1)


func _hub(_delta: float) -> void:
	if Input.is_action_just_pressed("up"):
		hub_sel = (hub_sel + hub_items.size() - 1) % hub_items.size()
	elif Input.is_action_just_pressed("down"):
		hub_sel = (hub_sel + 1) % hub_items.size()
	elif Input.is_action_just_pressed("sip"):
		_sip()
	elif Input.is_action_just_pressed("act") and phase_t > 0.3:
		var st := game_state()
		match hub_items[hub_sel]["id"]:
			"sit":
				_set_phase(P.SIT)
				thought_t = 7.0
			"info":
				_set_phase(P.INFO)
			"road":
				st["road_cup"] = not st.get("road_cup", false)
				if st["road_cup"] and synth():
					synth().pour = 0.0
					synth().plip(0.4)
				_build_hub()
			"hat":
				hat_sel = Kit.hat_index(str(st.get("hat", "dad")))
				_set_phase(P.HAT)
			"go":
				st["dawn"] = dawn
				if not st.has("road_cup"):
					st["road_cup"] = false
				done.emit("drive")


func _sip() -> void:
	if sip_state != 0:
		return
	if mug <= 0.02:
		note = "NOTHING LEFT IN THE CUP." if method != "swill" else "NO COFFEE. THE TRUCK STOP AWAITS."
		note_t = 2.5
		return
	sip_state = 1
	sip_k = 0.0


func _update_sip(delta: float) -> void:
	if sip_state == 0:
		return
	match sip_state:
		1:
			sip_k = minf(1.0, sip_k + delta * 1.3)
			if sip_k >= 1.0:
				sip_state = 2
				sip_k = 1.0
				if synth(): synth().whoosh(0.05, 0.6)
		2:
			sip_hold += delta
			if sip_hold > 0.7:
				sip_hold = 0.0
				sip_state = 3
				mug = maxf(0.0, mug - (0.34 if method == "espresso" else 0.16))
				if mug <= 0.02 and not finish_bonus:
					finish_bonus = true
					game_state()["calm"] = minf(1.0, float(game_state().get("calm", 0.6)) + 0.04)
					note = "THE FIRST CUP. GONE."
					note_t = 3.0
		3:
			sip_k = maxf(0.0, sip_k - delta * 1.0)
			if sip_k <= 0.0:
				sip_state = 0


func _sit(delta: float) -> void:
	sat += delta
	if sat > 45.0 and not sit_bonus:
		sit_bonus = true
		game_state()["calm"] = minf(1.0, float(game_state().get("calm", 0.6)) + 0.06)
	if Input.is_action_just_pressed("sip"):
		_sip()
	if (Input.is_action_just_pressed("act") or Input.is_action_just_pressed("back")) and phase_t > 1.0:
		_open_hub()
	thought_t -= delta
	if thought_t <= -9.0:
		thought = (thought + 1) % Thoughts.MORNING.size()
		thought_t = rng.randf_range(10.0, 16.0)
	feeder_swing = sin(time * 0.7) * 0.05
	bird_t -= delta
	if bird_t <= 0.0:
		bird_t = rng.randf_range(4.0, 11.0)
		birds.append({"t": 0.0, "dur": rng.randf_range(3.0, 7.0), "side": -1.0 if rng.randf() < 0.5 else 1.0, "c": rng.randf()})
	for b in birds:
		b["t"] += delta
	birds = birds.filter(func(b): return b["t"] < b["dur"] + 1.6)


func _info(_delta: float) -> void:
	if Input.is_action_just_pressed("left"):
		info_river = (info_river + 2) % 3
	elif Input.is_action_just_pressed("right"):
		info_river = (info_river + 1) % 3
	elif Input.is_action_just_pressed("up") or Input.is_action_just_pressed("down") or Input.is_action_just_pressed("rig_next"):
		info_tab = 1 - info_tab
		if synth(): synth().tick()
	elif Input.is_action_just_pressed("sip"):
		_sip()
	elif (Input.is_action_just_pressed("act") or Input.is_action_just_pressed("back")) and phase_t > 0.3:
		_open_hub()


func _hat(_delta: float) -> void:
	if Input.is_action_just_pressed("left"):
		hat_sel = (hat_sel + Kit.HATS.size() - 1) % Kit.HATS.size()
		if synth(): synth().tick()
	elif Input.is_action_just_pressed("right"):
		hat_sel = (hat_sel + 1) % Kit.HATS.size()
		if synth(): synth().tick()
	elif Input.is_action_just_pressed("act") and phase_t > 0.3:
		game_state()["hat"] = Kit.HATS[hat_sel]["id"]
		_open_hub()
	elif Input.is_action_just_pressed("back"):
		_open_hub()


# ================================================================== drawing
func _draw_bg() -> void:
	var ci := bg
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.12, 0.09, 0.19))
	for x in range(0, W, 24):
		ci.draw_rect(Rect2(x, 0, 1, 180), Color(0.08, 0.06, 0.13))
	Paint.glow(ci, Vector2(300, 60), 190, Color(1.0, 0.62, 0.35, 0.35), 8)


func _day(i: int) -> Dictionary:
	var d: Array = game_state().get("day", [])
	if d.size() > i:
		return d[i]
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var made := Kit.make_day(r)
	if main:
		game_state()["day"] = made
	return made[i]


func _draw_fg() -> void:
	var ci := fg
	if phase == P.SIT:
		_draw_sit(ci)
		return
	_draw_kitchen(ci)
	match phase:
		P.WAKE:
			ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.04))
			if fmod(time, 1.0) < 0.6:
				PixelFont.draw_centered(ci, W / 2.0, 110, "5:12 AM", Color(1.0, 0.35, 0.3), 4)
			PixelFont.draw_centered(ci, W / 2.0, 160, "SPACE - WAKE UP", Color(1, 1, 1, 0.6))
		P.OPEN:
			var k := Paint.ease_out(phase_t / 2.2)
			var lid := (H / 2.0) * (1.0 - k)
			if phase_t > 0.7 and phase_t < 1.0:
				lid = H / 2.0 * 0.8
			ci.draw_rect(Rect2(0, 0, W, lid), Color(0.02, 0.01, 0.04))
			ci.draw_rect(Rect2(0, H - lid, W, lid), Color(0.02, 0.01, 0.04))
		P.CHOOSE:
			_draw_choose(ci)
		P.STEP:
			_draw_step_ui(ci)
		P.RESULT:
			var r := Rect2(103, 198, 274, 52)
			panel(ci, r)
			PixelFont.draw(ci, r.position + Vector2(8, 7), result_text, Color(1.0, 0.9, 0.8))
			PixelFont.draw(ci, r.position + Vector2(8, 17), feedback, Color(0.85, 0.75, 0.85, 0.75), 1, false)
			PixelFont.draw(ci, r.position + Vector2(8, 33), "SPACE - CONTINUE", Color(0.6, 0.9, 0.7))
		P.HUB:
			_draw_hub(ci)
		P.INFO:
			_draw_info(ci)
		P.HAT:
			_draw_hats(ci)
	if note_t > 0.0:
		PixelFont.draw_centered(ci, W / 2.0, 8, note, Color(1, 0.92, 0.82, minf(1.0, note_t)))


func _draw_kitchen(ci: CanvasItem) -> void:
	var flick := 0.95 + 0.05 * sin(time * 9.0) * sin(time * 3.3)
	var wr := Rect2(WIN.position, WIN.size)
	Paint.hills(ci, int(wr.position.x), int(wr.end.x), 30.0, 118, 22, 0.05, 2.0, Color(0.16, 0.10, 0.26).lerp(Color(0.34, 0.24, 0.42), dawn - 0.12), wr.end.y)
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
	ci.draw_rect(Rect2(68, 128, 10, 8), Color(0.55, 0.30, 0.22))
	for i in 7:
		var a := -PI * 0.5 + (i - 3) * 0.35 + sin(time * 0.8 + i) * 0.04
		ci.draw_line(Vector2(73, 128), Vector2(73, 128) + Vector2.from_angle(a) * (8 + (i % 3) * 3), Color(0.30, 0.45, 0.28))
	# shelf with mugs
	ci.draw_rect(Rect2(386, 70, 80, 3), wood)
	for i in 3:
		var mx := 394 + i * 22
		ci.draw_rect(Rect2(mx, 60, 10, 10), [Color(0.80, 0.50, 0.40), Color(0.45, 0.55, 0.65), Color(0.85, 0.80, 0.70)][i])
		ci.draw_rect(Rect2(mx + 10, 62, 2, 5), Color(0.2, 0.15, 0.2))
	# hat peg by the door
	ci.draw_rect(Rect2(452, 96, 2, 6), Color(0.40, 0.28, 0.22))
	Kit.draw_hat(ci, Vector2(453, 104), 1.3, str(game_state().get("hat", "dad")), -1.0, 0.75)
	# counter
	ci.draw_rect(Rect2(0, 178, W, 92), Color(0.15, 0.10, 0.18))
	ci.draw_rect(Rect2(0, 178, W, 5), Color(0.50, 0.32, 0.24))
	ci.draw_rect(Rect2(0, 178, W, 1), Color(0.85, 0.60, 0.42))
	for x in range(10, W, 80):
		ci.draw_rect(Rect2(x, 192, 70, 70), Color(0.11, 0.08, 0.14))
		ci.draw_rect(Rect2(x + 58, 222, 6, 2), Color(0.55, 0.45, 0.40))
	_draw_cat(ci)
	_draw_grinder(ci)
	match method:
		"espresso": _draw_machine(ci)
		"perc":
			_draw_stove(ci, 300.0, flame if _cur() == "perk" else 0.0)
			_draw_perc(ci)
		"drip": _draw_drip(ci)
		"press":
			_draw_stove(ci, 272.0, 0.7 if kettle_on else 0.0)
			_draw_kettle(ci)
			_draw_press(ci)
		"swill": pass
	if phase in [P.HUB, P.RESULT, P.INFO, P.HAT] or _cur() == "pour":
		_draw_mug(ci, MUG, 1.0, mug)
	if game_state().get("road_cup", false) and phase in [P.HUB, P.INFO, P.HAT] and method != "swill":
		_draw_travel_mug(ci, Vector2(456, 178))
	# lamp
	ci.draw_line(Vector2(300, 0), Vector2(300, 30), Color(0.08, 0.06, 0.1))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(292, 30), Vector2(308, 30), Vector2(314, 40), Vector2(286, 40)]), Color(0.18, 0.14, 0.12))
	ci.draw_rect(Rect2(296, 40, 8, 2), Color(1.0, 0.85, 0.55))
	Paint.glow(ci, Vector2(300, 44), 26, Color(1.0, 0.8, 0.5, 0.5 * flick), 5)


func _cur() -> String:
	if phase != P.STEP or si < 0 or si >= steps.size():
		return ""
	return steps[si]["k"]


func _steam(ci: CanvasItem, p: Vector2, n: int, a: float, h := 22.0) -> void:
	for i in n:
		var k := fmod(time * 0.4 + i * (1.0 / n), 1.0)
		var sx := p.x + sin(time * 2.0 + i * 2.0) * 3.0 * k
		ci.draw_rect(Rect2(sx, p.y - k * h, 1, 2), Color(1, 1, 1, a * (1.0 - k)))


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
	var grinding := _cur() == "grind" and Input.is_action_pressed("act")
	var shake := 1.0 if grinding and int(time * 30.0) % 2 == 0 else 0.0
	var o := Vector2(372 + shake, 112)
	ci.draw_colored_polygon(PackedVector2Array([o + Vector2(2, 0), o + Vector2(28, 0), o + Vector2(24, 20), o + Vector2(6, 20)]), Color(0.55, 0.45, 0.50, 0.55))
	var beans := clampf(1.0 - dose / 60.0, 0.4, 1.0)
	for i in 30:
		var bx := 6 + Paint.h1(i) * 18
		var by := 20 - Paint.h1(i + 40) * 16 * beans
		ci.draw_rect(Rect2(o.x + bx, o.y + by, 2, 1), Color(0.35, 0.20, 0.12))
	ci.draw_rect(Rect2(o.x, o.y + 20, 30, 46), Color(0.13, 0.11, 0.14))
	ci.draw_rect(Rect2(o.x, o.y + 20, 1, 46), Color(0.85, 0.60, 0.45))
	# grind-size dial: 1 fine .. 10 coarse
	var dc := o + Vector2(15, 32)
	ci.draw_circle(dc, 6, Color(0.30, 0.27, 0.30))
	ci.draw_circle(dc, 4, Color(0.20, 0.18, 0.21))
	var da := PI * 0.75 + (dial - 1) / 9.0 * PI * 1.5
	ci.draw_line(dc, dc + Vector2.from_angle(da) * 5.0, Color(1.0, 0.8, 0.55))
	if _cur() == "grind":
		PixelFont.draw_centered(ci, dc.x, o.y + 41, str(dial), Color(1.0, 0.85, 0.6), 1, false)
	# catch cup
	ci.draw_rect(Rect2(o.x + 9, o.y + 54, 12, 10), Color(0.55, 0.55, 0.60))
	var mx := 24.0
	if _cur() == "grind":
		mx = float(steps[si]["max"])
	var fill := clampf(dose / mx, 0.0, 1.0) * 8.0
	ci.draw_rect(Rect2(o.x + 10, o.y + 63 - fill, 10, fill), Color(0.28, 0.16, 0.10))
	if grinding:
		var sz := 1 if dial < 6 else 2
		for i in 4:
			ci.draw_rect(Rect2(o.x + 14 + Paint.h1(i + time) * 3, o.y + 45 + fmod(time * 40.0 + i * 3, 9), sz, sz), Color(0.35, 0.2, 0.12))


func _draw_machine(ci: CanvasItem) -> void:
	var o := Vector2(262, 104)
	var steel := Color(0.46, 0.46, 0.56)
	ci.draw_rect(Rect2(o.x, o.y, 92, 74), steel.darkened(0.25))
	ci.draw_rect(Rect2(o.x + 2, o.y + 2, 88, 40), steel)
	ci.draw_rect(Rect2(o.x + 2, o.y + 2, 1, 70), Color(0.95, 0.80, 0.70))
	ci.draw_rect(Rect2(o.x, o.y - 4, 92, 4), steel.darkened(0.45))
	for gi in 2:
		var gc := o + Vector2(24 + gi * 20, 16)
		ci.draw_circle(gc, 6, Color(0.9, 0.88, 0.82))
		ci.draw_circle(gc, 6, Color(0.2, 0.2, 0.25), false, 1.0)
		var pr := (0.75 if pulling else 0.1) if gi == 1 else 0.55 + 0.03 * sin(time)
		if _cur() == "tamp" and gi == 1:
			pr = pressure / 1.3
		var a := PI * 0.75 + pr * PI * 1.5
		ci.draw_line(gc, gc + Vector2.from_angle(a) * 5, Color(0.7, 0.15, 0.15))
	ci.draw_rect(Rect2(o.x + 70, o.y + 12, 4, 4), Color(1.0, 0.45, 0.3) if pulling else Color(0.4, 0.2, 0.2))
	ci.draw_rect(Rect2(o.x + 38, o.y + 42, 16, 10), Color(0.70, 0.70, 0.78))
	if _cur() != "tamp" and si >= 1:
		ci.draw_rect(Rect2(o.x + 36, o.y + 52, 20, 4), Color(0.60, 0.60, 0.68))
		ci.draw_rect(Rect2(o.x + 56, o.y + 53, 22, 3), Color(0.10, 0.08, 0.10))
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
		# dark at first, tiger-striped, then blond
		var sc := Color(0.30, 0.15, 0.06).lerp(Color(0.85, 0.62, 0.35), smoothstep(18.0, 32.0, shot_s))
		ci.draw_rect(Rect2(o.x + 45 + wob, top, 1, g.end.y - fill - top), sc)
		ci.draw_rect(Rect2(o.x + 47, top, 1, g.end.y - fill - top), sc.lightened(0.15))
	# tamping: portafilter out on the counter, tamper pressing
	if _cur() == "tamp":
		var pc := Vector2(240, 176)
		ci.draw_rect(Rect2(pc.x - 10, pc.y - 6, 20, 6), Color(0.60, 0.60, 0.68))
		ci.draw_rect(Rect2(pc.x + 10, pc.y - 5, 16, 3), Color(0.10, 0.08, 0.10))
		var ty := pc.y - 20 + pressure * 8.0
		var tilt := level_x * 4.0
		ci.draw_line(Vector2(pc.x - 8, ty + 6 - tilt), Vector2(pc.x + 8, ty + 6 + tilt), Color(0.75, 0.75, 0.80), 2.0)
		ci.draw_rect(Rect2(pc.x - 3, ty - 8, 6, 13), Color(0.35, 0.22, 0.16))


func _draw_stove(ci: CanvasItem, cx: float, fl: float) -> void:
	ci.draw_rect(Rect2(cx - 26, 170, 52, 8), Color(0.20, 0.30, 0.24))
	ci.draw_rect(Rect2(cx - 26, 170, 52, 1), Color(0.55, 0.70, 0.55))
	ci.draw_rect(Rect2(cx + 16, 173, 4, 3), Color(0.70, 0.70, 0.72))
	ci.draw_rect(Rect2(cx - 14, 167, 28, 1), Color(0.12, 0.12, 0.14))
	if fl > 0.02:
		for i in 7:
			var fx := cx - 9 + i * 3
			var fh := 1.0 + fl * 5.0 * (0.7 + 0.3 * sin(time * 17.0 + i * 1.7))
			ci.draw_rect(Rect2(fx, 168 - fh, 1, fh), Color(0.35, 0.55, 1.0, 0.9))
			ci.draw_rect(Rect2(fx, 168 - fh * 0.4, 1, fh * 0.4), Color(0.75, 0.85, 1.0))
		Paint.glow(ci, Vector2(cx, 166), 14, Color(0.4, 0.55, 1.0, 0.12 * fl), 3)


func _draw_perc(ci: CanvasItem) -> void:
	var steel := Color(0.55, 0.55, 0.62)
	var cx := 300.0
	Kit.fill(ci, PackedVector2Array([Vector2(cx - 15, 166), Vector2(cx + 15, 166), Vector2(cx + 11, 128), Vector2(cx - 11, 128)]), steel)
	ci.draw_line(Vector2(cx - 15, 166), Vector2(cx - 11, 128), Color(0.95, 0.80, 0.70), 1.0)
	ci.draw_rect(Rect2(cx - 14, 150, 28, 1), steel.darkened(0.2))
	Kit.fill(ci, PackedVector2Array([Vector2(cx + 10, 134), Vector2(cx + 20, 128), Vector2(cx + 21, 130), Vector2(cx + 12, 140)]), steel.darkened(0.1))
	ci.draw_rect(Rect2(cx - 22, 134, 8, 3), Color(0.10, 0.08, 0.08))
	ci.draw_rect(Rect2(cx - 22, 134, 3, 20), Color(0.10, 0.08, 0.08))
	ci.draw_rect(Rect2(cx - 22, 152, 8, 3), Color(0.10, 0.08, 0.08))
	Paint.ellipse(ci, Vector2(cx, 128), 11, 3, steel.lightened(0.1))
	# the glass knob: watch the color come up
	var gc := Vector2(cx, 121)
	var c := Color(0.85, 0.90, 1.0, 0.5).lerp(Color(0.32, 0.17, 0.07), clampf(coffee, 0.0, 1.0))
	if coffee > 1.15:
		c = c.darkened(0.3)
	Paint.ellipse(ci, gc, 5, 4, c)
	if perk_i > 0.05 and fmod(time * (1.0 + perk_i * 4.0), 1.0) < 0.35:
		for k in 3:
			ci.draw_rect(Rect2(gc.x - 2 + k * 2, gc.y - 1 - Paint.h1(k + floorf(time * 9.0)) * 2.0, 1, 1), Color(0.85, 0.65, 0.4))
	ci.draw_rect(Rect2(gc.x - 1, gc.y - 3, 1, 2), Color(1, 1, 1, 0.6))
	if temp > 0.55:
		_steam(ci, Vector2(cx + 20, 128), 4, 0.3 * clampf((temp - 0.55) * 3.0, 0.0, 1.0))
	if _cur() == "fill" and Input.is_action_pressed("act"):
		ci.draw_rect(Rect2(cx - 1, 40, 2, 88), Color(0.70, 0.80, 0.95, 0.7))


func _draw_drip(ci: CanvasItem) -> void:
	var body := Color(0.10, 0.10, 0.12)
	var x := 270.0
	ci.draw_rect(Rect2(x, 100, 64, 22), body)
	ci.draw_rect(Rect2(x + 46, 100, 18, 78), body)
	ci.draw_rect(Rect2(x + 4, 174, 60, 4), body)
	ci.draw_rect(Rect2(x, 100, 64, 1), Color(0.6, 0.55, 0.6))
	# water tank window on the tower
	var tw := Rect2(x + 50, 110, 8, 40)
	ci.draw_rect(tw, Color(0.20, 0.25, 0.32))
	var wl := clampf(water, 0.0, 1.05) * tw.size.y
	ci.draw_rect(Rect2(tw.position.x, tw.end.y - wl, tw.size.x, wl), Color(0.45, 0.60, 0.85, 0.8))
	ci.draw_rect(Rect2(tw.position.x - 1, tw.end.y - 0.8 * tw.size.y, 3, 1), Color(1, 1, 1, 0.8))
	# filter basket
	Kit.fill(ci, PackedVector2Array([Vector2(x + 6, 122), Vector2(x + 58 - 14, 122), Vector2(x + 36, 134), Vector2(x + 14, 134)]), Color(0.16, 0.16, 0.18))
	if si >= 1 or phase != P.STEP:
		Kit.fill(ci, PackedVector2Array([Vector2(x + 10, 121), Vector2(x + 40, 121), Vector2(x + 33, 131), Vector2(x + 17, 131)]), Color(0.92, 0.88, 0.80))
	if _cur() == "fold":
		# a filter getting creased, on the counter
		var fx := 232.0
		Kit.fill(ci, PackedVector2Array([Vector2(fx - 12, 160), Vector2(fx + 12, 160), Vector2(fx + 6, 176), Vector2(fx - 6, 176)]), Color(0.95, 0.92, 0.85))
		for fi in folds.size():
			ci.draw_line(Vector2(fx - 12 + 8 * fi, 160), Vector2(fx - 6 + 4 * fi, 176), Color(0.7, 0.65, 0.6))
		var mx := fx - 12 + fold_m * 24.0
		ci.draw_line(Vector2(mx, 156), Vector2(mx, 160), Color(1.0, 0.8, 0.5))
	# glass carafe on the warmer
	var cr := Rect2(x + 10, 146, 30, 28)
	ci.draw_rect(Rect2(cr.position.x, cr.end.y, cr.size.x, 1), Color(0.6, 0.2, 0.15))
	var cl := carafe * 22.0
	ci.draw_rect(Rect2(cr.position.x + 1, cr.end.y - cl, cr.size.x - 2, cl), Color(0.22, 0.11, 0.05, 0.92))
	ci.draw_rect(cr, Color(0.85, 0.90, 1.0, 0.35), false, 1.0)
	ci.draw_rect(Rect2(cr.position.x, cr.position.y - 3, cr.size.x, 3), body)
	ci.draw_rect(Rect2(cr.end.x, cr.position.y + 4, 5, 14), body)
	for d in drip_drops:
		ci.draw_rect(Rect2(d["x"], d["y"], 1, 2), Color(0.35, 0.18, 0.08))
	ci.draw_rect(Rect2(x + 52, 160, 3, 2), Color(1.0, 0.2, 0.15) if drip_on else Color(0.3, 0.1, 0.1))
	if drip_on:
		_steam(ci, Vector2(x + 25, 144), 3, 0.25, 12.0)
	if _cur() == "fill" and Input.is_action_pressed("act"):
		ci.draw_rect(Rect2(x + 54, 40, 2, 70), Color(0.70, 0.80, 0.95, 0.7))


func _draw_kettle(ci: CanvasItem) -> void:
	var cx := 272.0
	var c := Color(0.75, 0.22, 0.18)
	Kit.fill(ci, PackedVector2Array([Vector2(cx - 15, 167), Vector2(cx + 15, 167), Vector2(cx + 12, 152), Vector2(cx + 5, 146), Vector2(cx - 5, 146), Vector2(cx - 12, 152)]), c)
	ci.draw_line(Vector2(cx - 15, 167), Vector2(cx - 12, 152), Color(1.0, 0.75, 0.6), 1.0)
	Kit.fill(ci, PackedVector2Array([Vector2(cx + 10, 156), Vector2(cx + 24, 146), Vector2(cx + 25, 148), Vector2(cx + 12, 162)]), c.darkened(0.15))
	ci.draw_arc(Vector2(cx, 146), 9, PI, TAU, 10, Color(0.10, 0.08, 0.08), 2.0)
	ci.draw_rect(Rect2(cx - 2, 143, 4, 3), Color(0.10, 0.08, 0.08))
	# lid thermometer
	if _cur() == "kettle" or temp > 100.0:
		var gc := Vector2(cx, 157)
		ci.draw_circle(gc, 4, Color(0.92, 0.90, 0.85))
		var a := PI * 0.75 + clampf((temp - 60.0) / 160.0, 0.0, 1.0) * PI * 1.5
		ci.draw_line(gc, gc + Vector2.from_angle(a) * 3.0, Color(0.8, 0.1, 0.1))
	if kettle_on and temp > 150.0:
		_steam(ci, Vector2(cx + 25, 146), 5, clampf((temp - 150.0) / 50.0, 0.0, 1.0) * 0.45, 26.0)
	if _cur() == "fill" and Input.is_action_pressed("act"):
		# tipped over the press
		ci.draw_rect(Rect2(330, 112, 1, 14), Color(0.8, 0.85, 0.95, 0.7))


func _draw_press(ci: CanvasItem) -> void:
	var r := Rect2(318, 128, 24, 48)
	var lvl := clampf(water, 0.0, 1.05) * (r.size.y - 4)
	var cc := Color(0.75, 0.82, 0.95, 0.35).lerp(Color(0.24, 0.12, 0.05, 0.95), clampf(coffee, 0.0, 1.0))
	if lvl > 0.0:
		ci.draw_rect(Rect2(r.position.x + 1, r.end.y - lvl, r.size.x - 2, lvl), cc)
		if coffee > 0.3 and coffee < 0.74:
			ci.draw_rect(Rect2(r.position.x + 1, r.end.y - lvl, r.size.x - 2, 3), Color(0.45, 0.30, 0.18))
	ci.draw_rect(r, Color(0.85, 0.90, 1.0, 0.45), false, 1.0)
	ci.draw_rect(Rect2(r.position.x - 1, r.end.y - 2, r.size.x + 2, 2), Color(0.70, 0.70, 0.75))
	ci.draw_rect(Rect2(r.position.x - 1, r.position.y + 8, r.size.x + 2, 2), Color(0.70, 0.70, 0.75))
	ci.draw_rect(Rect2(r.end.x, r.position.y + 10, 6, 3), Color(0.12, 0.10, 0.10))
	ci.draw_rect(Rect2(r.end.x + 4, r.position.y + 10, 3, 24), Color(0.12, 0.10, 0.10))
	if si >= 6 or phase != P.STEP:
		ci.draw_rect(Rect2(r.position.x - 1, r.position.y - 3, r.size.x + 2, 3), Color(0.70, 0.70, 0.75))
		var py := r.position.y + 4 + plunge * (r.size.y - 10)
		ci.draw_rect(Rect2(r.position.x + 11, r.position.y - 14, 2, py - r.position.y + 14), Color(0.70, 0.70, 0.75))
		Paint.ellipse(ci, Vector2(r.position.x + 12, r.position.y - 15), 3, 2, Color(0.12, 0.10, 0.10))
		ci.draw_rect(Rect2(r.position.x + 1, py, r.size.x - 2, 2), Color(0.55, 0.55, 0.60))
		if spurt_t > 0.0:
			for k in 5:
				var a := -PI * 0.5 + (k - 2) * 0.4
				var d := (0.7 - spurt_t) * 30.0
				ci.draw_rect(Rect2(Vector2(r.position.x + 12, r.position.y - 3) + Vector2.from_angle(a) * d, Vector2(1, 1)), Color(0.35, 0.18, 0.08))
	if _cur() == "stir":
		var sx := r.position.x + 12 + sin(time * 8.0) * 6.0 * (1.0 if stirs > 0 else 0.0)
		ci.draw_line(Vector2(sx, r.position.y - 10), Vector2(sx + 2, r.end.y - lvl + 6), Color(0.55, 0.40, 0.25), 2.0)
	if water > 0.1 and phase != P.HUB:
		_steam(ci, Vector2(r.position.x + 12, r.position.y - 2), 3, 0.25, 14.0)


func _draw_mug(ci: CanvasItem, base: Vector2, s: float, level: float) -> void:
	var kind: String = Kit.brew(method)["cup"]
	var w := 7.0 * s
	var h := 12.0 * s
	var body := Color(0.90, 0.88, 0.84)
	var rim := body.lightened(0.2)
	match kind:
		"demitasse":
			w = 5.0 * s
			h = 7.0 * s
		"enamel":
			body = Color(0.20, 0.32, 0.52)
			rim = Color(0.08, 0.08, 0.10)
		"mug":
			body = Color(0.72, 0.42, 0.30)
		"diner":
			body = Color(0.92, 0.90, 0.86)
	ci.draw_rect(Rect2(base.x - w, base.y - h, w * 2, h), body)
	ci.draw_rect(Rect2(base.x - w, base.y - h, 1 * s, h), body.lightened(0.25))
	ci.draw_rect(Rect2(base.x + w - s, base.y - h, s, h), body.darkened(0.25))
	if kind == "enamel":
		for k in 6:
			ci.draw_rect(Rect2(base.x - w + Paint.h1(k) * w * 2, base.y - h + Paint.h1(k + 9) * h, s, s), Color(0.9, 0.9, 0.95, 0.7))
	ci.draw_arc(base + Vector2(w + 2 * s, -h * 0.55), 3.0 * s, -PI * 0.5, PI * 0.5, 10, body.darkened(0.1), maxf(1.0, 1.5 * s))
	Paint.ellipse(ci, Vector2(base.x, base.y - h), w, 2.0 * s, rim)
	if level > 0.02:
		var ly := base.y - h + (1.0 - clampf(level, 0.0, 1.0)) * (h - 3.0 * s)
		Paint.ellipse(ci, Vector2(base.x, ly + 1.0 * s), w - s, 1.6 * s, Color(0.22, 0.11, 0.05))
		if method == "espresso":
			Paint.ellipse(ci, Vector2(base.x, ly + 1.0 * s), w * 0.7, 1.1 * s, Color(0.78, 0.55, 0.32))
		_steam(ci, Vector2(base.x, base.y - h - 2.0 * s), 4, 0.3, 16.0 * s)
	if pouring:
		ci.draw_rect(Rect2(base.x - 1, base.y - 64, 2, 64 - h + (1.0 - clampf(mug, 0.0, 1.0)) * (h - 3.0)), Color(0.30, 0.15, 0.06))
		# the pot, tipped over the mug (its spout end is at the local origin)
		ci.draw_set_transform(base + Vector2(-1, -66), 1.15, Vector2.ONE)
		var coffee_c := Color(0.22, 0.11, 0.05, 0.95)
		match method:
			"perc":
				Kit.fill(ci, PackedVector2Array([Vector2(-30, -11), Vector2(-30, 11), Vector2(-6, 8), Vector2(-6, -8)]), Color(0.55, 0.55, 0.62))
				Kit.fill(ci, PackedVector2Array([Vector2(-6, -4), Vector2(0, -1), Vector2(0, 1), Vector2(-6, 3)]), Color(0.50, 0.50, 0.58))
				ci.draw_rect(Rect2(-26, 11, 14, 3), Color(0.10, 0.08, 0.08))
				Paint.ellipse(ci, Vector2(-33, 0), 3, 4, Color(0.32, 0.17, 0.07))
			"drip":
				Kit.fill(ci, PackedVector2Array([Vector2(-28, -12), Vector2(-28, 12), Vector2(-6, 9), Vector2(-3, 0), Vector2(-6, -9)]), Color(0.80, 0.88, 1.0, 0.35))
				Kit.fill(ci, PackedVector2Array([Vector2(-28, -2), Vector2(-28, 12), Vector2(-6, 9), Vector2(-4, 2)]), coffee_c)
				ci.draw_rect(Rect2(-30, -12, 4, 24), Color(0.10, 0.10, 0.12))
				ci.draw_rect(Rect2(-22, 12, 12, 3), Color(0.10, 0.10, 0.12))
			_:
				ci.draw_rect(Rect2(-32, -10, 28, 20), Color(0.80, 0.88, 1.0, 0.35))
				ci.draw_rect(Rect2(-32, -2, 28, 12), coffee_c)
				ci.draw_rect(Rect2(-32, -10, 28, 20), Color(0.75, 0.75, 0.80), false, 1.0)
				ci.draw_rect(Rect2(-36, -1, 4, 2), Color(0.70, 0.70, 0.75))
				ci.draw_rect(Rect2(-24, 10, 10, 4), Color(0.12, 0.10, 0.10))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if mug > 1.0 and _cur() == "pour":
		Paint.ellipse(ci, base + Vector2(0, 1), 12, 2, Color(0.22, 0.11, 0.05, 0.8))


func _draw_travel_mug(ci: CanvasItem, base: Vector2) -> void:
	ci.draw_rect(Rect2(base.x - 4, base.y - 16, 8, 16), Color(0.45, 0.50, 0.48))
	ci.draw_rect(Rect2(base.x - 4, base.y - 16, 1, 16), Color(0.8, 0.85, 0.8))
	ci.draw_rect(Rect2(base.x - 5, base.y - 19, 10, 3), Color(0.12, 0.12, 0.14))
	ci.draw_rect(Rect2(base.x - 4, base.y - 10, 8, 2), Color(0.25, 0.28, 0.27))


# ------------------------------------------------------------------- the UI
func _draw_choose(ci: CanvasItem) -> void:
	var r := Rect2(104, 150, 272, 112)
	panel(ci, r, 0.86)
	PixelFont.draw(ci, r.position + Vector2(8, 7), "HOW ARE WE MAKING COFFEE?", Color(1, 0.92, 0.82))
	for i in Kit.BREWS.size():
		var b: Dictionary = Kit.BREWS[i]
		var on := i == choice
		var y := r.position.y + 20 + i * 12
		if on:
			ci.draw_rect(Rect2(r.position.x + 4, y - 2, r.size.x - 8, 10), Color(0.30, 0.24, 0.34, 0.9))
		PixelFont.draw(ci, Vector2(r.position.x + 10, y), b["name"], Color(1, 0.95, 0.85) if on else Color(0.72, 0.65, 0.72), 1, false)
	PixelFont.draw(ci, r.position + Vector2(8, 84), Kit.BREWS[choice]["blurb"], Color(0.85, 0.78, 0.70), 1, false)
	PixelFont.draw(ci, r.position + Vector2(8, 98), "UP / DOWN   SPACE TO CHOOSE", Color(0.6, 0.9, 0.7, 0.8), 1, false)


func _draw_step_ui(ci: CanvasItem) -> void:
	if si < 0 or si >= steps.size():
		return
	var st: Dictionary = steps[si]
	var r := Rect2(103, 198, 274, 56)
	panel(ci, r)
	var x := r.position.x + 8
	var y := r.position.y + 7
	var cream := Color(1.0, 0.9, 0.8)
	var dim := Color(0.85, 0.75, 0.85, 0.75)
	var good := Color(0.6, 0.9, 0.7)
	var title := ""
	var how := ""
	var bar := Rect2(x, y + 24, 200, 5)
	match st["k"]:
		"grind":
			var size_word: String = {2: "FINE, LIKE POWDERED SUGAR", 5: "MEDIUM, LIKE SAND", 7: "COARSE-ISH", 9: "COARSE, LIKE SEA SALT"}.get(int(st["dial"]), "")
			title = "GRIND - %s" % size_word
			how = "< > SET THE DIAL (NOW %d).  HOLD SPACE, LET GO AT %d G." % [dial, int(st["dose"])]
			_bar(ci, bar, dose / float(st["max"]), float(st["dose"]) / float(st["max"]), float(st["dose"]) * 0.05 / float(st["max"]))
			PixelFont.draw(ci, Vector2(x + 208, y + 23), "%.1fG" % dose, cream)
		"tamp":
			title = "TAMP"
			how = "HOLD SPACE TO PRESS. < > KEEP IT LEVEL. LET GO WHEN FIRM."
			_bar(ci, Rect2(x, y + 24, 120, 5), pressure / 1.3, 0.7 / 1.3, 0.08 / 1.3)
			var lv := Rect2(x + 132, y + 22, 68, 9)
			ci.draw_rect(lv, Color(0.15, 0.35, 0.25))
			ci.draw_rect(Rect2(lv.get_center().x - 5, lv.position.y, 10, lv.size.y), Color(0.25, 0.5, 0.35))
			ci.draw_circle(Vector2(lv.get_center().x + level_x * 30.0, lv.get_center().y), 3, Color(0.9, 1.0, 0.85))
			PixelFont.draw(ci, Vector2(x + 208, y + 23), "LEVEL", dim, 1, false)
		"pull":
			title = "PULL THE SHOT"
			how = "HOLD SPACE. LET GO AT 25-30 SECONDS, AS IT TURNS BLOND."
			_bar(ci, bar, shot_s / 45.0, 27.5 / 45.0, 2.5 / 45.0)
			PixelFont.draw(ci, Vector2(x + 208, y + 23), "0:%02d" % int(shot_s), cream)
		"fill":
			title = st["title"]
			how = "HOLD SPACE TO POUR. " + st["what"]
			_bar(ci, bar, water / 1.08, float(st["target"]) / 1.08, 0.03 / 1.08)
		"perk":
			title = "PERK IT"
			how = "< > FLAME. KEEP IT BURBLING GENTLY. SPACE: OFF THE HEAT."
			var gr := Rect2(x, y + 22, 120, 9)
			ci.draw_rect(gr, Color(0.2, 0.15, 0.25))
			ci.draw_rect(Rect2(gr.position.x + 0.15 / 1.3 * gr.size.x, gr.position.y, 0.7 / 1.3 * gr.size.x, gr.size.y), Color(0.25, 0.45, 0.32))
			ci.draw_rect(Rect2(gr.position.x + 0.85 / 1.3 * gr.size.x, gr.position.y, 0.45 / 1.3 * gr.size.x, gr.size.y), Color(0.55, 0.22, 0.18))
			ci.draw_rect(Rect2(gr.position.x + perk_i / 1.3 * gr.size.x - 1, gr.position.y - 2, 2, gr.size.y + 4), cream)
			PixelFont.draw(ci, Vector2(gr.position.x, gr.end.y + 3), "PERK", dim, 1, false)
			var sb := Rect2(x + 132, y + 22, 68, 9)
			ci.draw_rect(sb, Color(0.2, 0.15, 0.25))
			ci.draw_rect(Rect2(sb.position.x, sb.position.y, clampf(strength / 1.9, 0.0, 1.0) * sb.size.x, sb.size.y), Color(0.45, 0.26, 0.12))
			ci.draw_rect(Rect2(sb.position.x + 1.0 / 1.9 * sb.size.x - 1, sb.position.y - 2, 2, sb.size.y + 4), good)
			PixelFont.draw(ci, Vector2(sb.position.x, sb.end.y + 3), "STRENGTH", dim, 1, false)
		"fold":
			title = "FOLD THE FILTER"
			how = "SPACE TO CREASE THE BOTTOM SEAM, THEN THE SIDE."
			ci.draw_rect(bar, Color(0.2, 0.15, 0.25))
			var tgt := 0.3 if folds.size() == 0 else 0.7
			ci.draw_rect(Rect2(bar.position.x + (tgt - 0.05) * bar.size.x, bar.position.y, 0.1 * bar.size.x, bar.size.y), Color(0.35, 0.6, 0.45))
			ci.draw_rect(Rect2(bar.position.x + fold_m * bar.size.x - 1, bar.position.y - 2, 2, 9), cream)
		"drip":
			title = "BREW"
			how = "SPACE TO FLIP THE SWITCH. THEN JUST LISTEN." if not drip_on else "GURGLE. DRIP. THE KITCHEN FILLS UP WITH IT."
			_bar(ci, bar, carafe, 2.0, 0.0)
		"kettle":
			title = "BOIL THE KETTLE"
			how = "SPACE TO LIFT IT JUST OFF THE BOIL: 195-205 F."
			_bar(ci, bar, (temp - 60.0) / 154.0, (200.0 - 60.0) / 154.0, 5.0 / 154.0)
			PixelFont.draw(ci, Vector2(x + 208, y + 23), "%dF" % int(temp), cream)
		"wait":
			title = st["title"]
			how = st["what"]
			_bar(ci, bar, step_t / float(st["secs"]), 2.0, 0.0)
		"stir":
			title = "STIR"
			how = "< > < > BREAK UP THE CRUST. (%d/6)" % stirs
		"steep":
			title = "STEEP FOUR MINUTES"
			how = "SPACE TO START PLUNGING AT 0:00."
			PixelFont.draw(ci, Vector2(x, y + 21), _clock(steep_left), cream, 2)
		"plunge":
			title = "PLUNGE"
			how = "HOLD SPACE TO PRESS. EASE OFF WHEN IT FIGHTS BACK."
			_bar(ci, Rect2(x, y + 24, 120, 5), pressure, 2.0, 0.0)
			ci.draw_rect(Rect2(x + 120 * 0.85, y + 22, 1, 9), Color(0.9, 0.3, 0.25))
			PixelFont.draw(ci, Vector2(x + 132, y + 23), "%d%%" % int(plunge * 100.0), cream)
		"pour":
			title = "POUR A CUP"
			how = "HOLD SPACE. LEAVE A LITTLE ROOM AT THE TOP."
			_bar(ci, bar, mug / 1.12, 0.88 / 1.12, 0.05 / 1.12)
	PixelFont.draw(ci, Vector2(x, y), "%d. %s" % [si + 1, title], cream)
	PixelFont.draw(ci, Vector2(x, y + 10), how, dim, 1, false)
	if feedback != "":
		PixelFont.draw(ci, Vector2(x, y + 38), feedback, good, 1, false)


func _bar(ci: CanvasItem, r: Rect2, v: float, mark: float, tol: float) -> void:
	ci.draw_rect(r, Color(0.2, 0.15, 0.25))
	if mark <= 1.0:
		ci.draw_rect(Rect2(r.position.x + (mark - tol) * r.size.x, r.position.y, maxf(1.0, tol * 2.0 * r.size.x), r.size.y), Color(0.35, 0.6, 0.45))
	ci.draw_rect(Rect2(r.position, Vector2(clampf(v, 0.0, 1.0) * r.size.x, r.size.y)), Color(0.85, 0.6, 0.4, 0.85))


func _draw_hub(ci: CanvasItem) -> void:
	var r := Rect2(104, 186, 272, 78)
	panel(ci, r, 0.86)
	for i in hub_items.size():
		var on := i == hub_sel
		var y := r.position.y + 7 + i * 11
		if on:
			ci.draw_rect(Rect2(r.position.x + 4, y - 2, r.size.x - 8, 10), Color(0.30, 0.24, 0.34, 0.9))
		PixelFont.draw(ci, Vector2(r.position.x + 10, y), hub_items[i]["label"], Color(1, 0.95, 0.85) if on else Color(0.72, 0.65, 0.72), 1, false)
	PixelFont.draw(ci, Vector2(r.position.x + 8, r.end.y - 10), "UP / DOWN  SPACE   E SIP", Color(0.6, 0.9, 0.7, 0.7), 1, false)


# ------------------------------------------------------------ sitting a while
func _draw_sit(ci: CanvasItem) -> void:
	var p := dawn
	var night := Color(0.05, 0.04, 0.09)
	var rim := Color(1.0, 0.66, 0.62, clampf((p - 0.35) * 1.4, 0.0, 0.8))
	# far ridges and the treeline outside
	Paint.hills(ci, 0, W, 40.0, 170, 30, 0.012, 1.3, Color(0.14, 0.10, 0.24).lerp(Color(0.44, 0.30, 0.52), p), 230, rim)
	Paint.hills(ci, 0, W, 300.0, 186, 14, 0.02, 4.0, Color(0.09, 0.07, 0.16).lerp(Color(0.26, 0.18, 0.32), p), 230, rim)
	for i in 30:
		Paint.pine(ci, i * 17.0 + Paint.h1(i) * 10.0, 200, 16.0 + Paint.h1(i + 9) * 22.0, Color(0.05, 0.04, 0.09).lerp(Color(0.13, 0.10, 0.18), p), rim)
	ci.draw_rect(Rect2(0, 198, W, 40), Color(0.06, 0.05, 0.08).lerp(Color(0.20, 0.22, 0.18), p))
	# dew-heavy grass catching light
	for i in 60:
		var gx := Paint.h1(i * 3.3) * W
		ci.draw_rect(Rect2(gx, 199 + Paint.h1(i) * 14.0, 1, 1), Color(1, 0.9, 0.9, 0.25 * p * (0.5 + 0.5 * sin(time + i))))
	# feeder hanging from the eave
	var top := Vector2(150, 30)
	var fp := top + Vector2.from_angle(PI * 0.5 + feeder_swing) * 70.0
	ci.draw_line(top, fp, Color(0.3, 0.3, 0.32), 1.0)
	Kit.fill(ci, PackedVector2Array([fp + Vector2(-12, 4), fp + Vector2(12, 4), fp + Vector2(0, -6)]), Color(0.18, 0.12, 0.10))
	ci.draw_rect(Rect2(fp.x - 8, fp.y + 4, 16, 12), Color(0.55, 0.65, 0.70, 0.5))
	ci.draw_rect(Rect2(fp.x - 7, fp.y + 9, 14, 7), Color(0.40, 0.32, 0.22))
	ci.draw_rect(Rect2(fp.x - 11, fp.y + 16, 22, 2), Color(0.18, 0.12, 0.10))
	for b in birds:
		var t: float = b["t"]
		var dur: float = b["dur"]
		var perch := fp + Vector2(9.0 * b["side"], 14.0)
		var from := perch + Vector2(140.0 * b["side"], -60.0)
		var pos := perch
		if t < 0.8:
			pos = from.lerp(perch, Paint.ease_out(t / 0.8))
		elif t > dur:
			pos = perch.lerp(from + Vector2(0, -40), (t - dur) / 1.6)
		elif fmod(t, 1.3) < 0.2:
			pos += Vector2(0, -1)
		var bc := Color(0.10, 0.08, 0.10)
		Paint.ellipse(ci, pos, 3.5, 2.5, bc)
		ci.draw_rect(Rect2(pos.x + (2.0 if b["side"] < 0 else -4.0), pos.y - 3, 2, 2), bc)
		ci.draw_rect(Rect2(pos.x - 1, pos.y + 1, 3, 1), Color(0.95, 0.92, 0.85) if b["c"] > 0.5 else Color(0.9, 0.5, 0.3))
	# window frame and the wall around it
	var wall := Color(0.12, 0.09, 0.16)
	var frame := Color(0.32, 0.21, 0.20).lerp(Color(0.48, 0.34, 0.30), p * 0.6)
	ci.draw_rect(Rect2(0, 0, W, 14), wall)
	ci.draw_rect(Rect2(0, 0, 26, H), wall)
	ci.draw_rect(Rect2(W - 26, 0, 26, H), wall)
	ci.draw_rect(Rect2(26, 14, W - 52, 6), frame)
	ci.draw_rect(Rect2(26, 14, 6, 214), frame)
	ci.draw_rect(Rect2(W - 32, 14, 6, 214), frame)
	ci.draw_rect(Rect2(W / 2.0 - 3, 14, 6, 214), frame)
	ci.draw_rect(Rect2(26, 116, W - 52, 4), frame)
	ci.draw_rect(Rect2(32, 20, 1, 208), rim)
	# sill, plant and the cat
	ci.draw_rect(Rect2(14, 224, W - 28, 10), frame.lightened(0.08))
	ci.draw_rect(Rect2(14, 224, W - 28, 1), Color(1.0, 0.8, 0.6, 0.4 + 0.4 * p))
	ci.draw_rect(Rect2(70, 208, 18, 16), Color(0.55, 0.30, 0.22))
	for i in 9:
		var a := -PI * 0.5 + (i - 4) * 0.3 + sin(time * 0.6 + i) * 0.03
		ci.draw_line(Vector2(79, 208), Vector2(79, 208) + Vector2.from_angle(a) * (12 + (i % 3) * 5), Color(0.25, 0.40, 0.24), 2.0)
	var br := 1.0 + 0.8 * sin(time * 1.3)
	var cat := Color(0.34, 0.29, 0.36)
	Paint.ellipse(ci, Vector2(300, 214 - br * 0.5), 26, 11 + br * 0.5, cat)
	Paint.ellipse(ci, Vector2(278, 216), 10, 8, cat)
	ci.draw_rect(Rect2(270, 206, 4, 4), cat)
	ci.draw_rect(Rect2(282, 206, 4, 4), cat)
	ci.draw_rect(Rect2(290, 203 - br * 0.5, 26, 1), rim)
	Paint.ellipse(ci, Vector2(326, 222), 12, 3, cat)
	# the table and the cup
	ci.draw_rect(Rect2(0, 234, W, 36), Color(0.20, 0.13, 0.12))
	ci.draw_rect(Rect2(0, 234, W, 2), Color(0.55, 0.36, 0.26))
	var k := Paint.ease_out(sip_k)
	var cup_base := Vector2(390, 262).lerp(Vector2(300, 250), k)
	if method != "swill":
		_draw_mug(ci, cup_base, 2.4 + 2.2 * k, mug)
	# a thought now and then
	if thought_t < 0.0:
		var a := clampf(-thought_t / 2.0, 0.0, 1.0) * clampf((9.0 + thought_t) / 2.0, 0.0, 1.0)
		PixelFont.draw_centered(ci, W / 2.0, 244, Thoughts.MORNING[thought], Color(1.0, 0.94, 0.86, 0.85 * a))
	var ha := 0.45 * (1.0 - smoothstep(6.0, 10.0, phase_t))
	PixelFont.draw_centered(ci, W / 2.0, 4, "E SIP     SPACE GET UP", Color(1, 1, 1, ha), 1, false)


# --------------------------------------------------- forecast & gauges tablet
func _draw_info(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.04, 0.55))
	var t := Rect2(52, 18, 376, 230)
	ci.draw_rect(t, Color(0.05, 0.05, 0.06))
	var sc := Rect2(t.position + Vector2(8, 8), t.size - Vector2(16, 16))
	ci.draw_rect(sc, Color(0.08, 0.10, 0.14))
	var g: Dictionary = Kit.GAUGES[info_river]
	var d := _day(info_river)
	var cream := Color(0.92, 0.95, 1.0)
	var dim := Color(0.65, 0.72, 0.82)
	var x := sc.position.x + 8
	var y := sc.position.y + 6
	# tabs
	for i in 2:
		var tr := Rect2(x + i * 74, y, 70, 11)
		ci.draw_rect(tr, Color(0.22, 0.32, 0.45) if i == info_tab else Color(0.12, 0.15, 0.20))
		PixelFont.draw_centered(ci, tr.get_center().x, tr.position.y + 3, ["FORECAST", "GAUGES"][i], cream if i == info_tab else dim, 1, false)
	var rname: String = Rivers.river(info_river)["name"]
	PixelFont.draw(ci, Vector2(sc.end.x - 8 - PixelFont.width("< " + rname + " >"), y + 3), "< " + rname + " >", Color(1.0, 0.85, 0.6), 1, false)
	y += 20
	if info_tab == 0:
		PixelFont.draw(ci, Vector2(x, y), g["town"], cream, 2)
		_sky_icon(ci, Vector2(x + 26, y + 40), d["sky"])
		PixelFont.draw(ci, Vector2(x + 64, y + 22), d["sky"], cream)
		PixelFont.draw(ci, Vector2(x + 64, y + 32), "HI %d   LO %d" % [d["hi"], d["lo"]], cream)
		PixelFont.draw(ci, Vector2(x + 64, y + 42), "WIND " + d["wind"], dim, 1, false)
		PixelFont.draw(ci, Vector2(x + 64, y + 51), "SUNRISE " + g["sunrise"], dim, 1, false)
		# hourly temps
		var hy := y + 72
		var hr: PackedInt32Array = d["hourly"]
		var lo := 999
		var hi := -999
		for v in hr:
			lo = mini(lo, v)
			hi = maxi(hi, v)
		for i in hr.size():
			var bx := x + i * 38
			var bh := 6.0 + (hr[i] - lo) / maxf(1.0, hi - lo) * 34.0
			ci.draw_rect(Rect2(bx + 8, hy + 44 - bh, 14, bh), Color(0.95, 0.65, 0.35, 0.75))
			PixelFont.draw_centered(ci, bx + 15, hy + 36 - bh, str(hr[i]), cream, 1, false)
			var hh := 5 + i
			PixelFont.draw_centered(ci, bx + 15, hy + 48, ("%dA" % hh) if hh < 12 else ("12P" if hh == 12 else "%dP" % (hh - 12)), dim, 1, false)
		PixelFont.draw(ci, Vector2(x, hy + 62), Kit.sky_note(d), Color(0.75, 0.95, 0.80), 1, false)
	else:
		PixelFont.draw(ci, Vector2(x, y), "USGS " + g["id"], dim, 1, false)
		PixelFont.draw(ci, Vector2(x, y + 9), g["site"], cream)
		var now: float = d["cfs"]
		PixelFont.draw(ci, Vector2(x, y + 22), "%d CFS" % int(now), cream, 2)
		var stc: Color = {"LOW": Color(0.95, 0.80, 0.45), "NORMAL": Color(0.55, 0.90, 0.60), "HIGH": Color(0.95, 0.50, 0.40)}[d["status"]]
		PixelFont.draw(ci, Vector2(x + 110, y + 26), d["status"] + "  (MEDIAN %d)" % int(d["median"]), stc)
		# hydrograph
		var gr := Rect2(x, y + 42, sc.size.x - 16, 88)
		ci.draw_rect(gr, Color(0.06, 0.07, 0.10))
		var series: PackedFloat32Array = d["series"]
		var mx := float(d["median"]) * 0.0
		for v in series:
			mx = maxf(mx, v)
		mx = maxf(mx, float(d["median"])) * 1.2
		var med_y := gr.end.y - float(d["median"]) / mx * gr.size.y
		var dx := 0.0
		while dx < gr.size.x:
			ci.draw_rect(Rect2(gr.position.x + dx, med_y, 3, 1), Color(0.6, 0.65, 0.75, 0.6))
			dx += 6.0
		var prev := Vector2.ZERO
		for i in series.size():
			var px := Vector2(gr.position.x + i / float(series.size() - 1) * gr.size.x, gr.end.y - series[i] / mx * gr.size.y)
			if i > 0:
				ci.draw_line(prev, px, Color(0.40, 0.70, 1.0), 2.0)
			prev = px
		ci.draw_circle(prev, 3, Color(1, 1, 1))
		PixelFont.draw(ci, Vector2(gr.position.x + 2, gr.end.y + 3), "7 DAYS AGO", dim, 1, false)
		PixelFont.draw(ci, Vector2(gr.end.x - PixelFont.width("NOW"), gr.end.y + 3), "NOW", dim, 1, false)
		PixelFont.draw(ci, Vector2(gr.position.x + 4, med_y - 7), "MEDIAN", dim, 1, false)
		PixelFont.draw(ci, Vector2(x, gr.end.y + 13), Kit.flow_note(d), Color(0.75, 0.95, 0.80), 1, false)
	PixelFont.draw(ci, Vector2(x, sc.end.y - 9), "< > RIVER   UP/DOWN TAB   E SIP   SPACE DONE", dim, 1, false)
	PixelFont.draw(ci, Vector2(sc.end.x - 8 - PixelFont.width("SIMULATED"), sc.end.y - 9), "SIMULATED", Color(0.5, 0.55, 0.62), 1, false)
	if method != "swill":
		_draw_mug(ci, Vector2(450, 262), 1.6, mug)


func _sky_icon(ci: CanvasItem, c: Vector2, sky_name: String) -> void:
	var sun := Color(1.0, 0.82, 0.40)
	var cloud := Color(0.80, 0.82, 0.88)
	match sky_name:
		"CLEAR":
			ci.draw_circle(c, 10, sun)
			for i in 8:
				var a := i * TAU / 8.0 + time * 0.2
				ci.draw_line(c + Vector2.from_angle(a) * 13.0, c + Vector2.from_angle(a) * 17.0, sun, 2.0)
		"HIGH OVERCAST":
			ci.draw_circle(c + Vector2(6, -6), 8, sun.darkened(0.2))
			Paint.ellipse(ci, c + Vector2(-2, 4), 16, 7, cloud)
			Paint.ellipse(ci, c + Vector2(-6, -1), 8, 7, cloud)
		"FLURRIES":
			Paint.ellipse(ci, c, 16, 7, cloud.darkened(0.1))
			Paint.ellipse(ci, c + Vector2(-4, -5), 8, 7, cloud.darkened(0.1))
			for i in 6:
				var dy := fmod(time * 8.0 + i * 5.0, 16.0)
				ci.draw_rect(Rect2(c.x - 12 + i * 5 + sin(time + i) * 2.0, c.y + 8 + dy, 1, 1), Color(1, 1, 1))
		"DRIZZLE":
			Paint.ellipse(ci, c, 16, 7, cloud.darkened(0.2))
			Paint.ellipse(ci, c + Vector2(-4, -5), 8, 7, cloud.darkened(0.2))
			for i in 5:
				var dy := fmod(time * 20.0 + i * 5.0, 14.0)
				ci.draw_rect(Rect2(c.x - 10 + i * 5, c.y + 8 + dy, 1, 3), Color(0.5, 0.7, 1.0))
		_:
			ci.draw_circle(c + Vector2(0, -4), 9, sun)
			for i in 3:
				ci.draw_rect(Rect2(c.x - 16, c.y + 2 + i * 5, 32, 2), Color(0.85, 0.85, 0.90, 0.8))


# --------------------------------------------------------------- the hat peg
func _draw_hats(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.04, 0.6))
	var r := Rect2(40, 28, 400, 214)
	ci.draw_rect(r, Color(0.22, 0.15, 0.14))
	for yy in range(int(r.position.y), int(r.end.y), 9):
		ci.draw_rect(Rect2(r.position.x, yy, r.size.x, 1), Color(0.18, 0.12, 0.11))
	ci.draw_rect(Rect2(r.position.x, r.position.y + 44, r.size.x, 6), Color(0.38, 0.26, 0.22))
	ci.draw_rect(Rect2(r.position.x, r.position.y + 124, r.size.x, 6), Color(0.38, 0.26, 0.22))
	PixelFont.draw_centered(ci, W / 2.0, r.position.y + 8, "WHICH HAT TODAY?", Color(1, 0.92, 0.82))
	for i in Kit.HATS.size():
		var row := i / 4
		var col := i % 4
		var on := i == hat_sel
		var peg := Vector2(r.position.x + 60 + col * 94, r.position.y + 50 + row * 80)
		ci.draw_rect(Rect2(peg.x - 2, peg.y - 2, 4, 8), Color(0.55, 0.40, 0.30))
		var lift := -6.0 if on else 0.0
		if on:
			Paint.glow(ci, peg + Vector2(0, 14), 30, Color(1.0, 0.8, 0.5, 0.25), 4)
		if Kit.HATS[i]["id"] == "none":
			PixelFont.draw_centered(ci, peg.x, peg.y + 14 + lift, "(BARE)", Color(0.8, 0.7, 0.65), 1, false)
		else:
			Kit.draw_hat(ci, peg + Vector2(0, 20 + lift), 3.2, Kit.HATS[i]["id"], 1.0, 1.0 if on else 0.75, Color(1.0, 0.85, 0.7, 0.6) if on else Color(0, 0, 0, 0))
		PixelFont.draw_centered(ci, peg.x, peg.y + 36, Kit.HATS[i]["name"], Color(1, 0.95, 0.85) if on else Color(0.65, 0.58, 0.60), 1, false)
	var h: Dictionary = Kit.HATS[hat_sel]
	panel(ci, Rect2(r.position.x + 8, r.end.y - 34, r.size.x - 16, 28), 0.85)
	PixelFont.draw(ci, Vector2(r.position.x + 16, r.end.y - 28), h["blurb"], Color(0.9, 0.84, 0.78), 1, false)
	PixelFont.draw(ci, Vector2(r.position.x + 16, r.end.y - 17), "< >  CHOOSE     SPACE  WEAR IT     ESC  BACK", Color(0.6, 0.9, 0.7, 0.8), 1, false)
