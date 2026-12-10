extends GameScene

var sky: ColorRect


func _ready() -> void:
	sky = make_sky(Rect2(0, 0, W, H), 0.66, 0.15)
	make_fg()
	if synth():
		synth().set_mode(Synth.Mode.CREEK)


func _process(delta: float) -> void:
	time += delta
	set_sky(sky, 0.15 + 0.06 * sin(time * 0.15))
	if Input.is_action_just_pressed("act"):
		done.emit("morning")
	fg.queue_redraw()


func _draw_fg() -> void:
	var ci := fg
	Paint.hills(ci, 0, W, time * 2.0, 172, 46, 0.011, 1.3, Color(0.14, 0.10, 0.26))
	Paint.hills(ci, 0, W, time * 4.0, 192, 22, 0.02, 4.0, Color(0.09, 0.07, 0.17))
	for i in 44:
		var x := fposmod(i * 11.3 - time * 7.0, W + 20.0) - 10.0
		var h := 14.0 + Paint.h1(i) * 18.0
		Paint.pine(ci, x, 214, h, Color(0.05, 0.04, 0.10), Color(0.35, 0.2, 0.4, 0.6))
	ci.draw_rect(Rect2(0, 212, W, H - 212), Color(0.05, 0.04, 0.10))
	# river glint
	for i in 30:
		var x := fposmod(i * 17.0 + time * 12.0, W)
		var y := 228.0 + Paint.h1(i + 9) * 30.0
		ci.draw_rect(Rect2(floorf(x), y, 3 + Paint.h1(i) * 6, 1), Color(0.6, 0.45, 0.7, 0.35))

	PixelFont.draw_centered(ci, W / 2.0, 70, "FIRST LIGHT", Color(1.0, 0.88, 0.78), 4)
	PixelFont.draw_centered(ci, W / 2.0, 100, "A FLY FISHING MORNING", Color(0.9, 0.7, 0.8), 1)
	if fmod(time, 1.4) < 0.9:
		PixelFont.draw_centered(ci, W / 2.0, 150, "PRESS SPACE", Color(1, 1, 1, 0.85), 1)
