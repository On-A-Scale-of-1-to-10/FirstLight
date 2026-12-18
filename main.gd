extends Node
## Root of the game. Owns the audio synth, the global post-process pass,
## scene-to-scene fades and the little bit of state that carries across
## the morning (how good the espresso was -> how calm your hands are).

const SCENES := {
	"night": preload("res://scenes/night.gd"),
	"title": preload("res://scenes/title.gd"),
	"morning": preload("res://scenes/morning.gd"),
	"drive": preload("res://scenes/drive.gd"),
	"map": preload("res://scenes/map.gd"),
	"stream": preload("res://scenes/stream.gd"),
}

var synth: Synth
var state := {"calm": 0.6, "espresso": -1.0, "fish": [], "river": 0, "spot": 0,
	"brew": "espresso", "road_cup": true, "hat": "dad", "vehicle": 0, "dawn": 0.15,
	"tickets": 0, "day": []}

var world: Node2D
var fade: ColorRect
var current: Node
var busy := false


func _ready() -> void:
	_setup_input()
	var drng := RandomNumberGenerator.new()
	drng.randomize()
	state["date"] = Season.tomorrow()
	state["day"] = Kit.make_day(drng, int(state["date"]["month"]))
	world = Node2D.new()
	add_child(world)

	synth = Synth.new()
	add_child(synth)

	# Whole-screen stylizing pass: ordered dither + soft posterize + vignette.
	var post_layer := CanvasLayer.new()
	post_layer.layer = 50
	add_child(post_layer)
	var post := ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/post.gdshader")
	post.material = mat
	post_layer.add_child(post)

	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)
	fade = ColorRect.new()
	fade.color = Color(0.03, 0.02, 0.06, 1.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade)

	var start := "title"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			start = a.substr(8)
	if OS.has_feature("web"):
		# index.html?scene=stream jumps straight to a scene (handy for testing)
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('scene') || ''")
		if q is String and SCENES.has(q):
			start = q
		if OS.is_debug_build():
			# test fixtures: jump into the middle of a scene for screenshots
			var dev := {}
			for key in ["brew", "step", "mphase", "vehicle", "view", "cop", "stop", "hat", "sky", "route", "el", "tab", "knot", "kstep", "rain", "rest", "nview", "tstep"]:
				var dv = JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s') || ''" % key)
				if dv is String and dv != "":
					dev[key] = dv
			state["dev"] = dev
			if dev.has("hat"):
				state["hat"] = dev["hat"]
			if dev.has("vehicle"):
				state["vehicle"] = int(dev["vehicle"])
			if dev.has("brew"):
				state["brew"] = dev["brew"]
			if dev.has("sky"):
				for dd in state["day"]:
					dd["sky"] = dev["sky"]
		for key in ["river", "spot"]:
			var v = JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s') || ''" % key)
			if v is String and v.is_valid_int():
				state[key] = int(v)
	goto(start)


func goto(scene_name: String) -> void:
	if busy or not SCENES.has(scene_name):
		return
	busy = true
	if current != null:
		var tw := create_tween()
		tw.tween_property(fade, "color:a", 1.0, 1.2)
		await tw.finished
		current.queue_free()
		current = null
	var s: GameScene = SCENES[scene_name].new()
	s.main = self
	s.done.connect(goto)
	world.add_child(s)
	current = s
	var tw2 := create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 1.8)
	await tw2.finished
	busy = false


func _unhandled_input(event: InputEvent) -> void:
	# Dev shortcuts: F1-F4 jump between scenes.
	if not OS.is_debug_build():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F1: goto("title")
			KEY_F2: goto("morning")
			KEY_F3: goto("drive")
			KEY_F4: goto("map")
			KEY_F5: goto("stream")


func _setup_input() -> void:
	_action("act", [KEY_SPACE, KEY_ENTER], MOUSE_BUTTON_LEFT)
	_action("left", [KEY_A, KEY_LEFT])
	_action("right", [KEY_D, KEY_RIGHT])
	_action("up", [KEY_W, KEY_UP])
	_action("down", [KEY_S, KEY_DOWN])
	_action("hints", [KEY_H])
	_action("back", [KEY_ESCAPE, KEY_M])
	_action("aim_up_stream", [KEY_Q])
	_action("aim_down_stream", [KEY_E])
	_action("rig1", [KEY_1])
	_action("rig2", [KEY_2])
	_action("rig3", [KEY_3])
	_action("rig_next", [KEY_TAB])
	_action("flip", [KEY_R])
	_action("study", [KEY_B])
	_action("flybox", [KEY_F])
	_action("sit", [KEY_T])
	_action("knot", [KEY_K])
	_action("view", [KEY_V])
	_action("smoke", [KEY_C])
	_action("sip", [KEY_E, KEY_X])


func _action(action_name: String, keys: Array, mouse_button: int = -1) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action_name, e)
	if mouse_button >= 0:
		var m := InputEventMouseButton.new()
		m.button_index = mouse_button
		InputMap.action_add_event(action_name, m)
