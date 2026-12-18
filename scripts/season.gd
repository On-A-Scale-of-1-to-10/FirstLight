class_name Season
extends RefCounted
## Time of year. Hatch charts for each river by month (strength 1 sparse .. 3
## the main event), the hook sizes each bug calls for, and the notes in the
## margins. Charts follow published regional hatch charts for the Catskills,
## the Madison (Ennis to Three Forks) and the lower Deschutes, simplified to
## the bugs this game knows.

const MONTHS := ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY",
	"AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]
const MON := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
const DAYS := ["SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"]

## river -> month (1..12) -> {bug: strength}
const CHART := {
	"beaverkill": {
		1: {"midge": 3}, 2: {"midge": 3, "bwo": 1}, 3: {"midge": 2, "bwo": 2},
		4: {"hendrickson": 3, "bwo": 2, "caddis": 2}, 5: {"hendrickson": 2, "sulphur": 2, "caddis": 3},
		6: {"sulphur": 3, "caddis": 2}, 7: {"sulphur": 1, "caddis": 2}, 8: {"caddis": 2, "midge": 1},
		9: {"bwo": 2, "caddis": 1}, 10: {"bwo": 3, "caddis": 1}, 11: {"bwo": 2, "midge": 2},
		12: {"midge": 3, "bwo": 1},
	},
	"madison": {
		1: {"midge": 3, "bwo": 1}, 2: {"midge": 3, "bwo": 2}, 3: {"bwo": 3, "midge": 2},
		4: {"bwo": 3, "caddis": 1}, 5: {"caddis": 3, "bwo": 2},
		6: {"salmonfly": 3, "golden_stone": 2, "caddis": 2, "pmd": 1}, 7: {"pmd": 3, "caddis": 3, "golden_stone": 1},
		8: {"caddis": 2, "pmd": 1}, 9: {"bwo": 2, "caddis": 1}, 10: {"bwo": 3, "midge": 1},
		11: {"midge": 2, "bwo": 2}, 12: {"midge": 3},
	},
	"deschutes": {
		1: {"midge": 3}, 2: {"midge": 2, "bwo": 2}, 3: {"bwo": 3, "caddis": 1},
		4: {"caddis": 2, "bwo": 2}, 5: {"salmonfly": 3, "golden_stone": 3, "caddis": 2, "pmd": 1},
		6: {"golden_stone": 2, "pmd": 3, "caddis": 3, "salmonfly": 1}, 7: {"caddis": 3, "pmd": 2},
		8: {"caddis": 3}, 9: {"caddis": 2, "bwo": 1}, 10: {"bwo": 2, "caddis": 2},
		11: {"bwo": 2, "midge": 2}, 12: {"midge": 3, "bwo": 1},
	},
}

## Hook sizes the naturals call for (bigger number = smaller hook).
const SIZES := {
	"midge": [18, 22], "bwo": [16, 20], "hendrickson": [12, 14], "sulphur": [14, 16],
	"pmd": [16, 18], "caddis": [14, 16], "golden_stone": [6, 10], "salmonfly": [4, 8],
}

## Highs and lows run with the season.
const TEMP_SHIFT := [-30, -26, -18, -10, -3, 3, 8, 7, 1, -8, -19, -28]

## Written in pencil in the margins of the hatch charts, years ago.
const DAD_NOTES := {
	"beaverkill": ["HENDRICKSONS AT 2 PM. DON'T BE LATE.", "SULPHURS AFTER SUPPER. STAY TILL DARK.",
		"WINTER: TINY BLACK MIDGES. SLOW WATER. BE PATIENT."],
	"madison": ["THE WIND WILL COME UP BY NOON. FISH EARLY.", "SALMONFLIES: JUNE, IF THE RUNOFF ALLOWS.",
		"COLD MONTHS: MIDGES IN THE SOFT WATER. SMALL. SMALLER."],
	"deschutes": ["BIG BUGS IN MAY. THE REDSIDES GO CRAZY.", "CADDIS AT DUSK, ALL SUMMER.",
		"BRING THE GOOD JACKET. IT'S A DESERT. IT LIES."],
}

## Written beside the patterns in his tying book.
const BOOK_NOTES := {
	"adams": "WHEN IN DOUBT. -D", "bwo_dry": "GO SMALLER THAN YOU THINK.", "sulphur_dry": "#16, NOT #14. TRUST ME.",
	"red_quill": "THE HENDRICKSON. BEST TWO WEEKS OF THE YEAR.", "pmd_dry": "", "ehc": "SKITTER IT.",
	"stimi": "", "chubby": "UGLY. WORKS.", "gnat": "FOR THE IMPOSSIBLE ONES.",
	"pt": "SAWYER'S FLY. TIE A HUNDRED.", "hares_ear": "MESSIER IS BETTER.", "frenchie": "",
	"rockworm": "", "golden_n": "", "rubberlegs": "THE ONE THAT ALWAYS WORKS.", "zebra": "WINTER BREAD AND BUTTER.",
	"bugger": "FIRST FLY YOU EVER TIED. KEPT IT.", "sculpin_f": "BIG BROWNS. LOW LIGHT.", "cray_f": "",
}

