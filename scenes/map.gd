extends GameScene
## River map. Stylized maps of the real river courses with named spots.
## LEFT / RIGHT (or Q / E): switch river. UP / DOWN: pick a spot. SPACE: go fish.
## ESC: back to the title. The mouse works too.

const MAP := Rect2(10, 26, 290, 232)
const METHOD_COL := [Color(0.98, 0.85, 0.55), Color(0.95, 0.55, 0.45), Color(0.60, 0.85, 0.95)]

var ri := 0
var si := 0
var proj_scale := 1.0
var proj_off := Vector2.ZERO
var proj_lat0 := 45.0
var proj_lon0 := -110.0
var marks: Array = []   # screen positions of spot markers
var stipple: Array = []


func _ready() -> void:
	var st := game_state()
	ri = int(st.get("river", 0))
	si = int(st.get("spot", 0))
	make_fg()
	if synth():
		synth().set_mode(Synth.Mode.CREEK)
	_setup_projection()


func _setup_projection() -> void:
	var r := Rivers.river(ri)
	var b: Array = r["bounds"]
	proj_lat0 = (b[0] + b[2]) * 0.5
	proj_lon0 = (b[1] + b[3]) * 0.5
	var k := cos(deg_to_rad(proj_lat0))
	var w: float = (b[3] - b[1]) * k
	var h: float = b[2] - b[0]
	proj_scale = minf((MAP.size.x - 24) / w, (MAP.size.y - 24) / h)
	proj_off = MAP.get_center()
	marks.clear()
	for s in r["spots"]:
		marks.append(_ll(s["ll"][0], s["ll"][1]))
	stipple.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(r["id"])
	for i in 520:
		stipple.append(Vector2(rng.randf_range(MAP.position.x + 4, MAP.end.x - 4), rng.randf_range(MAP.position.y + 4, MAP.end.y - 4)))


func _ll(lat: float, lon: float) -> Vector2:
	var k := cos(deg_to_rad(proj_lat0))
	return (proj_off + Vector2((lon - proj_lon0) * k, -(lat - proj_lat0)) * proj_scale).floor()


func _process(delta: float) -> void:
	time += delta
	var n: int = Rivers.river(ri)["spots"].size()
	if Input.is_action_just_pressed("left") or Input.is_action_just_pressed("aim_up_stream"):
		_set_river((ri + Rivers.DATA.size() - 1) % Rivers.DATA.size())
	elif Input.is_action_just_pressed("right") or Input.is_action_just_pressed("aim_down_stream"):
		_set_river((ri + 1) % Rivers.DATA.size())
	if Input.is_action_just_pressed("up"):
		si = (si + n - 1) % n
	elif Input.is_action_just_pressed("down"):
		si = (si + 1) % n
	if Input.is_action_just_pressed("back"):
		done.emit("title")
	if Input.is_action_just_pressed("act"):
		var mp := get_global_mouse_position()
		var clicked := -1
		for i in marks.size():
			if (marks[i] as Vector2).distance_to(mp) < 8.0:
				clicked = i
		for i in Rivers.DATA.size():
			if Rect2(10 + i * 98, 8, 94, 13).has_point(mp):
				_set_river(i)
				fg.queue_redraw()
				return
		if clicked >= 0 and clicked != si:
			si = clicked
		elif Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER) or clicked == si or Rect2(310, 226, 160, 30).has_point(mp):
			var st := game_state()
			st["river"] = ri
			st["spot"] = si
			done.emit("stream")
	fg.queue_redraw()


func _set_river(i: int) -> void:
	ri = i
	si = 0
	_setup_projection()


