class_name Effect
extends Node2D

var radius: float = 20.0
var lifetime: float = 0.2
var maximum_lifetime: float = 0.2
var color: Color = Color.WHITE

func setup(effect_radius: float, effect_color: Color, duration: float) -> void:
	radius = effect_radius
	color = effect_color
	lifetime = duration
	maximum_lifetime = duration

func _process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var progress := 1.0 - lifetime / maximum_lifetime
	var current_radius := radius * (0.35 + progress * 0.65)
	draw_circle(Vector2.ZERO, current_radius, Color(color, (1.0 - progress) * 0.35))
	draw_arc(Vector2.ZERO, current_radius, 0.0, TAU, 48, Color(color, 1.0 - progress), 3.0, true)
