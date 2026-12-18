extends GameScene
## The night before. His old tying desk, the lamp, the vise he left you. Read the
## hatch chart in his handwriting, page through his tying books, check the
## calendar and tomorrow's forecast, decide where you're going, and tie what
## you think the river will want. The flies you tie are in tomorrow's box.
## There's a text on the phone from your brother. It's three weeks old.

enum V { DESK, CHART, BOOK, CAL, PHONE, TIE, BED }

const MAX_TIE := 4

var view := V.DESK
var view_t := 0.0
var sel := 0
var items: Array = []
var river := 0
var date := {}
var queue: Array = []
var book_i := 0
var hook_i := 1
var tying: FlyTying = null
var tie_i := 0
var phone_sel := 0
var thought := 0
var thought_t := 8.0
var note := ""
var note_t := 0.0
var mouse_moved := false
var rng := RandomNumberGenerator.new()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_moved = true


func _ready() -> void:
	rng.randomize()
	make_fg()
	var st := game_state()
	river = int(st.get("river", 0))
	date = st.get("date", Season.tomorrow())
	if not st.has("tied"):
		st["tied"] = {}
	if synth():
		synth().set_mode(Synth.Mode.KITCHEN)
		synth().night = true
	thought = rng.randi() % Thoughts.NIGHT.size()
	_build()
	var dev: Dictionary = st.get("dev", {})
	match dev.get("nview", ""):
		"chart": _open(V.CHART)
		"book":
			book_i = 1
			_open(V.BOOK)
		"cal": _open(V.CAL)
		"phone": _open(V.PHONE)
		"tie":
			queue = [{"id": "bwo_dry", "hook": 20}]
			tying = FlyTying.new(Bugs.fly("bwo_dry"), 20, 0.7)
			for i in int(dev.get("tstep", "0")):
				tying.si += 1
				tying.reveal = float(tying.si - 1) / float(tying._mat_count()) * 0.96
			tying._enter()
			_open(V.TIE)


func _build() -> void:
	var st := game_state()
	items = [
		{"id": "chart", "label": "THE HATCH CHART ON THE WALL"},
		{"id": "book", "label": "HIS TYING BOOKS"},
		{"id": "cal", "label": "THE CALENDAR"},
		{"id": "phone", "label": "THE PHONE" + ("  (1 UNREAD)" if not st.has("reached_out") else "")},
		{"id": "tie", "label": "SIT DOWN AT THE VISE  (%d ON THE LIST)" % queue.size()},
		{"id": "bed", "label": "GO TO BED"},
	]
	sel = clampi(sel, 0, items.size() - 1)


func _river_id() -> String:
	return Rivers.river(river)["id"]


func _month() -> int:
	return int(date["month"])


func _set_river(i: int) -> void:
	river = (i + 3) % 3
	game_state()["river"] = river
	game_state()["spot"] = 0


func _set_date(d: Dictionary) -> void:
	var old_m := _month()
	date = d
	game_state()["date"] = d
	if _month() != old_m:
		game_state()["day"] = Kit.make_day(rng, _month())


func _open(v: int) -> void:
	view = v
	view_t = 0.0


# =================================================================== update
func _process(delta: float) -> void:
	time += delta
	view_t += delta
	note_t = maxf(0.0, note_t - delta)
	thought_t -= delta
	if thought_t <= -10.0:
		thought = (thought + 1) % Thoughts.NIGHT.size()
		thought_t = rng.randf_range(14.0, 22.0)
	var back := Input.is_action_just_pressed("back") and view_t > 0.3
	match view:
		V.DESK:
			_desk()
		V.CHART:
			if Input.is_action_just_pressed("left"):
				_set_river(river - 1)
			elif Input.is_action_just_pressed("right"):
				_set_river(river + 1)
			elif back or (Input.is_action_just_pressed("act") and view_t > 0.3):
				_open(V.DESK)
		V.BOOK:
			_book(back)
		V.CAL:
			if Input.is_action_just_pressed("left"):
				_set_date(Season.shift_days(date, -7))
			elif Input.is_action_just_pressed("right"):
				_set_date(Season.shift_days(date, 7))
			elif back or (Input.is_action_just_pressed("act") and view_t > 0.3):
				_open(V.DESK)
		V.PHONE:
			_phone(back)
		V.TIE:
			_tie(delta)
		V.BED:
			if view_t > 4.5:
				var st := game_state()
				st["dawn"] = 0.12
				if synth():
					synth().night = false
				done.emit("morning")
	fg.queue_redraw()


