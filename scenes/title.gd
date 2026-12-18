extends GameScene

var sky: ColorRect
var choice := 0
var mouse_moved := false


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_moved = true


func _ready() -> void:
	sky = make_sky(Rect2(0, 0, W, H), 0.66, 0.15)
	make_fg()
	if synth():
		synth().set_mode(Synth.Mode.CREEK)


func _process(delta: float) -> void:
	time += delta
	set_sky(sky, 0.15 + 0.06 * sin(time * 0.15))
	if Input.is_action_just_pressed("up"):
		choice = (choice + 2) % 3
	elif Input.is_action_just_pressed("down"):
		choice = (choice + 1) % 3
	var mp := get_global_mouse_position()
	for i in 3:
		if Rect2(W / 2.0 - 90, 134 + i * 14, 180, 12).has_point(mp) and mouse_moved:
			choice = i
	if Input.is_action_just_pressed("act"):
		done.emit(["night", "morning", "map"][choice])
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
	PixelFont.draw_centered(ci, W / 2.0, 100, "NOTHING IS ENOUGH. YOU GO ANYWAY.", Color(0.9, 0.7, 0.8), 1)
	var opts := ["THE NIGHT BEFORE", "BEGIN AT DAWN", "GO STRAIGHT TO THE WATER"]
	for i in 3:
		var on := i == choice
		var y := 137 + i * 14
		var c := Color(1, 0.95, 0.85) if on else Color(0.8, 0.7, 0.8, 0.6)
		PixelFont.draw_centered(ci, W / 2.0, y, opts[i], c, 1)
		if on and fmod(time, 1.2) < 0.85:
			PixelFont.draw(ci, Vector2(W / 2.0 - PixelFont.width(opts[i]) / 2.0 - 10, y), ">", c)
	PixelFont.draw_centered(ci, W / 2.0, 186, "UP / DOWN TO CHOOSE   SPACE TO START", Color(1, 1, 1, 0.4), 1, false)
	PixelFont.draw_centered(ci, W / 2.0, H - 12, "IF YOU'RE CARRYING SOMETHING HEAVY, YOU DON'T HAVE TO CARRY IT ALONE. CALL OR TEXT 988.", Color(1, 1, 1, 0.32), 1, false)
