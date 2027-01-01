class_name WeaponData
extends Resource

@export var id: String = "broadsword"
@export var display_name: String = "Knight's Broadsword & Shield"
@export_multiline var description: String = "Balanced blade and kite shield. Swift combos and reliable guard."
@export var rarity: String = "common" # "common", "uncommon", "rare", "epic", "mythic"
@export var style: String = "1h_shield" # "1h_shield", "2h_heavy", "staff_ranged", "dual_daggers", "crossbow_ranged"
@export var light_damage: float = 20.0
@export var heavy_damage: float = 38.0
@export var stamina_cost_light: float = 12.0
@export var stamina_cost_heavy: float = 26.0
@export var mana_cost_light: float = 0.0
@export var mana_cost_heavy: float = 0.0
@export var reach: float = 2.2
@export var arc_degrees: float = 115.0
@export var knockback: float = 5.5
@export var poise_damage_light: float = 22.0
@export var poise_damage_heavy: float = 55.0
@export var crit_bonus: float = 0.0
@export var block_reduction: float = 0.75
@export var light_duration: float = 0.42
@export var heavy_duration: float = 0.68
@export var hit_window_start: float = 0.14
@export var hit_window_end: float = 0.30
@export var heavy_hit_start: float = 0.28
@export var heavy_hit_end: float = 0.48
@export var trail_color: Color = Color(0.95, 0.85, 0.55, 0.85)
@export var status_id: String = "" # "burn", "frostbite", "poison", "bleed"
@export var status_chance_light: float = 0.0
@export var status_chance_heavy: float = 0.0
@export var status_power: float = 12.0
@export var projectile_pierce: int = 0
@export var heavy_explosive_aoe: float = 0.0