## What each pattern is tied from, in a tying book's shorthand.
const RECIPES := {
	"para": ["TAIL: HACKLE FIBERS", "BODY: DUBBING", "POST: CALF OR POLY", "HACKLE: GRIZZLY, PARACHUTE"],
	"compara": ["TAIL: SPLIT FIBERS", "BODY: DUBBING", "WING: DEER HAIR FAN"],
	"caddis": ["BODY: HARE'S EAR DUBBING", "HACKLE: PALMERED BROWN", "WING: ELK HAIR"],
	"stimi": ["TAIL: ELK HAIR", "BODY: YELLOW DUBBING, PALMERED", "WING: ELK", "THORAX: ORANGE, GRIZZLY"],
	"chubby": ["BODY: FOAM, TWO LAYERS", "LEGS: RUBBER", "WING: WHITE POLY"],
	"gnat": ["BODY: PEACOCK HERL", "HACKLE: GRIZZLY, PALMERED"],
	"nymph": ["TAIL: PHEASANT OR HARE", "BODY: FIBERS OR DUBBING", "RIB: COPPER WIRE", "THORAX: PEACOCK"],
	"larva": ["BODY: GREEN DUBBING", "HEAD: DARK DUBBING"],
	"stone": ["TAIL + LEGS: RUBBER", "BODY: CHENILLE", "WEIGHT: LEAD WIRE"],
	"midge": ["BODY: THREAD", "RIB: SILVER WIRE", "BEAD: TUNGSTEN"],
	"bugger": ["TAIL: MARABOU", "BODY: CHENILLE", "HACKLE: PALMERED"],
	"sculpin": ["TAIL: RABBIT STRIP", "HEAD: WOOL, CLIPPED", "FINS: HEN"],
	"cray": ["CLAWS: RABBIT", "BODY: DUBBING", "SHELL: SCUD BACK"],
}


static func chart(river_id: String, month: int) -> Dictionary:
	return CHART.get(river_id, CHART["beaverkill"]).get(month, {"midge": 2})


## Hatches for the day, weighted by how strong they are this month.
static func hatch_pool(river_id: String, month: int) -> Array:
	var out: Array = []
	var c := chart(river_id, month)
	for b in c:
		for i in int(c[b]):
			out.append(b)
	return out


## Subsurface food shifts with the season too.
static func food(river_id: String, month: int, base: Dictionary) -> Dictionary:
	var c := chart(river_id, month)
	var out := {}
	for b in base:
		var w: float = base[b]
		if Bugs.BUGS[b]["order"] in ["fish", "crust"]:
			out[b] = w
		elif c.has(b):
			out[b] = w * (0.6 + 0.5 * float(c[b])) + 1.2 * float(c[b])
		else:
			out[b] = w * 0.35
	for b in c:
		if not out.has(b):
			out[b] = 1.5 * float(c[b])
	return out


static func size_ok(bug: String, hook: int) -> bool:
	if not SIZES.has(bug):
		return true
	var r: Array = SIZES[bug]
	return hook >= int(r[0]) and hook <= int(r[1])


static func size_text(bug: String) -> String:
	if not SIZES.has(bug):
		return ""
	return "#%d-%d" % [SIZES[bug][0], SIZES[bug][1]]


## Tomorrow, by the clock on this machine.
static func tomorrow() -> Dictionary:
	var unix := Time.get_unix_time_from_system() + 86400.0
	var d := Time.get_date_dict_from_unix_time(int(unix))
	return {"month": int(d["month"]), "day": int(d["day"]), "weekday": int(d["weekday"]), "unix": int(unix)}


static func shift_days(date: Dictionary, days: int) -> Dictionary:
	var unix: int = int(date.get("unix", Time.get_unix_time_from_system())) + days * 86400
	var d := Time.get_date_dict_from_unix_time(unix)
	return {"month": int(d["month"]), "day": int(d["day"]), "weekday": int(d["weekday"]), "unix": unix}


static func date_text(date: Dictionary) -> String:
	return "%s, %s %d" % [DAYS[int(date["weekday"]) % 7], MONTHS[int(date["month"]) - 1], int(date["day"])]


static func winter(month: int) -> bool:
	return month in [11, 12, 1, 2, 3]
