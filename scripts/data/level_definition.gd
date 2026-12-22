class_name LevelDefinition
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var world_size: Vector2 = Vector2(2560.0, 720.0)
@export var background_color: Color = Color(0.035, 0.045, 0.075)
@export var platforms: Array[Rect2] = []
@export var spawn_points: Array[Vector2] = []
@export var loot_item_ids: Array[String] = []
@export var loot_positions: Array[Vector2] = []