func _desk() -> void:
	if Input.is_action_just_pressed("up"):
		sel = (sel + items.size() - 1) % items.size()
	elif Input.is_action_just_pressed("down"):
		sel = (sel + 1) % items.size()
	var mp := get_global_mouse_position()
	for i in items.size():
		if Rect2(110, 186 + i * 11 - 2, 260, 10).has_point(mp) and mouse_moved:
			sel = i
	if not (Input.is_action_just_pressed("act") and view_t > 0.3):
		return
	match items[sel]["id"]:
		"chart": _open(V.CHART)
		"book": _open(V.BOOK)
		"cal": _open(V.CAL)
		"phone":
			phone_sel = 0
			_open(V.PHONE)
		"tie":
			if queue.is_empty():
				note = "NOTHING ON THE LIST. PICK PATTERNS FROM HIS BOOKS FIRST."
				note_t = 3.0
			else:
				tie_i = 0
				tying = FlyTying.new(Bugs.fly(queue[0]["id"]), int(queue[0]["hook"]), float(game_state().get("calm", 0.6)))
				_open(V.TIE)
		"bed":
			if game_state().get("tied", {}).is_empty():
				note = "THE VISE CAN WAIT. IT ALWAYS WAITS."
				note_t = 3.0
			_open(V.BED)


func _hooks(f: Dictionary) -> Array:
	var h: int = f["hook"]
	return [clampi(h - 2, 2, 24), h, clampi(h + 2, 2, 24)]


func _book(back: bool) -> void:
	var f: Dictionary = Bugs.FLIES[book_i]
	if Input.is_action_just_pressed("left"):
		book_i = (book_i + Bugs.FLIES.size() - 1) % Bugs.FLIES.size()
		hook_i = 1
		if synth(): synth().whoosh(0.03, 0.3)
	elif Input.is_action_just_pressed("right"):
		book_i = (book_i + 1) % Bugs.FLIES.size()
		hook_i = 1
		if synth(): synth().whoosh(0.03, 0.3)
	elif Input.is_action_just_pressed("up"):
		hook_i = maxi(0, hook_i - 1)
	elif Input.is_action_just_pressed("down"):
		hook_i = mini(2, hook_i + 1)
	elif Input.is_action_just_pressed("act") and view_t > 0.3:
		for q in queue:
			if q["id"] == f["id"]:
				queue.erase(q)
				_build()
				return
		if queue.size() >= MAX_TIE:
			note = "FOUR IS PLENTY. IT'S LATE."
			note_t = 2.5
			return
		queue.append({"id": f["id"], "hook": _hooks(f)[hook_i]})
		_build()
	elif back:
		_open(V.DESK)


func _phone(back: bool) -> void:
	var st := game_state()
	if Input.is_action_just_pressed("left"):
		_set_river(river - 1)
	elif Input.is_action_just_pressed("right"):
		_set_river(river + 1)
	elif not st.has("reached_out") and Input.is_action_just_pressed("up"):
		phone_sel = maxi(0, phone_sel - 1)
	elif not st.has("reached_out") and Input.is_action_just_pressed("down"):
		phone_sel = mini(2, phone_sel + 1)
	elif Input.is_action_just_pressed("act") and view_t > 0.3:
		if not st.has("reached_out"):
			st["reached_out"] = ["fine", "invite", "left"][phone_sel]
			if synth(): synth().tick()
			_build()
		else:
			_open(V.DESK)
	elif back:
		_open(V.DESK)


func _tie(delta: float) -> void:
	var res := tying.update(delta, synth())
	if res == "cancel":
		tying = null
		_open(V.DESK)
		return
	if res == "done":
		var q: Dictionary = queue[tie_i]
		game_state()["tied"][q["id"]] = {"hook": q["hook"], "q": tying.quality}
		tie_i += 1
		if tie_i >= queue.size():
			queue.clear()
			tying = null
			_build()
			note = "IN THE BOX FOR TOMORROW."
			note_t = 3.0
			_open(V.DESK)
		else:
			tying = FlyTying.new(Bugs.fly(queue[tie_i]["id"]), int(queue[tie_i]["hook"]), float(game_state().get("calm", 0.6)))


