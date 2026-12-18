class_name Synth
extends Node
## All audio is synthesized at runtime so the prototype has zero assets:
## a dashboard radio playing three original "classic rock" riffs (band-limited
## to sound like an FM speaker), creek / kitchen ambience, birds, and casting
## sound effects. Swap in licensed tracks later via AudioStreamPlayers.

enum Mode { SILENT, KITCHEN, RADIO, CREEK }

const RATE := 22050.0

# Original riffs. riff: semitones above root per 16th step; -1 = mute, -2 = hold.
const SONGS := [
	{
		"station": "FM 101.3 KTRT", "title": "THE LOW ROADS - DRIFTWOOD HIGHWAY",
		"bpm": 112.0, "root": 82.41,
		"riff": [0, -2, 0, 12, 0, -2, 3, -2, 5, -2, 0, -1, 7, 5, 3, 0,
				 0, -2, 0, 12, 0, -2, 3, -2, 5, -2, 7, -2, 10, -2, 7, 5],
		"kick": "x.....x.x.......x.....x.x...x...",
		"snare": "....x.......x.......x.......x.x.",
	},
	{
		"station": "FM 94.5 WKDR", "title": "SILVER CANYON - MORNING ENGINE",
		"bpm": 126.0, "root": 110.0,
		"riff": [0, 0, 0, 0, 0, 0, 3, 5, 0, 0, 0, 0, 7, -2, 5, 3,
				 5, 5, 5, 5, 5, 5, 3, 0, -1, 0, 3, 5, 7, -2, 5, 3],
		"kick": "x...x...x...x...x...x...x...x.x.",
		"snare": "....x.......x.......x.......x...",
	},
	{
		"station": "FM 88.1 KBLU", "title": "JOHNNY TALLOW - SLOW WATER BLUES",
		"bpm": 84.0, "root": 98.0,
		"riff": [0, -2, 4, -2, 7, -2, 9, -2, 10, -2, 9, -2, 7, -2, 4, -2,
				 5, -2, 9, -2, 12, -2, 14, -2, 15, -2, 14, -2, 12, -2, 9, -2],
		"kick": "x.......x.......x.......x.....x.",
		"snare": "....x.......x.......x.......x...",
	},
	{"station": "AM 1340", "title": "...STATIC...", "kind": "static", "ghost": 2},
	{"station": "RADIO OFF", "title": "", "kind": "off"},
]

var mode: int = Mode.SILENT
var station := 0
var machine := 0.0
var grinder := 0.0
var reel_rate := 0.0
var master := 0.8
var calm_birds := false   # sitting by the river: more birdsong
var radio_vol := 0.8      # the dashboard volume knob
var parked := false       # radio on, engine off
var night := false        # the kitchen at midnight
var _clock_s := 0
var rain := 0.0           # rain on the roof / on the water, 0..1
var _rain_lp := 0.0
var _rain_lp2 := 0.0
var _drop := 0.0
var _drop_ph := 0.0
# kitchen: kettles, percolators, pours
var boil := 0.0           # 0 quiet .. 1 rolling boil
var perk := 0.0           # percolator: rate of the little burbles
var pour := 0.0           # water pouring
var whistle := 0.0        # the kettle whistle
var drip := 0.0           # drip machine gurgle
var _kind := ""
var _perk_acc := 0.0
var _pour_lp := 0.0
var _boil_lp := 0.0
var _wh_ph := 0.0
var _drip_acc := 0.0

var _player: AudioStreamPlayer
var _pb: AudioStreamGeneratorPlayback
var _t := 0.0
var _gain := 0.0
# radio
var _riff := PackedInt32Array()
var _kick := PackedByteArray()
var _snare := PackedByteArray()
var _root := 82.41
var _step_len := 0.13
var _song_t := 0.0
var _step := -1
var _note := -1
var _note_t := 0.0
var _freq := 82.41
var _ph_a := 0.0
var _ph_b := 0.0
var _ph_bass := 0.0
var _kick_t := 9.0
var _kick_ph := 0.0
var _snare_t := 9.0
var _hat_t := 9.0
var _static := 0.0
var _rlp := 0.0
var _rlp2 := 0.0
# ambience
var _brown := 0.0
var _n1 := 0.0
var _n2 := 0.0
var _bird_t := -1.0
var _bird_wait := 2.0
var _bird_n := 3
var _bird_f := 3000.0
var _bird_ph := 0.0
var _bird_vol := 1.0
var _pump_ph := 0.0
var _grind_ph := 0.0
var _mlp := 0.0
# fx
var _wh_t := 9.0
var _wh_lp := 0.0
var _wh_amt := 1.0
var _wh_len := 0.4
var _sp_t := 9.0
var _sp_lp := 0.0
var _sp_amt := 0.0
var _pl_t := 9.0
var _pl_ph := 0.0
var _pl_amt := 1.0
var _tk_t := 9.0
var _reel_acc := 0.0


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.25
	_player.stream = gen
	# Generators can't use the web 'sample' path; force streamed playback.
	_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_player)
	_player.play()
	_pb = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	_load_song(0)


