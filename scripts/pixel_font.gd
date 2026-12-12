class_name PixelFont
extends RefCounted
## Tiny 3x5 bitmap font drawn with rects, so text is crisp at 480x270.

const RAW := {
	"A": ".#.|#.#|###|#.#|#.#", "B": "##.|#.#|##.|#.#|##.", "C": ".##|#..|#..|#..|.##",
	"D": "##.|#.#|#.#|#.#|##.", "E": "###|#..|##.|#..|###", "F": "###|#..|##.|#..|#..",
	"G": ".##|#..|#.#|#.#|.##", "H": "#.#|#.#|###|#.#|#.#", "I": "###|.#.|.#.|.#.|###",
	"J": "..#|..#|..#|#.#|.#.", "K": "#.#|#.#|##.|#.#|#.#", "L": "#..|#..|#..|#..|###",
	"M": "#.#|###|###|#.#|#.#", "N": "##.|#.#|#.#|#.#|#.#", "O": ".#.|#.#|#.#|#.#|.#.",
	"P": "##.|#.#|##.|#..|#..", "Q": ".#.|#.#|#.#|##.|.##", "R": "##.|#.#|##.|#.#|#.#",
	"S": ".##|#..|.#.|..#|##.", "T": "###|.#.|.#.|.#.|.#.", "U": "#.#|#.#|#.#|#.#|###",
	"V": "#.#|#.#|#.#|#.#|.#.", "W": "#.#|#.#|###|###|#.#", "X": "#.#|#.#|.#.|#.#|#.#",
	"Y": "#.#|#.#|.#.|.#.|.#.", "Z": "###|..#|.#.|#..|###",
	"0": "###|#.#|#.#|#.#|###", "1": ".#.|##.|.#.|.#.|###", "2": "##.|..#|.#.|#..|###",
	"3": "##.|..#|.#.|..#|##.", "4": "#.#|#.#|###|..#|..#", "5": "###|#..|##.|..#|##.",
	"6": ".##|#..|###|#.#|###", "7": "###|..#|.#.|.#.|.#.", "8": "###|#.#|###|#.#|###",
	"9": "###|#.#|###|..#|##.",
	".": "...|...|...|...|.#.", ",": "...|...|...|.#.|#..", "!": ".#.|.#.|.#.|...|.#.",
	"?": "##.|..#|.#.|...|.#.", "-": "...|...|###|...|...", "'": ".#.|.#.|...|...|...",
	":": "...|.#.|...|.#.|...", "/": "..#|..#|.#.|#..|#..", "(": ".#.|#..|#..|#..|.#.",
	")": ".#.|..#|..#|..#|.#.", "+": "...|.#.|###|.#.|...", "%": "#.#|..#|.#.|#..|#.#",
	">": "#..|.#.|..#|.#.|#..", "<": "..#|.#.|#..|.#.|..#", "~": "...|.#.|#.#|...|...",
	"*": "...|#.#|.#.|#.#|...", "=": "...|###|...|###|...", "^": ".#.|#.#|...|...|...", "#": "#.#|###|#.#|###|#.#", "$": ".##|##.|.#.|.##|##.", "&": ".#.|#.#|.#.|#.#|.##",
}

static var _cache := {}


static func _glyph(c: String) -> PackedByteArray:
	if _cache.has(c):
		return _cache[c]
	var out := PackedByteArray()
	out.resize(15)
	var raw: String = RAW.get(c, "...|...|...|...|...")
	var rows := raw.split("|")
	for y in 5:
		for x in 3:
			out[y * 3 + x] = 1 if rows[y][x] == "#" else 0
	_cache[c] = out
	return out


static func width(text: String, s: int = 1) -> int:
	return maxi(0, text.length() * 4 * s - s)


static func draw(ci: CanvasItem, pos: Vector2, text: String, col: Color, s: int = 1, shadow: bool = true) -> void:
	var t := text.to_upper()
	var p := pos.floor()
	if shadow:
		_raw(ci, p + Vector2(s, s), t, Color(0.03, 0.02, 0.06, col.a * 0.7), s)
	_raw(ci, p, t, col, s)


static func draw_centered(ci: CanvasItem, cx: float, y: float, text: String, col: Color, s: int = 1, shadow: bool = true) -> void:
	draw(ci, Vector2(roundf(cx - width(text, s) / 2.0), y), text, col, s, shadow)


static func _raw(ci: CanvasItem, pos: Vector2, t: String, col: Color, s: int) -> void:
	var x := pos.x
	for i in t.length():
		var c := t[i]
		if c != " ":
			var g := _glyph(c)
			for k in 15:
				if g[k] == 1:
					ci.draw_rect(Rect2(x + (k % 3) * s, pos.y + floori(k / 3.0) * s, s, s), col)
		x += 4 * s
