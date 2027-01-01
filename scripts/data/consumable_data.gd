class_name ConsumableData
extends Resource

@export var id: String = "health_potion"
@export var display_name: String = "Health Potion"
@export_multiline var description: String = "Restores 55+ HP & cures Poison/Burn."
@export var rarity: String = "common" # "common", "rare", "epic", "legendary"
@export var price: int = 25
@export var icon_color: Color = Color(0.88, 0.22, 0.25)
@export var heal_amount: float = 55.0
@export var stamina_amount: float = 0.0
@export var buff_type: String = "cleanse_basic" # "", "cleanse_basic", "defense", "fury"
@export var buff_duration: float = 0.0
@export var buff_strength: float = 0.0
