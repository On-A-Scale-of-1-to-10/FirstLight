class_name Kit
## What you bring and what the day brings: hats, vehicles, brew methods, and the
## morning's weather forecast and stream gauges (simulated, but shaped like the
## real USGS gauges anglers check before driving out).

const HATS := [
	{"id": "dad", "name": "DAD HAT", "blurb": "FADED CANVAS. HIS FLY SHOP CLOSED IN '98. HE KEPT THE HAT.",
		"col": Color(0.55, 0.52, 0.42), "trim": Color(0.40, 0.36, 0.30)},
	{"id": "bucket", "name": "FLOPPY BUCKET HAT", "blurb": "SUN-BLEACHED. THREE OF HIS OLD FLIES STILL IN THE BAND.",
		"col": Color(0.62, 0.58, 0.40), "trim": Color(0.45, 0.40, 0.28)},
	{"id": "trucker", "name": "TRUCKER SNAPBACK", "blurb": "A LEAPING TROUT ON THE PATCH. YOU BOUGHT TWO. HE WORE HIS ONCE.",
		"col": Color(0.88, 0.86, 0.80), "trim": Color(0.22, 0.32, 0.30)},
	{"id": "euro", "name": "EURO PUNK FLAT-BRIM", "blurb": "FLAT BILL. FOR A WHILE IT LET YOU FEEL LIKE SOMEONE ELSE.",
		"col": Color(0.12, 0.12, 0.14), "trim": Color(0.95, 0.45, 0.18)},
	{"id": "straw", "name": "WIDE-BRIM STRAW", "blurb": "THE GUIDE LOOK. YOU WERE GOING TO GUIDE, ONCE.",
		"col": Color(0.82, 0.70, 0.45), "trim": Color(0.30, 0.20, 0.16)},
	{"id": "beanie", "name": "WOOL WATCH CAP", "blurb": "IT'S COLDER ON THE WATER THAN YOU EXPECT. IT ALWAYS IS.",
		"col": Color(0.70, 0.22, 0.18), "trim": Color(0.55, 0.16, 0.14)},
	{"id": "flat", "name": "TWEED FLAT CAP", "blurb": "TWEED. HIS. IT STILL SMELLS LIKE HIS TRUCK.",
		"col": Color(0.46, 0.40, 0.34), "trim": Color(0.36, 0.30, 0.26)},
	{"id": "none", "name": "NO HAT", "blurb": "JUST THE MORNING ON YOUR HEAD.",
		"col": Color(0, 0, 0, 0), "trim": Color(0, 0, 0, 0)},
]

const VEHICLES := [
	{"id": "tacoma", "name": "NEW TACOMA", "blurb": "PAID OFF IN MARCH. THERE WAS NOBODY TO TELL."},
	{"id": "oldtruck", "name": "OLD '87 PICKUP", "blurb": "300,000 MILES. HIS. YOU CAN'T BRING YOURSELF TO SELL IT."},
	{"id": "subaru", "name": "SUBARU WAGON", "blurb": "THE DOG'S HAIR IS STILL IN THE BACK. THE DOG ISN'T."},
	{"id": "van", "name": "OLD CAMPER VAN", "blurb": "YOU WERE GOING TO LIVE IN IT ONE SUMMER. TAPE DECK STILL WORKS."},
]

const BREWS := [
	{"id": "espresso", "name": "ESPRESSO", "blurb": "GRIND FINE, TAMP LEVEL, PULL 25-30 SECONDS. RITUALS HELP.", "cup": "demitasse"},
	{"id": "perc", "name": "OLD SCHOOL PERCOLATOR", "blurb": "HIS. ON THE STOVE. KEEP IT PERKING GENTLY.", "cup": "enamel"},
	{"id": "drip", "name": "DRIP MACHINE", "blurb": "FOLD A FILTER, FILL THE TANK, LISTEN TO SOMETHING WORK.", "cup": "diner"},
	{"id": "press", "name": "FRENCH PRESS", "blurb": "KETTLE, BLOOM, STIR, FOUR MINUTES, PLUNGE SLOW.", "cup": "mug"},
	{"id": "swill", "name": "SKIP IT. TRUCK STOP SWILL.", "blurb": "NO TIME. THERE'S A POT ON THE WARMER OFF EXIT 12.", "cup": "foam"},
]