func _draw_fg() -> void:
	var ci := fg
	var r := Rivers.river(ri)
	ci.draw_rect(Rect2(0, 0, W, H), Color(0.07, 0.05, 0.11))
	# tabs
	for i in Rivers.DATA.size():
		var tr := Rect2(10 + i * 98, 8, 94, 13)
		var on := i == ri
		ci.draw_rect(tr, Color(0.22, 0.16, 0.26) if on else Color(0.11, 0.08, 0.15))
		PixelFont.draw_centered(ci, tr.get_center().x, tr.position.y + 4, Rivers.DATA[i]["name"], Color(1, 0.9, 0.8) if on else Color(0.6, 0.5, 0.6), 1, false)
	# map paper
	ci.draw_rect(MAP, Color(0.16, 0.13, 0.17))
	_draw_terrain(ci, r)
	# lakes
	for lk in r["lakes"]:
		var c := _ll(lk[1], lk[2])
		var k := cos(deg_to_rad(proj_lat0))
		Paint.ellipse(ci, c, lk[4] * k * proj_scale + 2, lk[3] * proj_scale + 2, Color(0.30, 0.36, 0.55))
		PixelFont.draw(ci, c + Vector2(-PixelFont.width(lk[0]) / 2.0, -12), lk[0], Color(0.7, 0.75, 0.9, 0.8), 1, false)
	# tributaries
	for t in r["tribs"]:
		var pts: Array = t["pts"]
		for i in pts.size() - 1:
			ci.draw_line(_ll(pts[i][0], pts[i][1]), _ll(pts[i + 1][0], pts[i + 1][1]), Color(0.42, 0.50, 0.72), 1.0)
		var e: Array = pts[pts.size() - 1]
		var ep := _ll(e[0], e[1])
		PixelFont.draw(ci, Vector2(clampf(ep.x - 30, MAP.position.x + 2, MAP.end.x - PixelFont.width(t["name"]) - 2), clampf(ep.y + 4, MAP.position.y + 2, MAP.end.y - 8)), t["name"], Color(0.6, 0.68, 0.85, 0.85), 1, false)
	# the river itself
	var course: Array = r["course"]
	for i in course.size() - 1:
		var a := _ll(course[i][0], course[i][1])
		var b := _ll(course[i + 1][0], course[i + 1][1])
		ci.draw_line(a, b, Color(0.22, 0.30, 0.52), 5.0)
	for i in course.size() - 1:
		var a := _ll(course[i][0], course[i][1])
		var b := _ll(course[i + 1][0], course[i + 1][1])
		ci.draw_line(a, b, Color(0.48, 0.60, 0.88), 2.0)
		ci.draw_line(a, b, Color(0.80, 0.85, 1.0, 0.5), 1.0)
	# towns
	for t in r["towns"]:
		var p := _ll(t[1], t[2])
		ci.draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(0.9, 0.8, 0.7))
		PixelFont.draw(ci, p + Vector2(4, -2), t[0], Color(0.85, 0.78, 0.72, 0.9), 1, false)
	var el: Array = r["edge_label"]
	if el[0] != "":
		PixelFont.draw(ci, Vector2(MAP.position.x + 4, MAP.position.y + 18), el[0], Color(0.6, 0.68, 0.85, 0.8), 1, false)
	# spots
	for i in marks.size():
		var p: Vector2 = marks[i]
		var sel := i == si
		var best: int = r["spots"][i]["best"]
		if sel:
			Paint.ring(ci, p, 6.0 + 1.5 * sin(time * 4.0), Color(1, 0.95, 0.85, 0.9), 1.0)
		ci.draw_circle(p, 3.0, Color(0.08, 0.06, 0.1))
		ci.draw_circle(p, 2.0, METHOD_COL[best])
		var lbl := str(i + 1)
		PixelFont.draw(ci, p + Vector2(5, -8), lbl, Color(1, 1, 1, 0.95 if sel else 0.6))
	# compass + title
	var cpos := Vector2(MAP.end.x - 16, MAP.end.y - 26)
	ci.draw_line(cpos + Vector2(0, 8), cpos + Vector2(0, -6), Color(0.9, 0.85, 0.8, 0.7))
	ci.draw_colored_polygon(PackedVector2Array([cpos + Vector2(0, -9), cpos + Vector2(-3, -4), cpos + Vector2(3, -4)]), Color(0.9, 0.85, 0.8, 0.7))
	PixelFont.draw(ci, cpos + Vector2(-1, 10), "N", Color(0.9, 0.85, 0.8, 0.7), 1, false)
	PixelFont.draw(ci, MAP.position + Vector2(6, 6), r["name"] + " RIVER", Color(1, 0.92, 0.82), 1)
	PixelFont.draw(ci, MAP.position + Vector2(6, MAP.size.y - 10), r["where"], Color(0.8, 0.72, 0.75, 0.8), 1, false)

	_draw_info(ci, r)


