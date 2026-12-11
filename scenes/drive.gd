extends GameScene
## The drive. The sun comes up over ~55 seconds while the Tacoma rolls toward
## the creek. Space spins the radio dial. No fail state - just the road.

const DURATION := 55.0
const SPEED := 90.0
const TX := 150.0
const TY := 222.0

var sky: ColorRect
var scroll := 0.0
var prog := 0.15
var tuning_t := 0.0
var puffs: Array = []
var puff_t := 0.0


func _ready() -> void:
	sky = make_sky(Rect2(0, 0, W, H), 0.62, 0.15)
	make_fg()
	if synth():
		synth().set_mode(Synth.Mode.RADIO)


func _process(delta: float) -> void:
	time += delta
	var ease_in := minf(1.0, time / 3.0)
	scroll += SPEED * delta * ease_in
	prog = lerpf(0.15, 1.1, clampf(time / DURATION, 0.0, 1.0))
	set_sky(sky, prog)
	if Input.is_action_just_pressed("act") and synth():
		synth().next_station()
		tuning_t = 0.8
	tuning_t = maxf(0.0, tuning_t - delta)
	puff_t -= delta
	if puff_t <= 0.0:
		puff_t = 0.18
		puffs.append({"p": Vector2(TX - 2, TY - 7), "t": 0.0})
	for p in puffs:
		p["t"] += delta
		p["p"] += Vector2(-SPEED * 0.6 - 10.0, -6.0) * delta
	puffs = puffs.filter(func(p): return p["t"] < 1.2)
	if time > DURATION:
		done.emit("map")
	fg.queue_redraw()


func _col(night: Color, dawn: Color) -> Color:
	return night.lerp(dawn, clampf(prog, 0.0, 1.0))


