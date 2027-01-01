class_name EnemyData
extends Resource

@export var id: String = "skeleton_warrior"
@export var display_name: String = "Skeleton Warrior"
@export var archetype: String = "warrior" # "warrior", "rogue", "slime", "brute", "boss"
@export var max_hp: float = 70.0
@export var move_speed: float = 2.4
@export var chase_speed: float = 4.2
@export var attack_damage: float = 14.0
@export var attack_range: float = 2.1
@export var detect_range: float = 13.0
@export var attack_cooldown: float = 1.45
@export var windup_time: float = 0.45
@export var recovery_time: float = 0.55
@export var poise_max: float = 45.0
@export var gold_min: int = 12
@export var gold_max: int = 24
@export var potion_drop_chance: float = 0.22
@export var model_scale: float = 1.0