## Real gauge sites near each river's spots. Readings are simulated.
const GAUGES := [
	{"site": "BEAVERKILL AT COOKS FALLS NY", "id": "01420500", "median": 340.0, "town": "ROSCOE NY", "hi": 66, "lo": 44, "sunrise": "5:39"},
	{"site": "MADISON BELOW ENNIS LAKE MT", "id": "06041000", "median": 1150.0, "town": "ENNIS MT", "hi": 71, "lo": 38, "sunrise": "5:52"},
	{"site": "DESCHUTES NEAR MADRAS OR", "id": "14092500", "median": 4400.0, "town": "MAUPIN OR", "hi": 78, "lo": 47, "sunrise": "5:31"},
]

const SKIES := ["CLEAR", "HIGH OVERCAST", "DRIZZLE", "FOG THEN SUN"]


static func hat(id: String) -> Dictionary:
	for h in HATS:
		if h["id"] == id:
			return h
	return HATS[0]


static func hat_index(id: String) -> int:
	for i in HATS.size():
		if HATS[i]["id"] == id:
			return i
	return 0


static func brew(id: String) -> Dictionary:
	for b in BREWS:
		if b["id"] == id:
			return b
	return BREWS[0]


## The day's conditions for all three rivers.
static func make_day(rng: RandomNumberGenerator, month := 6) -> Array:
	var out: Array = []
	for g in GAUGES:
		var roll := rng.randf()
		var ratio := 1.0
		if roll < 0.2:
			ratio = rng.randf_range(0.45, 0.7)
		elif roll < 0.8:
			ratio = rng.randf_range(0.8, 1.3)
		else:
			ratio = rng.randf_range(1.6, 2.3)
		var med: float = g["median"]
		# a week of readings, 4 a day, easing toward today's number
		var series := PackedFloat32Array()
		var start := ratio * rng.randf_range(0.7, 1.5)
		var bump := rng.randi_range(4, 20)
		for i in 28:
			var k := i / 27.0
			var v := lerpf(start, ratio, smoothstep(0.0, 1.0, k))
			if ratio > 1.5:
				v += exp(-pow((i - (28 - bump / 3)) / 3.0, 2.0)) * 0.4
			v *= 1.0 + 0.03 * sin(i * 1.57)
			series.append(v * med)
		var now := series[27]
		var status := "NORMAL"
		if ratio < 0.72:
			status = "LOW"
		elif ratio > 1.5:
			status = "HIGH"
		var skies := SKIES.duplicate()
		if Season.winter(month):
			skies = ["CLEAR", "HIGH OVERCAST", "FLURRIES", "FOG THEN SUN", "HIGH OVERCAST"]
		var sky: String = skies[rng.randi() % skies.size()]
		var hourly := PackedInt32Array()
		var shift: int = Season.TEMP_SHIFT[clampi(month, 1, 12) - 1]
		var lo: int = int(g["lo"]) + shift + rng.randi_range(-4, 4)
		var hi: int = int(g["hi"]) + shift + rng.randi_range(-5, 5)
		if sky == "DRIZZLE" or sky == "FLURRIES":
			hi -= 6
		for h in 9:   # 5 AM .. 1 PM
			var k := clampf((h - 1) / 7.0, 0.0, 1.0)
			hourly.append(int(round(lerpf(lo, hi, smoothstep(0.0, 1.0, k)))))
		var winds := ["CALM", "SW 5 MPH", "W 8 MPH", "NW 10 GUSTING 18"]
		out.append({"cfs": now, "median": med, "ratio": ratio, "status": status, "series": series,
			"sky": sky, "hi": hi, "lo": lo, "hourly": hourly, "wind": winds[rng.randi() % winds.size()]})
	return out


