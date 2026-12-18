# First Light (Godot 4.3)

*Nothing is enough. You go anyway.*

A slow fly fishing game about a man and a river. It runs from the
night before, at an old tying desk, through a 5 AM coffee and a long drive to the water.
At the water it's casting, mending, hatches and fish, but just as much lunch alone on the
tailgate, waiting out rain in the cab, and standing on a bridge counting trout the way
someone used to.

It's a fishing game. It's also about the quiet ways men carry things alone: the
"fine, just busy," the unanswered texts, the habits that outlive whoever gave them to
us, the trying anyway. Nothing is spelled out. The weight is in small details: pencil
in a margin, a second chair, a seat worn to someone else's shape.

> If you're carrying something heavy, you don't have to carry it alone.
> In the US, call or text **988** (Suicide & Crisis Lifeline). Elsewhere, findahelpline.com.

Everything is procedural: no image or audio files. All art is drawn in code at
480x270 and scaled up with integer scaling. All sound is synthesized at runtime.
That keeps the prototype tiny (~75 KB pck) and lets you tune the feel before
committing to an art pipeline.

## Run it
- **Editor:** open `project.godot` in Godot 4.3+ and press F5.
  Dev keys: F1–F5 jump to title / morning / drive / map / stream. On the stream, F6
  instantly hooks a fish and F7 skips ahead to the first hatch (debug builds only).
- **Browser:** serve the `web/` folder with any static server
  (`python3 -m http.server` inside it) and open `index.html`.
  `index.html?scene=map` opens the map; `?scene=stream&river=1&spot=0` drops you at
  Three Dollar Bridge (rivers 0-2, spots 0-3).
  It's exported *without* threads, so it works on itch.io without special headers.

