class_name WeaponData
extends Resource

@export var id: String = "common_sword"
@export var display_name: String = "Common Sword"
@export_multiline var description: String = "Reliable iron sword and shield."
@export var rarity: String = "common" # "common", "rare", "epic", "legendary"
@export var price: int = 0
@export var find_hint: String = "Starter Weapon"
@export var style: String = "1h_shield" # "1h_shield", "2h_heavy"
@export var light_damage: float = 22.0
@export var heavy_damage: float = 42.0
@export var stamina_cost_light: float = 12.0
@export var stamina_cost_heavy: float = 25.0
@export var mana_cost_light: float = 0.0
@export var mana_cost_heavy: float = 0.0
@export var reach: float = 2.30
@export var arc_degrees: float = 120.0
@export var knockback: float = 5.5
@export var poise_damage_light: float = 22.0
@export var poise_damage_heavy: float = 55.0
@export var crit_bonus: float = 0.0
@export var block_reduction: float = 0.75
@export var light_duration: float = 0.38
@export var heavy_duration: float = 0.62
@export var hit_window_start: float = 0.12
@export var hit_window_end: float = 0.28
@export var heavy_hit_start: float = 0.24
@export var heavy_hit_end: float = 0.44
@export var trail_color: Color = Color(0.86, 0.88, 0.94, 0.90)
@export var status_id: String = "" # "burn", "frostbite", "poison", "bleed"
@export var status_chance_light: float = 0.0
@export var status_chance_heavy: float = 0.0
@export var status_power: float = 12.0
@export var projectile_pierce: int = 0
@export var heavy_explosive_aoe: float = 0.0
