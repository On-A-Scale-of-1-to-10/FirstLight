# First Light — a zen fly fishing morning (Godot 4.3 prototype)

Wake up at 5:12, pull a shot of espresso, drive the Tacoma (rod tubes on the roof)
toward a purple sunrise with classic rock on the radio, then fish Cedar Fork Creek.
The fishing is built around two skills: **timing the cast** and **mending the line**.

Everything is procedural: no image or audio files. All art is drawn in code at
480x270 and scaled up with integer scaling. All sound is synthesized at runtime.
That keeps the prototype tiny (~75 KB pck) and lets you tune the feel before
committing to an art pipeline.

## Run it
- **Editor:** open `project.godot` in Godot 4.3+ and press F5.
  Dev keys: F1–F4 jump to title / morning / drive / stream. F6 on the stream
  instantly hooks a fish (debug builds only).
- **Browser:** serve the `web/` folder with any static server
  (`python3 -m http.server` inside it) and open `index.html`.
  `index.html?scene=stream` jumps straight to the creek.
  It's exported *without* threads, so it works on itch.io without special headers.

## Controls
| | |
|---|---|
| Space / Enter / left click | the main action (wake, grind, pull, cast, pick up, reel) |
| Mouse or arrows | aim the cast |
| A / Left | mend upstream |
| D / Right | mend downstream |
| H | toggle hints |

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
scenes/*.gd           title, morning, drive, stream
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
- A fly box: dry fly / nymph / streamer, each with different drift depth and line reading.
- Hatch timing tied to the clock (rises intensify as the sun hits the water).
- Wade to different spots on the creek (a few hand-designed runs).
- A journal page with the morning's catches sketched in.
