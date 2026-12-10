class_name GameScene
extends Node2D
## Base for every scene. Layering is: bg node -> sky shader rect -> fg node,
## so painted backdrops can sit behind the sky and everything else on top.

signal done(next_scene: String)

const W := 480
const H := 270

var main: Node
var bg: Node2D
var fg: Node2D
var time := 0.0


func make_bg() -> Node2D:
	bg = Node2D.new()
	add_child(bg)
	bg.draw.connect(_draw_bg)
	return bg


func make_sky(rect: Rect2, horizon: float, progress: float) -> ColorRect:
	var cr := ColorRect.new()
	cr.position = rect.position
	cr.size = rect.size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/sky.gdshader")
	mat.set_shader_parameter("horizon", horizon)
	mat.set_shader_parameter("progress", progress)
	mat.set_shader_parameter("px_size", rect.size)
	cr.material = mat
	add_child(cr)
	return cr


func set_sky(sky: ColorRect, progress: float) -> void:
	(sky.material as ShaderMaterial).set_shader_parameter("progress", progress)


func make_fg() -> Node2D:
	fg = Node2D.new()
	add_child(fg)
	fg.draw.connect(_draw_fg)
	return fg


func _draw_bg() -> void:
	pass


func _draw_fg() -> void:
	pass


func synth() -> Synth:
	if main == null:
		return null
	return main.synth


func game_state() -> Dictionary:
	if main == null:
		return {"calm": 0.6, "espresso": -1.0, "fish": []}
	return main.state


## Panel with a 1px border, used for all UI cards.
func panel(ci: CanvasItem, r: Rect2, alpha := 0.72) -> void:
	ci.draw_rect(r, Color(0.06, 0.04, 0.10, alpha))
	ci.draw_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), Color(0.95, 0.85, 0.75, 0.25), false, 1.0)
