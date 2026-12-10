class_name Paint
extends RefCounted
## Shared procedural pixel-art painting helpers.


static func h1(i: float) -> float:
	return fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)


static func hill_y(wx: float, base: float, amp: float, freq: float, seed: float) -> float:
	return floorf(base
		- amp * (0.5 + 0.5 * sin(wx * freq + seed))
		- amp * 0.45 * (0.5 + 0.5 * sin(wx * freq * 2.7 + seed * 1.9))
		- amp * 0.15 * (0.5 + 0.5 * sin(wx * freq * 7.1 + seed * 3.3)))


## A rolling ridge filled down to `bottom`, drawn in 2px columns.
static func hills(ci: CanvasItem, x0: int, x1: int, offset: float, base: float, amp: float,
		freq: float, seed: float, col: Color, bottom: float = 270.0, rim: Color = Color(0, 0, 0, 0)) -> void:
	var x := x0
	while x < x1:
		var y := hill_y(x + offset, base, amp, freq, seed)
		ci.draw_rect(Rect2(x, y, 2, bottom - y), col)
		if rim.a > 0.0:
			var yn := hill_y(x + 2 + offset, base, amp, freq, seed)
			if yn > y:  # lit on the slopes that face the sunrise (right)
				ci.draw_rect(Rect2(x, y, 2, 1), rim)
		x += 2


## Sawtooth pixel pine. `flip` draws it upside down (for reflections).
static func pine(ci: CanvasItem, x: float, base_y: float, h: float, col: Color, rim: Color, flip := false) -> void:
	var tier_h := maxf(2.0, h / 4.0)
	for r in int(h):
		var local := fmod(float(r), tier_h) / tier_h
		var w := floorf((0.35 + 0.65 * local) * (1.0 + r * 0.42))
		var y := (base_y - h + r) if not flip else (base_y + h - r)
		ci.draw_rect(Rect2(floorf(x - w * 0.5), y, maxf(1.0, w), 1), col)
		if rim.a > 0.0 and w > 2.0 and r % 2 == 0:
			ci.draw_rect(Rect2(floorf(x + w * 0.5) - 1, y, 1, 1), rim)
	ci.draw_rect(Rect2(floorf(x) - 1, base_y - 1 if not flip else base_y, 2, 2), col.darkened(0.25))


static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var iy := int(ceil(ry))
	for yy in range(-iy, iy + 1):
		var k := 1.0 - pow(yy / ry, 2.0)
		if k <= 0.0:
			continue
		var w := floorf(rx * sqrt(k))
		ci.draw_rect(Rect2(floorf(c.x - w), floorf(c.y + yy), w * 2.0 + 1.0, 1), col)


## Pixel-dotted ellipse outline (water rings, UI arcs).
static func ring(ci: CanvasItem, c: Vector2, r: float, col: Color, squash := 0.45, frac := 1.0) -> void:
	var n := int(r * 4.0) + 8
	var m := int(n * frac)
	for i in m + 1:
		var a := TAU * i / n - PI * 0.5
		var p := Vector2(floorf(c.x + cos(a) * r), floorf(c.y + sin(a) * r * squash))
		ci.draw_rect(Rect2(p, Vector2.ONE), col)


static func glow(ci: CanvasItem, c: Vector2, r: float, col: Color, steps := 6) -> void:
	for i in steps:
		var k := 1.0 - float(i) / steps
		ci.draw_circle(c, r * k, Color(col.r, col.g, col.b, col.a / steps))


static func ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)