# ================================================================== drawing
func _draw_fg() -> void:
	var ci := fg
	if view == V.TIE and tying:
		tying.draw(ci)
		return
	_draw_room(ci)
	match view:
		V.DESK: _draw_menu(ci)
		V.CHART: _draw_chart(ci)
		V.BOOK: _draw_book(ci)
		V.CAL: _draw_cal(ci)
		V.PHONE: _draw_phone(ci)
		V.BED:
			var a := clampf(view_t / 3.0, 0.0, 1.0)
			ci.draw_rect(Rect2(0, 0, W, H), Color(0.01, 0.01, 0.02, a))
			if view_t > 1.0:
				PixelFont.draw_centered(ci, W / 2.0, 130, "YOU LIE THERE A WHILE.", Color(1, 0.92, 0.85, clampf((view_t - 1.0) / 1.5, 0.0, 1.0) * (1.0 - clampf(view_t - 3.6, 0.0, 1.0))))
	if note_t > 0.0:
		PixelFont.draw_centered(ci, W / 2.0, 6, note, Color(1, 0.92, 0.82, minf(1.0, note_t)))


func _draw_room(ci: CanvasItem) -> void:
	var lamp := Vector2(400, 96)
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.08, 0.06, 0.07))
	for x in range(0, int(W), 22):
		ci.draw_rect(Rect2(x, 0, 1, 170), Color(0.06, 0.045, 0.055))
	# the window: night, a few stars, a porch light down the road
	var win := Rect2(26, 18, 120, 92)
	ci.draw_rect(win, Color(0.03, 0.04, 0.09))
	for i in 26:
		var p := win.position + Vector2(Paint.h1(i * 3.1) * win.size.x, Paint.h1(i * 7.3) * win.size.y * 0.6)
		ci.draw_rect(Rect2(p.floor(), Vector2(1, 1)), Color(1, 1, 1, 0.25 + 0.35 * Paint.h1(i + floorf(time * 0.5))))
	Paint.hills(ci, int(win.position.x), int(win.end.x), 60.0, 92, 10, 0.03, 1.0, Color(0.02, 0.02, 0.04), win.end.y)
	ci.draw_circle(win.position + Vector2(92, 74), 1.5, Color(1.0, 0.75, 0.4))
	Paint.glow(ci, win.position + Vector2(92, 74), 8, Color(1.0, 0.7, 0.4, 0.2), 3)
	var wood := Color(0.20, 0.13, 0.11)
	ci.draw_rect(Rect2(win.position.x - 3, win.position.y - 3, win.size.x + 6, 3), wood)
	ci.draw_rect(Rect2(win.position.x - 3, win.end.y, win.size.x + 6, 4), wood)
	ci.draw_rect(Rect2(win.position.x - 3, win.position.y, 3, win.size.y), wood)
	ci.draw_rect(Rect2(win.end.x, win.position.y, 3, win.size.y), wood)
	ci.draw_rect(Rect2(win.position.x + win.size.x / 2 - 1, win.position.y, 2, win.size.y), wood)
	# his hatch chart, pinned up, yellowed
	var ch := Rect2(166, 20, 78, 60)
	ci.draw_rect(ch, Color(0.62, 0.56, 0.42))
	for i in 7:
		ci.draw_line(Vector2(ch.position.x + 4, ch.position.y + 10 + i * 7), Vector2(ch.end.x - 4, ch.position.y + 10 + i * 7), Color(0.40, 0.34, 0.26, 0.6))
	for i in 12:
		if Paint.h1(i * 1.7) > 0.45:
			ci.draw_rect(Rect2(ch.position.x + 6 + i * 5.6, ch.position.y + 12 + int(Paint.h1(i) * 6) * 7, 4, 3), Color(0.30, 0.25, 0.20, 0.8))
	ci.draw_circle(ch.position + Vector2(39, 2), 1.5, Color(0.8, 0.2, 0.2))
	# the calendar
	var cal := Rect2(262, 22, 50, 58)
	ci.draw_rect(cal, Color(0.85, 0.83, 0.78))
	ci.draw_rect(Rect2(cal.position, Vector2(cal.size.x, 12)), Color(0.55, 0.20, 0.18))
	PixelFont.draw_centered(ci, cal.get_center().x, cal.position.y + 3, Season.MON[_month() - 1], Color(1, 1, 1), 1, false)
	PixelFont.draw_centered(ci, cal.get_center().x, cal.position.y + 22, str(int(date["day"])), Color(0.2, 0.18, 0.18), 3)
	ci.draw_arc(cal.get_center() + Vector2(0, 8), 13, 0, TAU, 20, Color(0.8, 0.15, 0.15, 0.8), 1.0)
	# a photo: two figures by water, a long time ago
	var ph := Rect2(330, 30, 40, 32)
	ci.draw_rect(Rect2(ph.position - Vector2(2, 2), ph.size + Vector2(4, 4)), Color(0.30, 0.22, 0.16))
	ci.draw_rect(ph, Color(0.55, 0.50, 0.42))
	ci.draw_rect(Rect2(ph.position.x, ph.position.y + 20, ph.size.x, 12), Color(0.40, 0.44, 0.46))
	ci.draw_rect(Rect2(ph.position.x + 13, ph.position.y + 9, 4, 14), Color(0.20, 0.18, 0.16))
	ci.draw_rect(Rect2(ph.position.x + 13, ph.position.y + 6, 4, 4), Color(0.20, 0.18, 0.16))
	ci.draw_rect(Rect2(ph.position.x + 21, ph.position.y + 14, 3, 9), Color(0.20, 0.18, 0.16))
	ci.draw_rect(Rect2(ph.position.x + 21, ph.position.y + 11, 3, 3), Color(0.20, 0.18, 0.16))
	# lamp light
	Paint.glow(ci, Vector2(300, 170), 170, Color(1.0, 0.72, 0.42, 0.22), 8)
	# the desk
	ci.draw_rect(Rect2(0, 168, W, 102), Color(0.22, 0.14, 0.10))
	ci.draw_rect(Rect2(0, 168, W, 3), Color(0.45, 0.30, 0.20))
	# books
	var cols := [Color(0.30, 0.20, 0.16), Color(0.18, 0.26, 0.22), Color(0.40, 0.30, 0.18), Color(0.22, 0.20, 0.30)]
	for i in 4:
		ci.draw_rect(Rect2(40 + i * 2, 160 - i * 6, 70 - i * 6, 6), cols[i])
		ci.draw_rect(Rect2(40 + i * 2, 160 - i * 6, 70 - i * 6, 1), cols[i].lightened(0.3))
	# the vise and a hook in it
	ci.draw_rect(Rect2(236, 140, 4, 30), Color(0.36, 0.36, 0.40))
	ci.draw_rect(Rect2(228, 166, 20, 4), Color(0.30, 0.30, 0.34))
	Kit.fill(ci, PackedVector2Array([Vector2(236, 142), Vector2(244, 132), Vector2(248, 134), Vector2(240, 144)]), Color(0.50, 0.50, 0.55))
	ci.draw_line(Vector2(246, 132), Vector2(258, 131), Color(0.75, 0.75, 0.80), 1.0)
	# thread spools
	var sp := [Color(0.85, 0.2, 0.18), Color(0.15, 0.15, 0.15), Color(0.55, 0.45, 0.30), Color(0.40, 0.50, 0.30), Color(0.9, 0.85, 0.6)]
	for i in sp.size():
		ci.draw_rect(Rect2(290 + i * 8, 158, 6, 10), sp[i])
		ci.draw_rect(Rect2(289 + i * 8, 157, 8, 2), Color(0.8, 0.75, 0.65))
	# feathers in a cup
	ci.draw_rect(Rect2(140, 152, 12, 16), Color(0.45, 0.42, 0.40))
	for i in 5:
		ci.draw_line(Vector2(144 + i * 2, 152), Vector2(138 + i * 5, 130 + Paint.h1(i) * 8.0), [Color(0.6, 0.45, 0.3), Color(0.5, 0.5, 0.55), Color(0.75, 0.6, 0.4)][i % 3], 2.0)
	# the phone, face down; a cold mug
	ci.draw_rect(Rect2(176, 162, 26, 6), Color(0.05, 0.05, 0.06))
	if not game_state().has("reached_out") and fmod(time, 6.0) < 0.15:
		ci.draw_rect(Rect2(176, 167, 26, 1), Color(0.5, 0.7, 1.0, 0.6))
	ci.draw_rect(Rect2(440, 152, 12, 16), Color(0.75, 0.42, 0.30))
	ci.draw_arc(Vector2(453, 160), 3, -PI * 0.5, PI * 0.5, 8, Color(0.75, 0.42, 0.30), 1.5)
	# the fly box, open: what's tied so far
	var fb := Rect2(352, 158, 44, 12)
	ci.draw_rect(fb, Color(0.70, 0.70, 0.72))
	ci.draw_rect(Rect2(fb.position.x + 2, fb.position.y + 2, fb.size.x - 4, fb.size.y - 4), Color(0.85, 0.85, 0.82))
	var n := 0
	for id in game_state().get("tied", {}):
		var f := Bugs.fly(id)
		ci.draw_rect(Rect2(fb.position.x + 4 + n * 10, fb.position.y + 4, 4, 3), f["body"])
		n += 1
	# lamp
	ci.draw_line(Vector2(456, 168), Vector2(440, 110), Color(0.12, 0.12, 0.14), 2.0)
	ci.draw_line(Vector2(440, 110), lamp, Color(0.12, 0.12, 0.14), 2.0)
	Kit.fill(ci, PackedVector2Array([lamp + Vector2(-12, 0), lamp + Vector2(6, -6), lamp + Vector2(10, 6), lamp + Vector2(-4, 12)]), Color(0.15, 0.20, 0.16))
	Paint.glow(ci, lamp + Vector2(-2, 10), 30, Color(1.0, 0.85, 0.55, 0.4), 4)
	# header
	PixelFont.draw(ci, Vector2(158, 92), "THE NIGHT BEFORE", Color(1, 0.92, 0.82), 2)
	PixelFont.draw(ci, Vector2(158, 108), "TOMORROW: " + Season.date_text(date), Color(0.85, 0.78, 0.70), 1, false)
	PixelFont.draw(ci, Vector2(158, 117), "THE %s, %s" % [Rivers.river(river)["name"], Rivers.river(river)["where"]], Color(0.85, 0.78, 0.70), 1, false)
	if view == V.DESK and thought_t < 0.0:
		var a := clampf(-thought_t / 2.0, 0.0, 1.0) * clampf((10.0 + thought_t) / 2.0, 0.0, 1.0)
		PixelFont.draw(ci, Vector2(158, 132), Thoughts.NIGHT[thought], Color(1.0, 0.95, 0.88, 0.85 * a), 1, false)