func _draw_terrain(ci: CanvasItem, r: Dictionary) -> void:
	var env: String = r["env"]
	var course: Array = r["course"]
	var river_pts: Array = []
	for c in course:
		river_pts.append(_ll(c[0], c[1]))
	for i in stipple.size():
		var p: Vector2 = stipple[i]
		var near := 999.0
		for j in river_pts.size() - 1:
			near = minf(near, _seg_dist(p, river_pts[j], river_pts[j + 1]))
		if near < 7.0:
			continue
		var hsh := Paint.h1(i * 3.7)
		match env:
			"catskill":
				# rolling forested hills: tree dots
				if i % 2 == 0:
					continue
				ci.draw_circle(p, 2.0, Color(0.20, 0.26, 0.20, 0.8))
				ci.draw_rect(Rect2(p + Vector2(0, 2), Vector2(1, 1)), Color(0.12, 0.10, 0.12))
			"madison":
				if near > 40.0 and hsh > 0.45:
					# the Madison Range: little peaks with snowcaps
					var pk := PackedVector2Array([p + Vector2(-5, 3), p + Vector2(0, -5), p + Vector2(5, 3)])
					ci.draw_colored_polygon(pk, Color(0.32, 0.28, 0.38))
					ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-2, -2), p + Vector2(0, -5), p + Vector2(2, -2)]), Color(0.9, 0.9, 0.95))
				else:
					ci.draw_rect(Rect2(p, Vector2(2, 1)), Color(0.46, 0.50, 0.36, 0.7))  # sage flats
			"deschutes":
				if near < 34.0:
					# canyon rimrock hatching along the river
					ci.draw_line(p, p + Vector2(0, 3), Color(0.50, 0.30, 0.28, 0.9))
					ci.draw_line(p + Vector2(2, 1), p + Vector2(2, 4), Color(0.40, 0.24, 0.24, 0.8))
				else:
					ci.draw_rect(Rect2(p, Vector2(1, 1)), Color(0.62, 0.52, 0.36, 0.8))  # high desert


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _draw_info(ci: CanvasItem, r: Dictionary) -> void:
	var box := Rect2(310, 26, 160, 232)
	panel(ci, box, 0.9)
	var x := box.position.x + 8
	var y := box.position.y + 8
	var spots: Array = r["spots"]
	for i in spots.size():
		var sel := i == si
		var c := Color(1, 0.92, 0.82) if sel else Color(0.7, 0.62, 0.68)
		PixelFont.draw(ci, Vector2(x, y), "%d %s" % [i + 1, spots[i]["name"]], c, 1, false)
		if sel:
			ci.draw_rect(Rect2(x - 4, y, 2, 5), c)
		y += 9
	y += 6
	ci.draw_rect(Rect2(x, y, box.size.x - 16, 1), Color(1, 0.9, 0.8, 0.2))
	y += 7
	var s: Dictionary = spots[si]
	PixelFont.draw(ci, Vector2(x, y), s["name"], Color(1, 0.94, 0.85))
	y += 10
	for line in wrap_text(s["blurb"], 36):
		PixelFont.draw(ci, Vector2(x, y), line, Color(0.85, 0.78, 0.8), 1, false)
		y += 7
	y += 4
	var types: Array = []
	for seg in s["reach"]:
		var nm: String = Rivers.WATER[seg[0]]["name"]
		if not types.has(nm):
			types.append(nm)
	PixelFont.draw(ci, Vector2(x, y), "WATER:", Color(0.7, 0.75, 0.9))
	y += 8
	for line in wrap_text(", ".join(types), 36):
		PixelFont.draw(ci, Vector2(x, y), line, Color(0.75, 0.8, 0.92), 1, false)
		y += 7
	y += 3
	var best: int = s["best"]
	PixelFont.draw(ci, Vector2(x, y), "BEST: " + Rivers.METHOD_NAMES[best], METHOD_COL[best])
	var days: Array = game_state().get("day", [])
	if days.size() > ri:
		var d: Dictionary = days[ri]
		y += 10
		var stc: Color = {"LOW": Color(0.95, 0.80, 0.45), "NORMAL": Color(0.55, 0.90, 0.60), "HIGH": Color(0.95, 0.50, 0.40)}[d["status"]]
		PixelFont.draw(ci, Vector2(x, y), "TODAY: %d CFS, %s" % [int(d["cfs"]), d["status"]], stc, 1, false)
		y += 8
		PixelFont.draw(ci, Vector2(x, y), "%s, HI %d" % [d["sky"], d["hi"]], Color(0.8, 0.82, 0.9), 1, false)
	var go := Rect2(box.position.x + 6, box.end.y - 32, box.size.x - 12, 26)
	ci.draw_rect(go, Color(0.20, 0.30, 0.24, 0.8 + 0.2 * sin(time * 3.0)))
	PixelFont.draw_centered(ci, go.get_center().x, go.position.y + 5, "SPACE - FISH HERE", Color(0.85, 1.0, 0.88))
	PixelFont.draw_centered(ci, go.get_center().x, go.position.y + 15, "< > RIVER   ^ v SPOT", Color(0.75, 0.9, 0.8, 0.7), 1, false)
	PixelFont.draw(ci, Vector2(10, H - 9), "ESC - TITLE        COURSES ARE STYLIZED FROM REAL GEOGRAPHY", Color(1, 1, 1, 0.35), 1, false)


static func wrap_text(t: String, width: int) -> Array:
	var out: Array = []
	var line := ""
	for w in t.split(" "):
		if line.length() + w.length() + 1 > width and line != "":
			out.append(line)
			line = w
		else:
			line = w if line == "" else line + " " + w
	if line != "":
		out.append(line)
	return out
