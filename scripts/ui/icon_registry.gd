class_name IconRegistry
extends RefCounted

# Central cache for the custom Fantasy SVG Icon Package (Windows & Android).
# Also provides unified 4-tier Rarity metadata: Common, Rare, Epic, Legendary.

const RARITY_COLORS: Dictionary = {
	"common": Color(0.78, 0.80, 0.85),
	"rare": Color(0.26, 0.65, 1.0),
	"epic": Color(0.77, 0.36, 1.0),
	"legendary": Color(1.0, 0.72, 0.18),
}

const RARITY_BG_TINTS: Dictionary = {
	"common": Color(0.11, 0.12, 0.17, 0.94),
	"rare": Color(0.08, 0.14, 0.24, 0.94),
	"epic": Color(0.16, 0.09, 0.24, 0.94),
	"legendary": Color(0.22, 0.15, 0.06, 0.95),
}

const RARITY_TITLES: Dictionary = {
	"common": "Common",
	"rare": "Rare",
	"epic": "Epic",
	"legendary": "Legendary",
}

const ICON_PATHS: Dictionary = {
	"sword_common": "res://assets/icons/sword_common.svg",
	"sword_rare": "res://assets/icons/sword_rare.svg",
	"sword_epic": "res://assets/icons/sword_epic.svg",
	"sword_legendary": "res://assets/icons/sword_legendary.svg",
	"armor_common": "res://assets/icons/armor_common.svg",
	"armor_rare": "res://assets/icons/armor_rare.svg",
	"armor_epic": "res://assets/icons/armor_epic.svg",
	"armor_legendary": "res://assets/icons/armor_legendary.svg",
	"potion_health": "res://assets/icons/potion_health.svg",
	"potion_power": "res://assets/icons/potion_power.svg",
	"potion_shield": "res://assets/icons/potion_shield.svg",
	"hud_heart": "res://assets/icons/hud_heart.svg",
	"hud_shield": "res://assets/icons/hud_shield.svg",
	"hud_coin": "res://assets/icons/hud_coin.svg",
	"hud_key": "res://assets/icons/hud_key.svg",
	"hud_map": "res://assets/icons/hud_map.svg",
	"hud_gear": "res://assets/icons/hud_gear.svg",
	"hud_quest": "res://assets/icons/hud_quest.svg",
	"hud_pause": "res://assets/icons/hud_pause.svg",
	"hud_crown": "res://assets/icons/hud_crown.svg",
	"hud_shrine": "res://assets/icons/hud_shrine.svg",
	"act_attack": "res://assets/icons/act_attack.svg",
	"act_heavy": "res://assets/icons/act_heavy.svg",
	"act_dodge": "res://assets/icons/act_dodge.svg",
	"act_block": "res://assets/icons/act_block.svg",
	"act_jump": "res://assets/icons/act_jump.svg",
	"act_use": "res://assets/icons/act_use.svg",
	"act_swap": "res://assets/icons/act_swap.svg",
	"act_lock": "res://assets/icons/act_lock.svg",
	"skill_spin": "res://assets/icons/skill_spin.svg",
	"skill_fireball": "res://assets/icons/skill_fireball.svg",
	"skill_aegis": "res://assets/icons/skill_aegis.svg",
	"skill_dash": "res://assets/icons/skill_dash.svg",
}

static var _cache: Dictionary = {}


static func normalize_rarity(rarity: String) -> String:
	var r := rarity.to_lower()
	if r == "mythic":
		return "legendary"
	if r == "uncommon":
		return "rare"
	if RARITY_COLORS.has(r):
		return r
	return "common"


static func get_rarity_color(rarity: String) -> Color:
	var key := normalize_rarity(rarity)
	return RARITY_COLORS.get(key, Color(0.78, 0.80, 0.85)) as Color


static func get_rarity_bg(rarity: String) -> Color:
	var key := normalize_rarity(rarity)
	return RARITY_BG_TINTS.get(key, Color(0.11, 0.12, 0.17, 0.94)) as Color


static func get_rarity_title(rarity: String) -> String:
	var key := normalize_rarity(rarity)
	return str(RARITY_TITLES.get(key, "Common"))


static func get_icon(icon_id: String) -> Texture2D:
	if _cache.has(icon_id):
		return _cache[icon_id] as Texture2D
	var path: String = str(ICON_PATHS.get(icon_id, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	if tex != null:
		_cache[icon_id] = tex
	return tex


static func get_weapon_icon(weapon_id: String) -> Texture2D:
	match weapon_id:
		"rare_sword":
			return get_icon("sword_rare")
		"epic_sword":
			return get_icon("sword_epic")
		"legendary_sword":
			return get_icon("sword_legendary")
		_:
			return get_icon("sword_common")


static func get_armor_icon(armor_id: String) -> Texture2D:
	match armor_id:
		"rare_armor":
			return get_icon("armor_rare")
		"epic_armor":
			return get_icon("armor_epic")
		"legendary_armor":
			return get_icon("armor_legendary")
		_:
			return get_icon("armor_common")


static func get_potion_icon(potion_id: String) -> Texture2D:
	match potion_id:
		"power_potion":
			return get_icon("potion_power")
		"shield_potion":
			return get_icon("potion_shield")
		_:
			return get_icon("potion_health")


static func make_icon_rect(icon_id: String, sz: Vector2 = Vector2(24, 24)) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = get_icon(icon_id)
	tr.custom_minimum_size = sz
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