func _draw_menu(ci: CanvasItem) -> void:
	var r := Rect2(104, 180, 272, 78)
	panel(ci, r, 0.86)
	for i in items.size():
		var on := i == sel
		var y := r.position.y + 6 + i * 11
		if on:
			ci.draw_rect(Rect2(r.position.x + 4, y - 2, r.size.x - 8, 10), Color(0.30, 0.24, 0.30, 0.9))
		PixelFont.draw(ci, Vector2(r.position.x + 10, y), items[i]["label"], Color(1, 0.95, 0.85) if on else Color(0.72, 0.65, 0.70), 1, false)
	PixelFont.draw(ci, Vector2(r.position.x + 10, r.end.y - 9), "UP / DOWN   SPACE", Color(0.6, 0.9, 0.7, 0.6), 1, false)


func _paper(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.02, 0.6))
	ci.draw_rect(Rect2(r.position + Vector2(3, 3), r.size), Color(0, 0, 0, 0.4))
	ci.draw_rect(r, Color(0.80, 0.74, 0.58))
	for i in 30:
		ci.draw_rect(Rect2(r.position + Vector2(Paint.h1(i * 2.1) * r.size.x, Paint.h1(i * 4.3) * r.size.y), Vector2(2, 1)), Color(0.6, 0.52, 0.38, 0.3))


