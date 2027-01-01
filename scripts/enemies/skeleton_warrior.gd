class_name SkeletonWarrior
extends EnemyBase


func _init() -> void:
	enemy_name = "Skeleton Warrior"
	max_hp = 92.0
	max_poise = 64.0
	move_speed = 2.6
	chase_speed = 4.5
	attack_damage = 14.0
	attack_range = 2.25
	detect_range = 14.0
	windup_time = 0.40
	attack_active_time = 0.28
	recovery_time = 0.72
	gold_min = 14
	gold_max = 24
	potion_drop_chance = 0.22


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Skeleton_Warrior.glb", 1.0)
	_attach_to_bone("handslot.r", "res://assets/models/weapons/sword_1handed.gltf", 1.0)
	_attach_to_bone("handslot.l", "res://assets/models/weapons/shield_round.gltf", 0.95)
