class_name LootPickup
extends Node2D

var item: ItemDefinition
var age: float = 0.0

func setup(item_definition: ItemDefinition) -> void:
	item = item_definition

func _process(delta: float) -> void:
	age += delta
	queue_redraw()

func _draw() -> void:
	if item == null:
		return
	var bob := sin(age * 3.0) * 5.0
	var center := Vector2(0.0, bob)
	draw_circle(center, 18.0, Color(item.color, 0.2))
	draw_arc(center, 18.0, 0.0, TAU, 32, item.color, 2.0, true)
	match item.kind:
		ItemDefinition.Kind.MELEE:
			draw_line(center + Vector2(-8.0, 10.0), center + Vector2(9.0, -11.0), item.color, 4.0, true)
		ItemDefinition.Kind.RANGED:
			draw_line(center + Vector2(-11.0, 2.0), center + Vector2(11.0, 2.0), item.color, 5.0, true)
			draw_line(center + Vector2(2.0, 2.0), center + Vector2(2.0, 10.0), item.color, 4.0, true)
		ItemDefinition.Kind.ARMOR:
			draw_colored_polygon(PackedVector2Array([center + Vector2(-10.0, -9.0), center + Vector2(10.0, -9.0), center + Vector2(8.0, 7.0), center + Vector2(0.0, 12.0), center + Vector2(-8.0, 7.0)]), item.color)
		ItemDefinition.Kind.GRENADE:
			draw_circle(center + Vector2(0.0, 3.0), 9.0, item.color)
			draw_line(center + Vector2(2.0, -6.0), center + Vector2(7.0, -12.0), item.color, 3.0, true)
	draw_string(ThemeDB.fallback_font, Vector2(-70.0, -28.0 + bob), item.display_name, HORIZONTAL_ALIGNMENT_CENTER, 140.0, 14, item.color)