func _draw_chart(ci: CanvasItem) -> void:
	var r := Rect2(30, 14, 420, 240)
	_paper(ci, r)
	var ink := Color(0.22, 0.18, 0.15)
	var pencil := Color(0.35, 0.32, 0.30)
	var rid := _river_id()
	PixelFont.draw(ci, r.position + Vector2(12, 10), "< THE %s >" % Rivers.river(river)["name"], ink, 2)
	PixelFont.draw(ci, r.position + Vector2(12, 26), "HATCHES BY MONTH. HIS HANDWRITING.", pencil, 1, false)
	# which bugs this river ever sees
	var bugs: Array = []
	for m in range(1, 13):
		for b in Season.chart(rid, m):
			if not bugs.has(b):
				bugs.append(b)
	var gx := r.position.x + 132
	var gy := r.position.y + 44
	var cw := 21.0
	for m in 12:
		PixelFont.draw_centered(ci, gx + m * cw + cw / 2, gy, Season.MON[m], ink if m + 1 == _month() else pencil, 1, false)
	var mc := gx + (_month() - 1) * cw
	ci.draw_rect(Rect2(mc, gy - 3, cw, 12 + bugs.size() * 16), Color(0.8, 0.2, 0.15, 0.12))
	ci.draw_rect(Rect2(mc, gy - 3, cw, 12 + bugs.size() * 16), Color(0.75, 0.18, 0.14, 0.7), false, 1.0)
	for i in bugs.size():
		var b: String = bugs[i]
		var y := gy + 12 + i * 16
		PixelFont.draw(ci, Vector2(r.position.x + 12, y + 2), Bugs.BUGS[b]["name"], ink, 1, false)
		PixelFont.draw(ci, Vector2(r.position.x + 98, y + 2), Season.size_text(b), pencil, 1, false)
		for m in 12:
			var s := int(Season.chart(rid, m + 1).get(b, 0))
			if s > 0:
				var x := gx + m * cw + 2
				for k in s * 3:
					ci.draw_line(Vector2(x + k * 2, y + 8), Vector2(x + k * 2 + 3, y + 1), Color(pencil.r, pencil.g, pencil.b, 0.45 + 0.15 * s), 1.0)
	var notes: Array = Season.DAD_NOTES[rid]
	var ny := r.end.y - 40
	for i in notes.size():
		PixelFont.draw(ci, Vector2(r.position.x + 12, ny + i * 10), "- " + notes[i], Color(0.30, 0.28, 0.45), 1, false)
	PixelFont.draw(ci, Vector2(r.end.x - 160, r.position.y + 12), "< > ANOTHER RIVER   ESC", pencil, 1, false)


