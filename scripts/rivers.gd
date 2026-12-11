class_name Rivers
extends RefCounted
## The three rivers, their (approximate, stylized) courses in lat/lon, and the
## named spots. Each spot defines a "reach": the sequence of water types the
## angler can walk along, plus which fly-fishing method it suits best.
##
## Water types: riffle, run, pool, glassy (flat / glassy tailout), pocket.
## Methods: DRY, STREAMER, NYMPH.

const DRY := 0
const STREAMER := 1
const NYMPH := 2
const METHOD_NAMES := ["DRY FLY", "STREAMER", "EURO NYMPH"]

const WATER := {
	"riffle": {"name": "RIFFLE", "spd": 1.15, "base": 0.55, "w": 0.34, "depth": 0.25},
	"run": {"name": "RUN", "spd": 1.0, "base": 0.30, "w": 0.20, "depth": 0.60},
	"pool": {"name": "POOL", "spd": 0.55, "base": 0.25, "w": 0.16, "depth": 1.00},
	"glassy": {"name": "GLASSY FLAT", "spd": 0.45, "base": 0.75, "w": 0.40, "depth": 0.45},
	"pocket": {"name": "POCKET WATER", "spd": 1.20, "base": 0.40, "w": 0.26, "depth": 0.50},
}

## How willing fish in each water type are to eat each method.
const SUIT := {
	"riffle": [0.45, 0.30, 1.00],
	"run": [0.60, 0.80, 0.80],
	"pool": [0.50, 1.00, 0.30],
	"glassy": [1.00, 0.20, 0.30],
	"pocket": [0.30, 0.55, 1.00],
}

const SPECIES := {
	"brown": {"name": "BROWN TROUT", "back": Color(0.36, 0.30, 0.16), "side": Color(0.80, 0.62, 0.30), "belly": Color(0.97, 0.86, 0.56),
		"stripe": Color(0, 0, 0, 0), "spot": Color(0.14, 0.08, 0.06), "spot2": Color(0.85, 0.25, 0.15)},
	"rainbow": {"name": "RAINBOW TROUT", "back": Color(0.28, 0.36, 0.32), "side": Color(0.62, 0.68, 0.64), "belly": Color(0.96, 0.95, 0.92),
		"stripe": Color(0.92, 0.45, 0.55, 0.8), "spot": Color(0.10, 0.10, 0.12), "spot2": Color(0, 0, 0, 0)},
	"redside": {"name": "REDSIDE RAINBOW", "back": Color(0.24, 0.32, 0.26), "side": Color(0.66, 0.62, 0.58), "belly": Color(0.95, 0.90, 0.86),
		"stripe": Color(0.88, 0.25, 0.30, 0.95), "spot": Color(0.08, 0.08, 0.10), "spot2": Color(0, 0, 0, 0)},
	"brook": {"name": "BROOK TROUT", "back": Color(0.18, 0.24, 0.16), "side": Color(0.36, 0.42, 0.26), "belly": Color(0.96, 0.52, 0.25),
		"stripe": Color(0, 0, 0, 0), "spot": Color(0.88, 0.82, 0.52), "spot2": Color(0.92, 0.22, 0.28)},
	"whitefish": {"name": "MOUNTAIN WHITEFISH", "back": Color(0.38, 0.40, 0.42), "side": Color(0.74, 0.76, 0.78), "belly": Color(0.94, 0.94, 0.95),
		"stripe": Color(0, 0, 0, 0), "spot": Color(0, 0, 0, 0), "spot2": Color(0, 0, 0, 0)},
}