# ---------------------------------------------------------------- public API
func set_mode(m: int) -> void:
	mode = m
	_gain = 0.0
	machine = 0.0
	grinder = 0.0
	boil = 0.0
	perk = 0.0
	pour = 0.0
	whistle = 0.0
	drip = 0.0
	reel_rate = 0.0
	calm_birds = false


func next_station() -> void:
	_load_song((station + 1) % SONGS.size())
	_static = 0.0 if _kind == "off" else 1.0


func radio_on() -> bool:
	return _kind != "off"


func song_info() -> Dictionary:
	return SONGS[station]


func is_tuning() -> bool:
	return _static > 0.2


func whoosh(amount := 1.0, length := 0.4) -> void:
	_wh_t = 0.0
	_wh_amt = amount
	_wh_len = length


func splash(amount := 0.5) -> void:
	_sp_t = 0.0
	_sp_amt = amount


func plip(amount := 1.0) -> void:
	_pl_t = 0.0
	_pl_amt = amount


func tick() -> void:
	_tk_t = 0.0


# ---------------------------------------------------------------- engine
func _load_song(i: int) -> void:
	station = i
	var s: Dictionary = SONGS[i]
	_kind = s.get("kind", "")
	if not s.has("riff"):
		s = SONGS[int(s.get("ghost", 0))]
	_riff = PackedInt32Array(s["riff"])
	_kick = _pattern(s["kick"])
	_snare = _pattern(s["snare"])
	_root = s["root"]
	_step_len = 60.0 / float(s["bpm"]) / 4.0
	_song_t = 0.0
	_step = -1
	_note = -1


func _pattern(p: String) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(32)
	for i in 32:
		out[i] = 1 if i < p.length() and p[i] == "x" else 0
	return out


func _process(delta: float) -> void:
	_static = maxf(0.0, _static - delta * 1.4)
	if _pb == null:
		return
	var n := _pb.get_frames_available()
	if n <= 0:
		return
	n = mini(n, 4096)
	var buf := PackedVector2Array()
	buf.resize(n)
	var inv := 1.0 / RATE
	var target := 0.0 if mode == Mode.SILENT else master
	for i in n:
		_t += inv
		_gain += (target - _gain) * 0.0003
		var s := 0.0
		if mode == Mode.RADIO:
			s = _radio(inv) * radio_vol * 1.25 + (0.0 if parked else _road())
		elif mode == Mode.CREEK:
			s = _creek(inv)
		elif mode == Mode.KITCHEN:
			s = _kitchen(inv)
		if rain > 0.01:
			s += _rain(inv)
		s = s * _gain + _fx(inv) * master
		s = clampf(s, -1.0, 1.0)
		buf[i] = Vector2(s, s)
	_pb.push_buffer(buf)


## Hiss for the sheet of it, and single drops ticking on the roof.
func _rain(inv: float) -> float:
	var n := randf() * 2.0 - 1.0
	_rain_lp += 0.18 * (n - _rain_lp)
	_rain_lp2 += 0.02 * (n - _rain_lp2)
	if randf() < rain * 0.0016:
		_drop = 0.25 + randf() * 0.35
		_drop_ph = 0.0
	_drop *= 0.9965
	_drop_ph += inv * (900.0 + randf() * 600.0)
	return (_rain_lp * 0.10 + _rain_lp2 * 0.25) * rain + sin(_drop_ph * TAU) * _drop * 0.05 * rain