func _draw_book(ci: CanvasItem) -> void:
	var r := Rect2(22, 18, 436, 236)
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.02, 0.6))
	ci.draw_rect(Rect2(r.position + Vector2(3, 3), r.size), Color(0, 0, 0, 0.4))
	ci.draw_rect(r, Color(0.86, 0.82, 0.70))
	ci.draw_rect(Rect2(r.get_center().x - 1, r.position.y, 2, r.size.y), Color(0.65, 0.60, 0.50))
	var ink := Color(0.20, 0.17, 0.15)
	var f: Dictionary = Bugs.FLIES[book_i]
	var lp := r.position + Vector2(14, 12)
	PixelFont.draw(ci, lp, f["name"], ink, 2)
	PixelFont.draw(ci, lp + Vector2(0, 16), ["DRY FLY", "STREAMER", "NYMPH"][int(f["method"])], Color(0.45, 0.40, 0.35), 1, false)
	var tex := Bugs.tex("fly_" + f["id"])
	if tex:
		ci.draw_set_transform(lp + Vector2(18, 28), 0.0, Vector2(4, 4))
		ci.draw_texture(tex, Vector2.ZERO)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var m: Array = f["match"]
	var imit := "ATTRACTOR / SEARCHING PATTERN"
	if m.size() > 0:
		var names: Array = []
		for b in m:
			names.append(Bugs.BUGS[b]["name"])
		imit = "IMITATES: " + ", ".join(names)
	PixelFont.draw(ci, lp + Vector2(0, 182), imit, ink, 1, false)
	# right page: recipe, sizes, his note
	var rp := Vector2(r.get_center().x + 14, r.position.y + 12)
	PixelFont.draw(ci, rp, "RECIPE", ink)
	var rec: Array = Season.RECIPES.get(f["kind"], [])
	for i in rec.size():
		PixelFont.draw(ci, rp + Vector2(0, 14 + i * 10), rec[i], Color(0.30, 0.27, 0.24), 1, false)
	var hooks := _hooks(f)
	PixelFont.draw(ci, rp + Vector2(0, 70), "HOOK SIZE (UP/DOWN)", ink)
	for i in 3:
		var on := i == hook_i
		var hx := rp.x + i * 40
		if on:
			ci.draw_rect(Rect2(hx - 3, rp.y + 82, 34, 12), Color(0.55, 0.45, 0.35, 0.35))
		PixelFont.draw(ci, Vector2(hx, rp.y + 85), "#%d" % hooks[i], ink if on else Color(0.5, 0.45, 0.4), 1, false)
	# what the chart says about tomorrow
	var c := Season.chart(_river_id(), _month())
	var fits := ""
	for b in m:
		if c.has(b):
			fits = "%s ON THE %s IN %s: %s" % [Bugs.BUGS[b]["name"], Rivers.river(river)["name"], Season.MONTHS[_month() - 1], Season.size_text(b)]
			break
	var fl := _wrap(fits if fits != "" else "NOT ON TOMORROW'S CHART.", 44)
	for i in fl.size():
		PixelFont.draw(ci, rp + Vector2(0, 100 + i * 9), fl[i], Color(0.25, 0.35, 0.25) if fits != "" else Color(0.45, 0.40, 0.35), 1, false)
	var dn: String = Season.BOOK_NOTES.get(f["id"], "")
	if dn != "":
		PixelFont.draw(ci, rp + Vector2(0, 124), "IN PENCIL:", Color(0.30, 0.28, 0.45), 1, false)
		PixelFont.draw(ci, rp + Vector2(0, 134), "'" + dn + "'", Color(0.30, 0.28, 0.45), 1, false)
	var queued := false
	for q in queue:
		if q["id"] == f["id"]:
			queued = true
	var tied: Dictionary = game_state().get("tied", {})
	var status := "ON TONIGHT'S LIST. SPACE TO TAKE IT OFF." if queued else "SPACE: ADD TO TONIGHT'S LIST  (%d/%d)" % [queue.size(), MAX_TIE]
	if tied.has(f["id"]):
		status = "ALREADY TIED ONE (#%d). " % int(tied[f["id"]]["hook"]) + status
	PixelFont.draw(ci, rp + Vector2(0, 166), status, Color(0.25, 0.20, 0.18), 1, false)
	PixelFont.draw(ci, rp + Vector2(0, 210), "< > TURN THE PAGE   ESC", Color(0.45, 0.40, 0.35), 1, false)
	PixelFont.draw(ci, Vector2(r.end.x - 30, r.end.y - 12), "%d" % (book_i + 1), Color(0.45, 0.40, 0.35), 1, false)