const DATA := [
	{
		"id": "beaverkill", "name": "BEAVERKILL", "where": "CATSKILLS, NEW YORK", "env": "catskill",
		"species": [["brown", 6], ["brook", 2], ["rainbow", 2]], "size": [8.0, 18.0],
		"bounds": [41.905, -75.035, 41.965, -74.845],
		"course": [[41.9455, -74.8450], [41.9440, -74.8580], [41.9370, -74.8900], [41.9335, -74.9100],
			[41.9330, -74.9170], [41.9345, -74.9300], [41.9372, -74.9425], [41.9400, -74.9570],
			[41.9440, -74.9700], [41.9470, -74.9830], [41.9520, -75.0100], [41.9560, -75.0400]],
		"tribs": [{"name": "WILLOWEMOC CREEK", "pts": [[41.9330, -74.9170], [41.9260, -74.9020], [41.9200, -74.8900], [41.9100, -74.8650], [41.9030, -74.8400]]}],
		"lakes": [],
		"towns": [["ROSCOE", 41.9290, -74.9120], ["COOKS FALLS", 41.9505, -74.9800]],
		"edge_label": ["< TO EAST BRANCH DELAWARE", "w"],
		"spots": [
			{"name": "JUNCTION POOL", "ll": [41.9325, -74.9185], "best": 1,
			 "blurb": "WHERE THE WILLOWEMOC MEETS THE BEAVERKILL. TROUT CAN'T DECIDE WHICH RIVER TO RUN UP, SO BIG BROWNS LINGER IN THE DEEP WATER.",
			 "reach": [["riffle", 220], ["run", 180], ["pool", 380], ["glassy", 220], ["riffle", 260]], "start": 2},
			{"name": "BARNHART'S POOL", "ll": [41.9345, -74.9300], "best": 0,
			 "blurb": "A CLASSIC RIFFLE SPILLING INTO A SLOW POOL. FISH SIP MAYFLIES ALONG THE SEAM AND IN THE FLAT TAIL.",
			 "reach": [["run", 200], ["riffle", 280], ["pool", 280], ["glassy", 260], ["run", 220]], "start": 3},
			{"name": "HENDRICKSON'S POOL", "ll": [41.9372, -74.9425], "best": 2,
			 "blurb": "NAMED FOR THE MAN THE HENDRICKSON FLY WAS TIED FOR. BRUTAL ROCKS AND BROKEN WATER. FISH A NYMPH ALONG THE BOTTOM.",
			 "reach": [["pocket", 340], ["riffle", 240], ["pocket", 300], ["run", 220], ["pool", 220]], "start": 0},
			{"name": "CAIRNS POOL", "ll": [41.9400, -74.9570], "best": 0,
			 "blurb": "A LONG, SLOW, GLASSY POOL IN THE NO-KILL WATER. CLEAR AND UNFORGIVING. EVERY CAST HAS TO BE A GOOD ONE.",
			 "reach": [["riffle", 200], ["run", 200], ["glassy", 460], ["pool", 240], ["riffle", 200]], "start": 2},
		],
	},
	{
		"id": "madison", "name": "MADISON", "where": "SOUTHWEST MONTANA", "env": "madison",
		"species": [["brown", 5], ["rainbow", 5], ["whitefish", 2]], "size": [10.0, 21.0],
		"bounds": [44.80, -111.85, 45.30, -111.30],
		"course": [[44.8660, -111.3380], [44.8550, -111.3800], [44.8380, -111.4200], [44.8330, -111.4500],
			[44.8287, -111.4793], [44.8400, -111.4980], [44.8800, -111.5500], [44.9405, -111.5900],
			[45.0000, -111.6300], [45.0615, -111.6700], [45.1500, -111.7200], [45.2290, -111.7520], [45.3000, -111.7480]],
		"tribs": [{"name": "WEST FORK", "pts": [[44.9500, -111.5950], [44.9600, -111.6600], [44.9800, -111.7300]]}],
		"lakes": [["HEBGEN LAKE", 44.8700, -111.3200, 0.040, 0.020], ["QUAKE LAKE", 44.8370, -111.4250, 0.012, 0.024]],
		"towns": [["ENNIS >", 45.2900, -111.7200]],
		"edge_label": ["", ""],
		"spots": [
			{"name": "THREE DOLLAR BRIDGE", "ll": [44.8400, -111.4980], "best": 2,
			 "blurb": "THE TOP OF THE FIFTY MILE RIFFLE, WITH JAGGED PEAKS OVERHEAD. TROUT HOLD BEHIND EVERY BOULDER.",
			 "reach": [["riffle", 300], ["pocket", 400], ["riffle", 280], ["run", 260]], "start": 1},
			{"name": "LYONS BRIDGE", "ll": [44.9405, -111.5900], "best": 0,
			 "blurb": "WHERE THE WADE-ONLY WATER ENDS. LONG RIFFLES WITH SOFT, GLASSY EDGES WHERE FISH LOOK UP.",
			 "reach": [["riffle", 340], ["run", 240], ["glassy", 300], ["riffle", 280], ["run", 200]], "start": 2},
			{"name": "MCATEE BRIDGE", "ll": [45.0615, -111.6700], "best": 1,
			 "blurb": "UNDERCUT WILLOW BANKS AND DEEP, HEAVY RUNS. STRIP A STREAMER TIGHT TO COVER.",
			 "reach": [["run", 300], ["pool", 320], ["run", 250], ["riffle", 220], ["pool", 260]], "start": 1},
			{"name": "VARNEY BRIDGE", "ll": [45.2290, -111.7520], "best": 0,
			 "blurb": "SIDE CHANNELS AND SLICK FLATS. MANY GUIDES CALL THE FLOAT DOWN TO HERE THE BEST DRY FLY WATER ON THE RIVER.",
			 "reach": [["glassy", 300], ["riffle", 250], ["run", 250], ["glassy", 320], ["riffle", 200]], "start": 0},
		],
	},
	{
		"id": "deschutes", "name": "DESCHUTES", "where": "LOWER RIVER, OREGON", "env": "deschutes",
		"species": [["redside", 8], ["whitefish", 2]], "size": [9.0, 19.0],
		"bounds": [44.74, -121.32, 45.24, -120.98],
		"course": [[44.7590, -121.2290], [44.7790, -121.2140], [44.8020, -121.1600], [44.8190, -121.0960],
			[44.8800, -121.0700], [44.9600, -121.0400], [45.0300, -121.0500], [45.0700, -121.0700],
			[45.1200, -121.0800], [45.1750, -121.0820], [45.2120, -121.0640], [45.2350, -121.0500]],
		"tribs": [{"name": "TROUT CREEK", "pts": [[44.8190, -121.0960], [44.8000, -121.0500], [44.7800, -121.0050]]}],
		"lakes": [],
		"towns": [["WARM SPRINGS", 44.7560, -121.2650], ["MAUPIN", 45.1750, -121.1100]],
		"edge_label": ["", ""],
		"spots": [
			{"name": "MECCA FLAT", "ll": [44.7790, -121.2140], "best": 0,
			 "blurb": "JUST BELOW WARM SPRINGS. SLOW BACK EDDIES AND FLATS WHERE REDSIDES SIP CADDIS OFF THE TOP.",
			 "reach": [["run", 250], ["glassy", 360], ["riffle", 240], ["pool", 300], ["glassy", 200]], "start": 1},
			{"name": "TROUT CREEK", "ll": [44.8190, -121.0960], "best": 2,
			 "blurb": "QUICK RIFFLES UNDER THE BASALT RIMROCK. PERFECT WATER FOR A TIGHT LINE AND A HEAVY NYMPH.",
			 "reach": [["riffle", 300], ["pocket", 260], ["riffle", 260], ["run", 240], ["pocket", 200]], "start": 0},
			{"name": "HARPHAM FLAT", "ll": [45.0700, -121.0700], "best": 1,
			 "blurb": "BIG, HEAVY WATER ABOVE MAUPIN. SWING AND STRIP A STREAMER THROUGH THE BOULDER RUNS.",
			 "reach": [["pool", 300], ["run", 300], ["pocket", 260], ["pool", 260], ["riffle", 200]], "start": 1},
			{"name": "BLUE HOLE", "ll": [45.2120, -121.0640], "best": 0,
			 "blurb": "A DEEP GREEN POOL BELOW MAUPIN THAT GOES LONG AND GLASSY AT THE TAIL. WATCH FOR NOSES.",
			 "reach": [["riffle", 200], ["pool", 380], ["glassy", 320], ["run", 240], ["riffle", 160]], "start": 2},
		],
	},
]


static func river(i: int) -> Dictionary:
	return DATA[clampi(i, 0, DATA.size() - 1)]


static func spot(ri: int, si: int) -> Dictionary:
	var r := river(ri)
	return r["spots"][clampi(si, 0, r["spots"].size() - 1)]