func _radio(inv: float) -> float:
	if _kind == "off":
		return 0.0
	_song_t += inv
	var step := int(_song_t / _step_len) % 32
	if step != _step:
		_step = step
		var nv := _riff[step]
		if nv >= 0:
			_note = nv
			_note_t = 0.0
			_freq = _root * pow(2.0, nv / 12.0)
		elif nv == -1:
			_note = -1
		if _kick[step] == 1:
			_kick_t = 0.0
			_kick_ph = 0.0
		if _snare[step] == 1:
			_snare_t = 0.0
		if step % 2 == 0:
			_hat_t = 0.0
	_note_t += inv
	var g := 0.0
	if _note >= 0:
		_ph_a = fmod(_ph_a + _freq * inv, 1.0)
		_ph_b = fmod(_ph_b + _freq * 1.4983 * inv, 1.0)
		_ph_bass = fmod(_ph_bass + _freq * 0.5 * inv, 1.0)
		var env := 0.35 + 0.65 * exp(-_note_t * 5.0)
		var raw := (_ph_a * 2.0 - 1.0) + (_ph_b * 2.0 - 1.0) * 0.8
		g = tanh(raw * 3.0) * env * 0.3
		g += sin(_ph_bass * TAU) * 0.3 * env
	var d := 0.0
	if _kick_t < 0.4:
		_kick_ph += (45.0 + 110.0 * exp(-_kick_t * 35.0)) * inv
		d += sin(_kick_ph * TAU) * exp(-_kick_t * 9.0) * 0.7
		_kick_t += inv
	if _snare_t < 0.3:
		d += (randf() * 2.0 - 1.0) * exp(-_snare_t * 16.0) * 0.35
		_snare_t += inv
	if _hat_t < 0.06:
		d += (randf() * 2.0 - 1.0) * exp(-_hat_t * 70.0) * 0.1
		_hat_t += inv
	var x := g + d
	# little dashboard speaker: band-pass ~250 Hz .. 3 kHz
	_rlp += 0.58 * (x - _rlp)
	_rlp2 += 0.07 * (_rlp - _rlp2)
	var y := (_rlp - _rlp2) * 1.5
	if _kind == "static":
		# a dead AM station: hiss that breathes, a far-off song drifting in and out
		var fade := 0.5 + 0.5 * sin(_t * 0.31) * sin(_t * 0.13 + 1.0)
		_n1 += 0.5 * ((randf() * 2.0 - 1.0) - _n1)
		y = y * 0.18 * fade + _n1 * (0.22 - 0.08 * fade)
		if randf() < 0.0008:
			y += (randf() - 0.5) * 0.6
	if _static > 0.0:
		y = y * (1.0 - _static) + (randf() * 2.0 - 1.0) * _static * 0.3
	if randf() < 0.0003:
		y += (randf() - 0.5) * 0.3
	return y * 0.5


func _road() -> float:
	_brown = clampf(_brown + (randf() * 2.0 - 1.0) * 0.03, -1.0, 1.0) * 0.997
	return _brown * 0.12


func _creek(inv: float) -> float:
	var w := randf() * 2.0 - 1.0
	_brown = clampf(_brown + w * 0.04, -1.0, 1.0) * 0.998
	_n1 += 0.3 * (w - _n1)
	_n2 += 0.05 * (_n1 - _n2)
	var band := _n1 - _n2
	var m := 0.55 + 0.25 * sin(_t * 0.7) + 0.2 * sin(_t * 1.9 + 1.0) + 0.15 * sin(_t * 5.3)
	if calm_birds:
		return _brown * 0.26 + band * 0.5 * m + _birds(inv, 1.2, 4.5) * 1.3
	return _brown * 0.22 + band * 0.45 * m + _birds(inv, 3.0, 9.0)