func _draw_fg() -> void:
	var ci := fg
	var rim := Color(1.0, 0.62, 0.62, clampf((prog - 0.4) * 1.5, 0.0, 0.9))
	Paint.hills(ci, 0, W, scroll * 0.04, 166, 44, 0.010, 0.7, _col(Color(0.12, 0.09, 0.24), Color(0.42, 0.28, 0.52)), H, rim)
	Paint.hills(ci, 0, W, scroll * 0.12, 180, 20, 0.018, 3.1, _col(Color(0.09, 0.07, 0.18), Color(0.29, 0.19, 0.37)), H, rim)

	# treeline
	var tree_col := _col(Color(0.05, 0.04, 0.11), Color(0.16, 0.11, 0.22))
	var off := scroll * 0.35
	var first := int(floor(off / 9.0))
	for i in range(first - 2, first + 58):
		var x := i * 9.0 - off + Paint.h1(i) * 6.0
		Paint.pine(ci, x, 196, 12.0 + Paint.h1(i + 77) * 20.0, tree_col, rim)
	ci.draw_rect(Rect2(0, 195, W, 6), tree_col)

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

	# ground + road
	ci.draw_rect(Rect2(0, 200, W, 4), _col(Color(0.07, 0.06, 0.10), Color(0.20, 0.17, 0.20)))
	ci.draw_rect(Rect2(0, 204, W, 22), _col(Color(0.10, 0.09, 0.14), Color(0.25, 0.22, 0.28)))
	ci.draw_rect(Rect2(0, 204, W, 1), _col(Color(0.15, 0.13, 0.2), Color(0.55, 0.45, 0.5)))
	var doff := fposmod(scroll, 40.0)
	for i in 14:
		ci.draw_rect(Rect2(floorf(i * 40.0 - doff), 215, 18, 1), _col(Color(0.35, 0.33, 0.25), Color(0.95, 0.85, 0.5)))
	ci.draw_rect(Rect2(0, 226, W, H - 226), _col(Color(0.05, 0.06, 0.08), Color(0.16, 0.20, 0.16)))

	_draw_truck(ci)

	# exhaust
	for p in puffs:
		var k: float = p["t"] / 1.2
		Paint.ellipse(ci, p["p"], 2 + k * 4, 1 + k * 3, Color(0.8, 0.75, 0.85, 0.25 * (1.0 - k)))

	# foreground: fence posts + grass, fastest parallax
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

	# creek access sign near the end
	var sign_k := time - (DURATION - 9.0)
	if sign_k > 0.0:
		var sx := floorf(W + 10.0 - sign_k * SPEED * 0.95)
		ci.draw_rect(Rect2(sx + 30, 186, 2, 18), Color(0.25, 0.18, 0.12))
		ci.draw_rect(Rect2(sx, 168, 62, 20), Color(0.36, 0.24, 0.14))
		ci.draw_rect(Rect2(sx + 1, 169, 60, 18), Color(0.85, 0.75, 0.55), false, 1.0)
		PixelFont.draw(ci, Vector2(sx + 7, 171), "TROUT WATER", Color(0.95, 0.88, 0.7), 1, false)
		PixelFont.draw(ci, Vector2(sx + 7, 179), "NEXT RIGHT >", Color(0.95, 0.88, 0.7), 1, false)

	_draw_radio(ci)

	# clock
	var mins := int(lerpf(48.0, 90.0, clampf(time / DURATION, 0.0, 1.0)))
	PixelFont.draw(ci, Vector2(W - 44, 8), "%d:%02d AM" % [5 + mins / 60, mins % 60], Color(1, 0.9, 0.85, 0.8))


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

	# headlight beam (fades as the sun comes up)
	var beam_a := clampf(0.8 - prog, 0.0, 0.8) * 0.35
	if beam_a > 0.01:
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(x + 91, y - 19), Vector2(x + 200, y - 30), Vector2(x + 210, y + 2), Vector2(x + 91, y - 16)]),
			Color(1.0, 0.92, 0.6, beam_a))

	# bed + cab + hood
	ci.draw_rect(Rect2(x + 2, y - 22, 46, 14), body)
	ci.draw_rect(Rect2(x + 46, y - 34, 30, 26), body)
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 76, y - 34), Vector2(x + 80, y - 34), Vector2(x + 86, y - 23), Vector2(x + 76, y - 23)]), body)
	ci.draw_rect(Rect2(x + 76, y - 23, 16, 15), body)
	ci.draw_rect(Rect2(x + 2, y - 13, 90, 5), shade)  # rocker panel shadow
	ci.draw_rect(Rect2(x, y - 12, 3, 4), dark)       # rear bumper
	ci.draw_rect(Rect2(x + 90, y - 13, 4, 5), dark)  # front bumper
	# rim light along the top edges (sunrise is ahead, to the right)
	ci.draw_rect(Rect2(x + 2, y - 22, 44, 1), rim)
	ci.draw_rect(Rect2(x + 46, y - 34, 30, 1), rim)
	ci.draw_rect(Rect2(x + 80, y - 23, 12, 1), rim)
	ci.draw_rect(Rect2(x + 91, y - 23, 1, 10), rim)
	# windows (double cab) reflect the sky
	var glass := Color(0.20, 0.14, 0.32).lerp(Color(0.85, 0.55, 0.65), light * 0.8)
	ci.draw_rect(Rect2(x + 49, y - 31, 11, 8), glass)
	ci.draw_rect(Rect2(x + 62, y - 31, 12, 8), glass)
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(x + 76, y - 31), Vector2(x + 78, y - 31), Vector2(x + 83, y - 23), Vector2(x + 76, y - 23)]), glass.lightened(0.1))
	# driver silhouette
	ci.draw_rect(Rect2(x + 66, y - 30, 4, 4), dark)
	ci.draw_rect(Rect2(x + 65, y - 26, 6, 3), dark)
	# door seams, handles, mirror
	ci.draw_rect(Rect2(x + 60, y - 22, 1, 13), shade)
	ci.draw_rect(Rect2(x + 52, y - 20, 3, 1), shade.lightened(0.3))
	ci.draw_rect(Rect2(x + 64, y - 20, 3, 1), shade.lightened(0.3))
	ci.draw_rect(Rect2(x + 76, y - 26, 3, 3), dark)
	# lights
	ci.draw_rect(Rect2(x + 89, y - 20, 3, 2), Color(1.0, 0.95, 0.75))
	ci.draw_rect(Rect2(x + 2, y - 20, 2, 3), Color(0.85, 0.15, 0.15))

	# roof rack + rod tubes (the important part)
	ci.draw_rect(Rect2(x + 50, y - 37, 2, 3), dark)
	ci.draw_rect(Rect2(x + 70, y - 37, 2, 3), dark)
	ci.draw_rect(Rect2(x + 47, y - 38, 28, 1), dark)
	var tube := Color(0.07, 0.07, 0.09)
	ci.draw_rect(Rect2(x + 30, y - 44, 58, 3), tube.lightened(0.08))   # far tube
	ci.draw_rect(Rect2(x + 27, y - 41, 58, 3), tube)                   # near tube
	ci.draw_rect(Rect2(x + 27, y - 41, 58, 1), rim)
	ci.draw_rect(Rect2(x + 30, y - 44, 58, 1), Color(rim.r, rim.g, rim.b, rim.a * 0.6))
	ci.draw_rect(Rect2(x + 26, y - 41, 2, 3), Color(0.3, 0.28, 0.3))
	ci.draw_rect(Rect2(x + 84, y - 41, 2, 3), Color(0.3, 0.28, 0.3))
	ci.draw_rect(Rect2(x + 87, y - 44, 2, 3), Color(0.3, 0.28, 0.3))

	# wheel wells + wheels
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
	var amber := Color(1.0, 0.72, 0.35)
	var s := synth()
	if s == null:
		return
	var info := s.song_info()
	if s.is_tuning() or tuning_t > 0.0:
		var noise := ""
		for i in 14:
			noise += "~" if Paint.h1(i + floorf(time * 12.0)) > 0.5 else "-"
		PixelFont.draw(ci, r.position + Vector2(7, 6), "TUNING " + noise, amber)
	else:
		PixelFont.draw(ci, r.position + Vector2(7, 6), str(info["station"]) + "  CLASSIC ROCK", amber)
		var title: String = info["title"]
		var shown := title
		if title.length() > 40:
			var o := int(time * 4.0) % (title.length() + 6)
			shown = (title + "      " + title).substr(o, 40)
		PixelFont.draw(ci, r.position + Vector2(7, 16), shown, Color(1.0, 0.85, 0.65, 0.85))
	PixelFont.draw(ci, Vector2(r.end.x + 8, r.position.y + 16), "SPACE - CHANGE STATION", Color(1, 1, 1, 0.4))