func _draw_cal(ci: CanvasItem) -> void:
	var r := Rect2(110, 20, 260, 230)
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.02, 0.6))
	ci.draw_rect(r, Color(0.88, 0.86, 0.82))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 26)), Color(0.55, 0.20, 0.18))
	PixelFont.draw_centered(ci, r.get_center().x, r.position.y + 8, Season.MONTHS[_month() - 1], Color(1, 1, 1), 2)
	PixelFont.draw_centered(ci, r.get_center().x, r.position.y + 40, Season.date_text(date), Color(0.25, 0.2, 0.2))
	PixelFont.draw_centered(ci, r.get_center().x, r.position.y + 66, str(int(date["day"])), Color(0.25, 0.2, 0.2), 4)
	ci.draw_arc(Vector2(r.get_center().x, r.position.y + 75), 22, 0, TAU, 32, Color(0.8, 0.15, 0.15, 0.8), 1.5)
	var c := Season.chart(_river_id(), _month())
	var parts: Array = []
	for b in c:
		parts.append(Bugs.BUGS[b]["name"] + ("" if int(c[b]) < 3 else " (HEAVY)"))
	PixelFont.draw_centered(ci, r.get_center().x, r.position.y + 120, "ON THE %s THIS TIME OF YEAR:" % Rivers.river(river)["name"], Color(0.35, 0.3, 0.3), 1, false)
	for i in parts.size():
		PixelFont.draw_centered(ci, r.get_center().x, r.position.y + 132 + i * 10, parts[i], Color(0.25, 0.2, 0.2), 1, false)
	if Season.winter(_month()):
		PixelFont.draw_centered(ci, r.get_center().x, r.position.y + 180, "COLD. SHORT DAYS. MOSTLY YOU AND THE RIVER.", Color(0.35, 0.3, 0.3), 1, false)
	PixelFont.draw_centered(ci, r.get_center().x, r.end.y - 14, "< > ANOTHER WEEK   ESC", Color(0.45, 0.4, 0.4), 1, false)