func _kitchen(inv: float) -> float:
	var s := 0.0
	if night:
		# no birds at this hour: the fridge, and the clock on the wall
		s = sin(_t * TAU * 59.0) * 0.010 + sin(_t * TAU * 118.0) * 0.004
		var sec := int(_t)
		if sec != _clock_s:
			_clock_s = sec
			_pl_t = 0.0
			_pl_amt = 0.05
	else:
		s = _birds(inv, 1.5, 6.0) * 0.6 if calm_birds else _birds(inv, 5.0, 14.0) * 0.45
	if boil > 0.01:
		_boil_lp += 0.25 * ((randf() * 2.0 - 1.0) - _boil_lp)
		s += _boil_lp * boil * 0.12
		if randf() < boil * boil * 0.002:
			_pl_t = 0.0
			_pl_amt = 0.15 + 0.2 * boil
	if perk > 0.01:
		_perk_acc += inv * perk * 3.0
		if _perk_acc >= 1.0:
			_perk_acc = randf() * 0.3
			_pl_t = 0.0
			_pl_amt = 0.35
	if drip > 0.01:
		_drip_acc += inv * drip * 4.0
		if _drip_acc >= 1.0:
			_drip_acc = randf() * 0.6
			_pl_t = 0.0
			_pl_amt = 0.2
		_boil_lp += 0.08 * ((randf() * 2.0 - 1.0) - _boil_lp)
		s += _boil_lp * drip * 0.06 * (0.5 + 0.5 * sin(_t * 2.3))
	if pour > 0.01:
		_pour_lp += 0.4 * ((randf() * 2.0 - 1.0) - _pour_lp)
		s += _pour_lp * pour * 0.16 * (0.85 + 0.15 * sin(_t * 40.0))
	if whistle > 0.01:
		_wh_ph = fmod(_wh_ph + (1650.0 + 30.0 * sin(_t * 9.0)) * inv, 1.0)
		s += sin(_wh_ph * TAU) * whistle * 0.07
	if machine > 0.01:
		_pump_ph = fmod(_pump_ph + 50.0 * inv, 1.0)
		var sq := 1.0 if _pump_ph < 0.5 else -1.0
		_mlp += 0.08 * (sq - _mlp)
		s += (_mlp * 0.25 + (randf() * 2.0 - 1.0) * 0.06) * machine
	if grinder > 0.01:
		_grind_ph = fmod(_grind_ph + 140.0 * inv, 1.0)
		s += ((_grind_ph * 2.0 - 1.0) * 0.12 + (randf() * 2.0 - 1.0) * 0.12) * grinder
	return s


func _birds(inv: float, wait_min: float, wait_max: float) -> float:
	if _bird_t < 0.0:
		_bird_wait -= inv
		if _bird_wait <= 0.0:
			_bird_t = 0.0
			_bird_n = randi_range(2, 6)
			_bird_f = randf_range(2500.0, 4200.0)
			_bird_vol = randf_range(0.4, 1.0)
		return 0.0
	_bird_t += inv
	var slot := int(_bird_t / 0.13)
	if slot >= _bird_n:
		_bird_t = -1.0
		_bird_wait = randf_range(wait_min, wait_max)
		return 0.0
	var lt := _bird_t - slot * 0.13
	if lt > 0.07:
		return 0.0
	var f := _bird_f * (1.0 + 0.45 * (1.0 - lt / 0.07))
	_bird_ph = fmod(_bird_ph + f * inv, 1.0)
	return sin(_bird_ph * TAU) * sin(PI * lt / 0.07) * 0.05 * _bird_vol


func _fx(inv: float) -> float:
	var s := 0.0
	if _wh_t < _wh_len:
		var k := _wh_t / _wh_len
		_wh_lp += (0.015 + 0.18 * sin(PI * k)) * ((randf() * 2.0 - 1.0) - _wh_lp)
		s += _wh_lp * sin(PI * k) * 0.45 * _wh_amt
		_wh_t += inv
	if _sp_t < 0.5:
		_sp_lp += 0.3 * ((randf() * 2.0 - 1.0) - _sp_lp)
		s += _sp_lp * exp(-_sp_t * 9.0) * _sp_amt * 0.6
		_sp_t += inv
	if _pl_t < 0.15:
		_pl_ph += (300.0 + 700.0 * exp(-_pl_t * 40.0)) * inv
		s += sin(_pl_ph * TAU) * exp(-_pl_t * 25.0) * 0.3 * _pl_amt
		_pl_t += inv
	if reel_rate > 0.0:
		_reel_acc += reel_rate * inv
		if _reel_acc >= 1.0:
			_reel_acc -= 1.0
			_tk_t = 0.0
	if _tk_t < 0.008:
		s += (randf() * 2.0 - 1.0) * 0.18 * (1.0 - _tk_t / 0.008)
		_tk_t += inv
	return s
