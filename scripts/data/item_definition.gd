class_name ItemDefinition
extends Resource

enum Kind { MELEE, RANGED, ARMOR, GRENADE }

@export var id: String = ""
@export var display_name: String = ""
@export var kind: Kind = Kind.MELEE
@export var damage: float = 0.0
@export var cooldown: float = 0.5
@export var attack_range: float = 64.0
@export var projectile_speed: float = 0.0
@export var armor_absorption: float = 0.0
@export var armor_durability: float = 0.0
@export var explosion_radius: float = 0.0
@export var fuse_time: float = 1.5
@export var knockback: float = 0.0
@export var color: Color = Color.WHITE
@export_multiline var description: String = ""