static func flow_note(d: Dictionary) -> String:
	match d["status"]:
		"LOW": return "LOW AND CLEAR. LONG LEADERS, LIGHT STEPS. FISH SPOOK EASY."
		"HIGH": return "HIGH AND OFF-COLOR. FISH THE SOFT EDGES. STRIP SOMETHING BIG."
	return "RIGHT AROUND MEDIAN. WADE ANYWHERE SENSIBLE."


static func sky_note(d: Dictionary) -> String:
	match d["sky"]:
		"HIGH OVERCAST": return "CLOUD COVER. BUGS HATCH LONGER, FISH FEEL SAFE."
		"DRIZZLE": return "SOFT RAIN. THE BEST HATCHES COME IN WEATHER LIKE THIS."
		"FOG THEN SUN": return "FOG ON THE WATER EARLY, THEN BRIGHT."
		"FLURRIES": return "SNOW ON AND OFF. MIDGES COME OFF IN THE GRAY."
	return "BLUEBIRD. FISH WILL BE TUCKED IN THE SHADE BY NOON."


# ---------------------------------------------------------------- drawing
## Fill a convex polygon without the triangulator.
static func fill(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3 or col.a <= 0.0:
		return
	var cols := PackedColorArray([col, col, col])
	for i in range(1, pts.size() - 1):
		ci.draw_primitive(PackedVector2Array([pts[0], pts[i], pts[i + 1]]), cols, PackedVector2Array())


static func _pts(c: Vector2, s: float, facing: float, arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v: Vector2 in arr:
		out.append(c + Vector2(v.x * facing, v.y) * s)
	return out


static func _dome(c: Vector2, s: float, rx: float, ry: float, y0: float, dx := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 11:
		var a := PI + PI * i / 10.0
		out.append(c + Vector2(dx + cos(a) * rx, y0 + sin(a) * ry) * s)
	return out


## A hat in profile, sitting on a head whose crown-band center is c.
## s = pixels per unit (head is about 8 units across). facing = 1 right, -1 left.
## front = true draws it from front/behind (symmetric) for tiny sprites.
static func draw_hat(ci: CanvasItem, c: Vector2, s: float, id: String, facing := 1.0, light := 1.0, rim := Color(0, 0, 0, 0), front := false) -> void:
	var h := hat(id)
	if id == "none":
		return
	var col: Color = (h["col"] as Color).darkened(0.65 * (1.0 - light))
	var trim: Color = (h["trim"] as Color).darkened(0.65 * (1.0 - light))
	var f := facing
	if front:
		f = 1.0
	match id:
		"dad":
			fill(ci, _dome(c, s, 4.3, 3.4, 0.0), col)
			if not front:
				fill(ci, _pts(c, s, f, [Vector2(3.0, -0.6), Vector2(8.2, 0.4), Vector2(8.4, 1.2), Vector2(3.0, 0.6)]), trim)
			ci.draw_line(c + Vector2(-4.3, 0) * s, c + Vector2(4.3, 0) * s, trim, maxf(1.0, s * 0.5))
		"bucket":
			fill(ci, _pts(c, s, f, [Vector2(-3.6, 0.2), Vector2(3.6, 0.2), Vector2(3.1, -3.6), Vector2(-3.1, -3.6)]), col)
			fill(ci, _pts(c, s, f, [Vector2(-6.4, 2.0), Vector2(6.4, 2.0), Vector2(4.0, -0.2), Vector2(-4.0, -0.2)]), col.darkened(0.12))
			ci.draw_line(c + Vector2(-3.5, -0.6) * s, c + Vector2(3.5, -0.6) * s, trim, maxf(1.0, s * 0.7))
			if s > 1.5:
				for k in 3:
					var fx := (-1.6 + k * 1.4) * f
					ci.draw_rect(Rect2(c + Vector2(fx, -1.2) * s, Vector2(s * 0.6, s * 0.8)), [Color(0.8, 0.3, 0.2), Color(0.9, 0.85, 0.5), Color(0.3, 0.4, 0.3)][k])
		"trucker":
			fill(ci, _pts(c, s, f, [Vector2(-4.2, 0.2), Vector2(4.2, 0.2), Vector2(3.8, -4.6), Vector2(1.0, -5.0), Vector2(-3.4, -4.0)]), trim)
			if not front:
				fill(ci, _pts(c, s, f, [Vector2(0.4, 0.2), Vector2(4.2, 0.2), Vector2(3.8, -4.6), Vector2(1.0, -5.0)]), col)
				fill(ci, _pts(c, s, f, [Vector2(3.4, -0.3), Vector2(9.0, 0.1), Vector2(9.0, 0.9), Vector2(3.4, 0.6)]), trim)
				if s > 1.5:
					Paint.ellipse(ci, c + Vector2(2.4 * f, -2.4) * s, s * 1.0, s * 0.5, Color(0.80, 0.45, 0.45))
			else:
				fill(ci, _pts(c, s, 1.0, [Vector2(-2.4, 0.2), Vector2(2.4, 0.2), Vector2(2.2, -4.6), Vector2(-2.2, -4.6)]), col)
		"euro":
			fill(ci, _pts(c, s, f, [Vector2(-4.2, 0.2), Vector2(4.2, 0.2), Vector2(4.0, -3.6), Vector2(-3.9, -3.4)]), col)
			if not front:
				fill(ci, _pts(c, s, f, [Vector2(3.6, -0.5), Vector2(9.8, -0.5), Vector2(9.8, 0.4), Vector2(3.6, 0.4)]), trim)
				if s > 1.5:
					ci.draw_rect(Rect2(c + Vector2((1.0 if f > 0 else -3.0), -2.6) * s, Vector2(2.0, 1.4) * s), trim)
			else:
				ci.draw_line(c + Vector2(-4.0, -0.2) * s, c + Vector2(4.0, -0.2) * s, trim, maxf(1.0, s * 0.6))
		"straw":
			fill(ci, _pts(c, s, f, [Vector2(-3.4, 0.0), Vector2(3.4, 0.0), Vector2(3.0, -3.8), Vector2(0.0, -4.4), Vector2(-3.0, -3.8)]), col)
			fill(ci, _pts(c, s, f, [Vector2(-8.6, 0.6), Vector2(8.6, 0.6), Vector2(8.0, -0.3), Vector2(-8.0, -0.3)]), col.darkened(0.08))
			ci.draw_line(c + Vector2(-3.3, -0.9) * s, c + Vector2(3.3, -0.9) * s, trim, maxf(1.0, s * 0.8))
		"beanie":
			fill(ci, _dome(c, s, 4.4, 4.6, 0.6), col)
			fill(ci, _pts(c, s, 1.0, [Vector2(-4.5, 1.2), Vector2(4.5, 1.2), Vector2(4.5, -0.8), Vector2(-4.5, -0.8)]), trim)
		"flat":
			fill(ci, _pts(c, s, f, [Vector2(-4.3, 0.2), Vector2(4.2, 0.2), Vector2(5.0, -0.6), Vector2(2.0, -2.4), Vector2(-3.8, -2.8)]), col)
			if not front:
				fill(ci, _pts(c, s, f, [Vector2(3.4, -0.2), Vector2(6.8, 0.3), Vector2(6.6, 0.9), Vector2(3.4, 0.6)]), trim)
	if rim.a > 0.0 and not front:
		var top := c + Vector2(0, -3.6 if id != "flat" else -2.4) * s
		ci.draw_line(top + Vector2(-2.0 * s, 0.4 * s), top + Vector2(1.6 * s, 0), rim, 1.0)


## Billed or brimmed hats leave an edge at the top of a first-person view.
static func brim_in_view(id: String) -> float:
	match id:
		"dad", "trucker": return 21.0
		"euro": return 18.0
		"flat": return 15.0
		"bucket": return 24.0
		"straw": return 28.0
	return 0.0