## Controls
| | |
|---|---|
| Space / Enter / left click | the main action (cast, strip, set the hook, reel) |
| A / D (Left / Right) | walk the bank; during a drift: mend, or lead the nymph |
| Mouse, or W / S / Q / E | aim the cast (across / along the river) |
| 1 / 2 / 3 or Tab | dry fly / streamer / euro nymph (each remembers its last fly) |
| R | flip a rock: the rock's underside in one hand, your fly box in the other |
| B | watch the bugs in the air, fly box in hand |
| F | just open the fly box |
| T | take a break: sit a while, lunch on the tailgate, walk up to the bridge, or wait out the rain in the truck |
| Esc or M | back to the map |
| **In the kitchen** | |
| Up / Down, Space | choose a brew method, then menu items |
| Space (hold / tap), Left / Right | each brewing step says what it wants |
| E or X | sip your coffee |
| **On the drive** | |
| Left / Right, Up / Down, Space | at the fork: pick your rig and your route |
| V | switch between the outside view and the cab |
| hold Up / W | a little gas (Down eases off) |
| Space, Left / Right | next station (including static and off), radio volume |
| C | take a drag of the cigarette (lights another when it's burned out) |
| E or X | sip the coffee in the cupholder |
| **Tying knots** | |
| F, pick a fly | opens the knot close-up |
| K | add fresh tippet (double surgeon's knot) |
| mouse / arrows, Space | steady the tag end and push it through the eye |
| Left / Right | twist the wraps |
| Space (timed), E, hold Space | pass through loops as they open, wet it, cinch it, trim |
| Tab / Esc | quick tie / tie it later |
| H | toggle hints |

## The night before
Start from **THE NIGHT BEFORE** on the title screen. It's 11:48 PM at an old tying desk.
- **The hatch chart on the wall**, in fading pencil: every bug each river sees, month by month, with the hook sizes and notes in the margins. The charts follow published regional hatch charts for the Catskills, the Madison and the lower Deschutes.
- **The tying books**: a page for every pattern, with its recipe, what it imitates, whether it's on tomorrow's chart, and sometimes a note in pencil. Pick up to four and choose a hook size for each.
- **The calendar**: the trip is tomorrow by your computer's clock. Flip it a week at a time to fish another season.
- **The phone**: tomorrow's forecast and river gauge for wherever you're going. And a text from your brother, three weeks old. How you answer (or don't) comes back later.
- **The vise**: tie each fly with the mouse, the way your hands would:
  - **Wrap**: circle the mouse around the hook. Each circle lays a turn where you're circling, so drift along the shank as you go. Circle too hard and the thread breaks (click the hook to tie back on). The wrong way unwinds, and a nymph's wire rib has to go the other way.
  - **Tails, wings, posts, legs**: drag the material out to the faint guide's length and angle, then let go.
  - **Dubbing**: hold and scrub up and down the hanging thread to spin it on. Too much makes a fat body.
  - **Hackle**: swipe down the stem to strip the fluff, then wrap it around the post or palmer it down the body in open spirals.
  - **Finish**: whip finish at the head, pull it snug, then hold on the head for a drop of cement. Hold too long and you glue the eye shut.
  - Your wraps build up on the hook as you go, then it settles into the finished fly. Keyboard works too (arrows wind, Space places), but the mouse is the point.

The flies you tie are in tomorrow's box (marked red, labeled "tied last night"). One tied in the right size for what's actually hatching fishes noticeably better than the store-bought one. One in the wrong size fishes a little worse.

**Seasons.** Hatches, what the fish eat under the surface, temperatures and weather all follow the trip month. December on the Beaverkill is mostly midges, cold, and snow flurries. June on the Madison is salmonflies.

## The morning
Choose how to make coffee. Every method is a few small hands-on steps:
- **Espresso:** set the grinder dial fine and grind 18 g, tamp firm and level, then pull the shot and stop at 25-30 seconds as it turns blond.
- **Old school percolator:** fill it to the line, grind coarse-ish, then ride the stove flame so it burbles gently (not a rolling boil), and pull it off when the glass knob looks right. Pour a cup.
- **Drip machine:** crease the filter, grind medium, fill the tank to the 8-cup line, flip the switch and listen to it gurgle. Pour a cup.
- **French press:** grind coarse, take the kettle off just short of the boil (195-205 F), bloom, stir, top off, steep four minutes, and plunge slowly. If you push too hard it spurts. Pour a cup.
- **Truck stop swill:** skip it. There's a stop on the drive with three pots on warmers, styrofoam cups, creamer and sugar, and hot dogs that have been turning since dawn.

Then the morning is yours, with no clock:
- **Sit with the first cup** at the window, first person. Watch the light come up, the feeder swing and the cat sleep, and sip when you like. Sitting a while (or finishing the cup) steadies your hands for the cast.
- **Check the forecast and the gauges** on a tablet. You get the forecast for Roscoe, Ennis or Maupin (sky, highs and lows, wind, hour by hour) and a 7-day hydrograph for the USGS gauge near each river, compared with its median. The readings are simulated, but they're real for the day: high water runs faster and off-color, low water is clear and spooky, and overcast or drizzle makes hatches last longer. Drizzle and fog also show up at the river.
- **Fill a second cup for the road**, or don't, and the cupholder stays empty.
- **Pick a hat** from the pegs by the door: dad hat, floppy bucket hat, trucker snapback, Euro punk flat-brim, wide-brim straw, wool watch cap, tweed flat cap, or none. It's on your head at the river, in the driver's seat, and (as the brim at the top of your view) in the cab.

## Taking a break (T at the river)
- **Sit a while**: first person, the sun coming up, birdsong.
- **Lunch on the tailgate**: the river below, a sandwich in wax paper and a second one you packed out of habit, a thermos with someone else's initials, a second chair set up beside the truck. E to eat, hold Space to pour, Up to check the phone (no service).
- **Walk up to the bridge**: the Covered Bridge, Varney Bridge or the Maupin bridge. Look down at trout holding over the cobble. How they're feeding tells you what to tie on: hugging the bottom, flashing at nymphs, or rising. Space counts them, the way he did.
- **Wait out the rain in the truck** (when it rains): drops gather and run down the windshield, the glass fogs (drag the mouse to wipe it), Space for the wipers, the radio low. If you wrote back to your brother last night, the phone lights up. After the rain, the olives often come off.

Rain comes through on drizzly days and sometimes on gray ones. Fish go quiet while it pours.

## Tying knots
Picking a fly from the box opens a close-up of your hands' work (no hands drawn, just the line and the fly). It's drawn like a knot diagram coming to life:
- **Improved clinch knot** for dry flies and nymphs: thread the eye, twist five turns, go back through the little loop, through the big loop, wet it, cinch it down, trim the tag.
- **Non-slip loop knot** for streamers: tie a loose overhand, thread the eye, back through the overhand, four turns, back in from the other side, then cinch it so the streamer swims on a little open loop.
- **Double surgeon's knot** (press **K**) for fresh tippet on the leader: lay them side by side, loop both, pass through twice, pull all four ends, and trim both tags.

The tag end trembles a little, less when your morning was calm. Loops ease open and shut, so you pass the tag through when they're open. A wet knot cinches smoothly with a steady pull. A dry one grabs and heats, so you have to ease off. Every tie uses up a bit of tippet, so add more when it runs short.

Good knots hold a little more pressure when a big fish leans on them. A sloppy knot can give, leaving that telltale curly pigtail. After a snag or a break-off there's nothing on the end until you retie. **Tab** quick-ties an average knot if you'd rather just fish.

## The drive (slow TV)
At the fork you choose how long the morning lasts: the **highway** (about a minute),
the **back roads** (about 8 minutes, 41 miles) or **the long way** (about 18 minutes,
76 miles). A GPS on the dash always shows the route, where you are and your ETA, so you
know you'll get there. The view drifts every minute or two between the side-on shot of
the Tacoma and first person from the cab: the road through the windshield, a pine air
freshener swinging from the mirror, the radio's glowing face and knobs, espresso
steaming in the cupholder, and a cigarette smoldering in the ashtray. The country
changes as you go (forest, farmland with barns and hay, a river valley, a small town
with porch lights and a diner sign, open sage hills), and the sun comes up the whole way.
Pick a rig at the fork: the **new Tacoma**, an **old '87 pickup** (slide-rule AM/FM dial, fuzzy dice), a **Subaru wagon** (roof box, an old fly hanging from the mirror), or an **old camper van** (tape deck, beads, top speed: scenic). Each looks different from the outside and from the driver's seat.

Hold **Up** for a little gas. The miles and the sunrise fly by, but a radar detector on the dash starts to chirp. Ease off in a couple of seconds and you're nearly at the exit. Push it too long and there are lights in the mirror: a short, polite conversation that adds a few minutes. The first time you get a warning. After that it's a ticket, and your hands are a little less steady at the water.

The radio cycles through three stations, a dead AM station that's mostly static with a song drifting in and out, and off.

Nothing to win. Just the drive.

## Rivers and spots
Courses are stylized from real coordinates; spot names are what anglers actually call them.

| River | Spots |
|---|---|
| **Beaverkill** (Catskills, NY) | Junction Pool, Barnhart's Pool, Hendrickson's Pool, Cairns Pool |
| **Madison** (Montana) | Three Dollar Bridge, Lyons Bridge, McAtee Bridge, Varney Bridge |
| **Deschutes** (lower river, Oregon) | Mecca Flat, Trout Creek, Harpham Flat, Blue Hole |

Each spot is a walkable reach of 1,100-1,300 world units built from water types
(`scripts/rivers.gd`). The river bends: the sim runs in straight river coordinates and
`Reach.warp_y()` bends and widens it only for drawing, so pools swell out into the bends and
riffles pinch in. Downed trees angle out from the banks. They break the current, fish hold
off their tips, and a sunk nymph or streamer can snag on one. Each river has its own scenery: hardwoods and Catskill hills, sage,
willows and the snowcapped Madison Range, or basalt rimrock and juniper on the Deschutes.

| Water | Looks like | Best for |
|---|---|---|
| Riffle | fast, shallow, twinkling chop | euro nymph |
| Pocket water | boulders with pillows and soft pockets behind them | euro nymph |
| Run | medium depth and speed | everything, streamers especially |
| Pool | deep, dark, slow | streamer |
| Glassy flat | slow, smooth, reflective; fish see everything | dry fly |

The water type under your aim point is shown next to the reticle, green when it suits the
rig you have on. Fish are only visible in clear, slow water. In broken water you have to read it.

## How the systems work
**Espresso → calm.** Grind (release at 18 g), tamp (press when the needle is level),
pull (let go at 25–30 s). The score becomes `calm`, which widens the casting
timing window and the hook-set window at the stream. A good shot gives steady hands.

**The creek is isometric.** The simulation runs in flat world coordinates (x downstream,
y across, z height). Everything is drawn through `P()` / `P3()`, a 2:1 isometric
projection, so the river runs diagonally across the screen and the fly line arcs through
real 3D space. Its shadow on the water shows how high it is.

**The cast** (`stream.gd::_st_backcast / _release_cast / _st_forward / _st_laydown`) is slow
and flowing. Hold Space: the rod sweeps up over about 1.7 s, the line peels off the water and
unrolls behind you. At the moment it straightens you hear a soft tick and see a glint; let go.
The forward loop unrolls over 1.4 s and the line settles onto the water, the fly touching first.
In the middle of a drift, holding Space picks the line up straight into the next backcast.
A quick tap just retrieves. Early = tailing loop (short, piled line). Very early =
the rod never loaded. Late = the line sags and slaps the water, which spooks fish.
Landing right on a fish's head spooks it too, so lead it by a rod length upstream.

**The line** (`_simulate_line`) is a 22-point rope. Every point on the water drifts with
the current *under that point*. Constraints keep it from stretching. The creek has
lanes: slow edges, a fast tongue in the middle and slack pockets behind rocks. Cast
across the tongue and the middle of the line races ahead, bellies downstream and drags
the fly. Drag is measured directly as how far the constraints yank the fly each frame
(the DRIFT meter).

**Mending.** A/D flips the belly upstream or downstream and shakes out a little slack.
Mend too hard or when there's no belly and you twitch the fly yourself. A drag-free
drift over a fish gets a rise. If you drag the fly over a fish, it gets wary and then
bolts. In bot testing, a perfect caster who never mended got 0 rises in 13 casts. The
same caster mending got 11 in 12.

**Dry fly.** Fish rise only to a fly drifting with almost no drag, and only when they're
feeding. Watch for **refusals**: a small bulge with no take. Strike on one and you've
blown it. Landing the line over a fish ("lining" it) or slapping a cast near one
spooks it, especially on glassy water.

**Streamer.** Cast across, let it sink, then tap Space to strip. A moving fly draws a
follow; you'll see the shadow chasing. Fish eat on the **pause** after a few strips.
Strip nonstop and they give up; pause too long and they lose interest; they often turn
away at your feet. On the thump, strip-set (tap) immediately. Hold Space to recast.

**Euro nymph.** A short lob upstream. The flies sink, then tick along the bottom slower
than the surface current. A/D swings the rod to *lead* them. The CONTACT meter shows
whether you're in touch. Get too far ahead and you drag the flies up off the bottom (no
takes, and fish get wary). Fall behind and you're slack, so you can't see the orange sighter
twitch when a fish eats. Set on the twitch.

Bot results with perfect casting (3-4 minute sessions):
dry fly at Cairns with mends 7 fish in 15 casts; euro nymph at Hendrickson's with
good contact 5 in 16, sloppy contact 0 hooked; streamer at McAtee with a strip-pause
rhythm 5 in 25, nonstop stripping 0 in 30. Real hands will do worse.

**Matching the hatch** (`scripts/bugs.gd`). Every river has its own bugs: Hendricksons,
Sulphurs and caddis on the Beaverkill; PMDs, caddis, golden stones and salmonflies on the
Madison; caddis and salmonflies on the Deschutes. Each water type favors different food
(caddis and stoneflies in riffles and pockets, mayflies and midges in slow water).
- **Flip a rock (R):** the critters under it are a sample of what's drifting in the water
  where you stand. Nothing is labeled. Compare the nymphs to the flies in your box by shape,
  size and color, and tie one on. You get a verdict ("A DEAD RINGER", "THE RIGHT IDEA,
  WRONG SIZE"...). Sculpins and crayfish under the rock mean a streamer is a good idea.
- **Hatches** come off on a schedule you can't see. A minute or so before one, that bug's
  nymphs get active (and show up on rocks). During it, adults fill the air, fish rise more
  often, and swallows start working the water.
- **Watch the bugs (B):** a close look at what's flying. Match the dun, caddis or stonefly
  in your dry fly box.
- A matched fly multiplies takes by up to 1.8x. The wrong fly drops them to about 0.35x and
  draws more refusals. Generic patterns (Parachute Adams, Hare's Ear, Woolly Bugger) sit in
  between. In bot tests, a hatch-matched dry caught 12 fish in 19 casts against 10 in 27 with
  an Adams. A matched nymph at Trout Creek hooked 5 in 27, against 0 in 35 with a Hare's Ear.

**Sit a while (T).** At any spot, sit down on the bank. The view drops into first person,
looking across the river: the far country of that river, the sun coming up over roughly four
minutes, glitter on the water, mist burning off, birds crossing, the odd rise, your rod
leaning beside you and the coffee steaming. The creek and birdsong come up. Every so often
a quiet thought drifts by. The lines live in `scripts/thoughts.gd`, so put your
own words there. There's nothing to catch and nothing to do. Space or T gets you back up.

**The take.** After the rise, wait a beat (~0.1 s), then lift. Too quick pulls it out of
the fish's mouth, and too slow means it spits the fly. To fight the fish, hold to reel
while it rests and ease off when it runs. Too much tension for too long snaps the
tippet. Every fish is released.

## Files
```
main.gd               scene flow, fades, input map, carries `calm` between scenes
scripts/synth.gd      runtime audio: 3 original rock riffs through a "dashboard speaker"
                      band-pass, creek/kitchen ambience, birds, cast/splash/reel FX
scripts/paint.gd      pixel painting helpers (pines, ridges, ellipses, rings)
scripts/pixel_font.gd 3x5 bitmap font
shaders/sky.gdshader  the purple sunrise (progress 0 night -> 1 sunrise -> 1.5 morning)
shaders/post.gdshader Bayer dither + posterize + violet shadows + vignette over everything
scripts/rivers.gd     the three rivers: lat/lon courses, named spots, water types,
                      method suitability, species per river
scripts/reach.gd      builds a walkable reach from a spot: current field, rocks, logs,
                      bends (display warp), baked water texture
scripts/bugs.gd       insects, river food webs, the 19 flies, match scoring, sprite drawing
tools/make_sprites.py paints the flies, nymphs, adults, rock and hands as vector art at 8x
                      with cairo, then shrinks them to pixel art in assets/sprites/.
                      Rerun it after changing a pattern: `python3 tools/make_sprites.py --sheet`
scenes/*.gd           title, morning, drive, map, stream
```

## Getting closer to Children of Morta
Morta's look comes mostly from **hand-painted pixel sprites lit by dynamic 2D lights**.
The palette is dense and the shadows are soft. A suggested path from here:
1. Keep the 480x270 viewport and integer scaling (already set up).
2. Replace the `_draw` code one layer at a time with painted sprites in Aseprite:
   the angler, then the truck, then terrain tiles. Paint a **normal map** for each.
3. Add `PointLight2D`/`DirectionalLight2D` for the sun and the kitchen lamp. Use a
   `CanvasModulate` driven by the same `progress` value as the sky, so the whole
   world warms up as the sun rises.
4. Keep `post.gdshader` as the final grade so everything sits in one palette.
5. Add particles (`GPUParticles2D`): mist, dust in the lamp light, rising trout rings.

## Audio
The radio plays three **original** riffs with invented band names. For real classic
rock you'll need licensed tracks. Drop them in as `AudioStreamPlayer`s per station,
add a band-pass `AudioEffectFilter` on a "Radio" bus, and keep `synth.gd` for ambience
and FX. Browsers block sound until the first click or keypress; the title screen covers that.

## Ideas for next steps
- Tie your own flies at the kitchen table before the drive.
- Spinner falls in the evening, terrestrials in summer.
- Wading out into the river, and fishing the far bank.
- A journal page with the morning's catches sketched in (catches are already recorded).