func _draw_phone(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.02, 0.6))
	var r := Rect2(160, 8, 160, 254)
	ci.draw_rect(r, Color(0.03, 0.03, 0.04))
	var sc := Rect2(r.position + Vector2(6, 10), r.size - Vector2(12, 20))
	ci.draw_rect(sc, Color(0.06, 0.08, 0.12))
	var x := sc.position.x + 6
	var y := sc.position.y + 6
	var white := Color(0.92, 0.95, 1.0)
	var dim := Color(0.62, 0.68, 0.78)
	PixelFont.draw(ci, Vector2(x, y), "11:48 PM", dim, 1, false)
	# tomorrow's forecast for where you're going
	var days: Array = game_state().get("day", [])
	var d: Dictionary = days[river] if days.size() > river else {}
	var g: Dictionary = Kit.GAUGES[river]
	PixelFont.draw(ci, Vector2(x, y + 14), "< " + g["town"] + " >", white)
	if not d.is_empty():
		PixelFont.draw(ci, Vector2(x, y + 26), "TOMORROW: " + d["sky"], white, 1, false)
		PixelFont.draw(ci, Vector2(x, y + 35), "HI %d  LO %d  %s" % [d["hi"], d["lo"], d["wind"]], dim, 1, false)
		PixelFont.draw(ci, Vector2(x, y + 47), "RIVER: %d CFS, %s" % [int(d["cfs"]), d["status"]], white, 1, false)
		PixelFont.draw(ci, Vector2(x, y + 56), "(USGS %s)" % g["id"], dim, 1, false)
	ci.draw_line(Vector2(sc.position.x, y + 70), Vector2(sc.end.x, y + 70), Color(0.2, 0.25, 0.3), 1.0)
	# the message
	var my := y + 78
	PixelFont.draw(ci, Vector2(x, my), "YOUR BROTHER", white)
	PixelFont.draw(ci, Vector2(x, my + 10), "3 WEEKS AGO", dim, 1, false)
	var bub := Rect2(x, my + 22, 118, 30)
	ci.draw_rect(bub, Color(0.18, 0.20, 0.26))
	PixelFont.draw(ci, bub.position + Vector2(4, 5), "HEY. HAVEN'T HEARD FROM", white, 1, false)
	PixelFont.draw(ci, bub.position + Vector2(4, 13), "YOU IN A WHILE.", white, 1, false)
	PixelFont.draw(ci, bub.position + Vector2(4, 21), "YOU OK?", white, 1, false)
	var st := game_state()
	var opts := ["FINE. JUST BUSY.", "GOING FISHING TOMORROW. COME WITH ME SOMETIME?", "(PUT THE PHONE DOWN)"]
	if st.has("reached_out"):
		var sent: String = st["reached_out"]
		if sent == "left":
			PixelFont.draw(ci, Vector2(x, my + 62), "YOU PUT IT DOWN.", dim, 1, false)
			PixelFont.draw(ci, Vector2(x, my + 71), "YOU'LL ANSWER IT LATER.", dim, 1, false)
		else:
			var txt: String = opts[0] if sent == "fine" else opts[1]
			var lines := _wrap(txt, 24)
			var rb := Rect2(sc.end.x - 6 - 124, my + 60, 124, 8 + lines.size() * 8)
			ci.draw_rect(rb, Color(0.20, 0.40, 0.75))
			for i in lines.size():
				PixelFont.draw(ci, rb.position + Vector2(4, 4 + i * 8), lines[i], white, 1, false)
			PixelFont.draw(ci, Vector2(rb.position.x, rb.end.y + 4), "DELIVERED", dim, 1, false)
		PixelFont.draw(ci, Vector2(x, sc.end.y - 10), "SPACE PUT IT DOWN", dim, 1, false)
	else:
		for i in 3:
			var on := i == phone_sel
			var lines := _wrap(opts[i], 26)
			var oy := my + 62 + i * 26
			if on:
				ci.draw_rect(Rect2(x - 2, oy - 2, 122, lines.size() * 8 + 4), Color(0.20, 0.30, 0.45, 0.8))
			for k in lines.size():
				PixelFont.draw(ci, Vector2(x, oy + k * 8), lines[k], white if on else dim, 1, false)
		PixelFont.draw(ci, Vector2(x, sc.end.y - 10), "UP/DOWN  SPACE SEND", dim, 1, false)


func _wrap(s: String, n: int) -> Array:
	var out: Array = []
	var line := ""
	for w in s.split(" "):
		if (line + " " + w).strip_edges().length() > n:
			out.append(line)
			line = w
		else:
			line = (line + " " + w).strip_edges()
	if line != "":
		out.append(line)
	return out
