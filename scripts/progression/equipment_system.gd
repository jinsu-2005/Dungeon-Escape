class_name EquipmentSystem
extends RefCounted

# Simplified 4-Tier Armor System (Common, Rare, Epic, Legendary Armor)
# 1-tap full outfit equip with distinct 3D Knight visual tints & clean stats.

const RARITY_ORDER: Array[String] = ["common", "rare", "epic", "legendary"]
const ARMOR_ORDER: Array[String] = ["common_armor", "rare_armor", "epic_armor", "legendary_armor"]
const ARMOR_SLOTS: Array[String] = ["helm", "cuirass", "greaves"]

const RARITY_META: Dictionary = {
	"common": {
		"title": "Common",
		"mult": 1.00,
		"color": Color(0.78, 0.80, 0.85),
		"beam_height": 0.0,
	},
	"rare": {
		"title": "Rare",
		"mult": 1.25,
		"color": Color(0.26, 0.65, 1.0),
		"beam_height": 2.2,
	},
	"epic": {
		"title": "Epic",
		"mult": 1.50,
		"color": Color(0.77, 0.36, 1.0),
		"beam_height": 3.0,
	},
	"legendary": {
		"title": "Legendary",
		"mult": 1.80,
		"color": Color(1.0, 0.72, 0.18),
		"beam_height": 4.0,
	},
}

const ARMOR_DB: Dictionary = {
	"common_armor": {
		"id": "common_armor",
		"slot": "cuirass",
		"set_id": "common_armor",
		"rarity": "common",
		"display_name": "Common Armor",
		"description": "Sturdy iron knight plate for dungeon explorers.",
		"find_hint": "Starter Armor",
		"price": 0,
		"hp_bonus": 35.0,
		"defense": 0.10,
		"mana_bonus": 0.0,
		"stamina_bonus": 15.0,
		"melee_bonus": 0.0,
		"spell_bonus": 0.0,
		"crit_bonus": 0.0,
		"move_bonus": 0.0,
		"tint": Color(1.0, 1.0, 1.0),
		"helm_tint": Color(1.0, 1.0, 1.0),
		"limb_tint": Color(0.95, 0.96, 1.0),
		"cape_keep_orig": true,
		"cape_color": Color(0.76, 0.14, 0.16),
		"metallic": 0.42,
		"roughness": 0.48,
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
	},
	"rare_armor": {
		"id": "rare_armor",
		"slot": "cuirass",
		"set_id": "rare_armor",
		"rarity": "rare",
		"display_name": "Rare Armor",
		"description": "Royal cobalt-steel plate with frost cape.",
		"find_hint": "Act II Secret Chest or Buy",
		"price": 180,
		"hp_bonus": 95.0,
		"defense": 0.22,
		"mana_bonus": 15.0,
		"stamina_bonus": 30.0,
		"melee_bonus": 0.08,
		"spell_bonus": 0.05,
		"crit_bonus": 0.04,
		"move_bonus": 0.04,
		"tint": Color(0.58, 0.84, 1.0),
		"helm_tint": Color(0.76, 0.92, 1.0),
		"limb_tint": Color(0.46, 0.74, 1.0),
		"cape_keep_orig": false,
		"cape_color": Color(0.14, 0.42, 0.88),
		"metallic": 0.40,
		"roughness": 0.34,
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
	},
	"epic_armor": {
		"id": "epic_armor",
		"slot": "cuirass",
		"set_id": "epic_armor",
		"rarity": "epic",
		"display_name": "Epic Armor",
		"description": "Obsidian-violet plate. Resists Poison & Fire.",
		"find_hint": "Act V / VI Secret Chest or Buy",
		"price": 380,
		"hp_bonus": 170.0,
		"defense": 0.35,
		"mana_bonus": 35.0,
		"stamina_bonus": 45.0,
		"melee_bonus": 0.15,
		"spell_bonus": 0.15,
		"crit_bonus": 0.08,
		"move_bonus": 0.08,
		"tint": Color(0.66, 0.50, 0.96),
		"helm_tint": Color(0.78, 0.62, 1.0),
		"limb_tint": Color(0.52, 0.40, 0.82),
		"cape_keep_orig": false,
		"cape_color": Color(0.54, 0.18, 0.86),
		"metallic": 0.44,
		"roughness": 0.32,
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
	},
	"legendary_armor": {
		"id": "legendary_armor",
		"slot": "cuirass",
		"set_id": "legendary_armor",
		"rarity": "legendary",
		"display_name": "Legendary Armor",
		"description": "Royal gold paladin plate & crimson cape.",
		"find_hint": "Act VII Chest or Buy",
		"price": 700,
		"hp_bonus": 260.0,
		"defense": 0.48,
		"mana_bonus": 55.0,
		"stamina_bonus": 60.0,
		"melee_bonus": 0.24,
		"spell_bonus": 0.24,
		"crit_bonus": 0.14,
		"move_bonus": 0.12,
		"tint": Color(1.0, 0.88, 0.48),
		"helm_tint": Color(1.0, 0.93, 0.60),
		"limb_tint": Color(0.95, 0.80, 0.42),
		"cape_keep_orig": false,
		"cape_color": Color(0.84, 0.12, 0.16),
		"metallic": 0.46,
		"roughness": 0.30,
		"emission": Color(0.0, 0.0, 0.0),
		"emission_energy": 0.0,
	},
}

const SET_DEFINITIONS: Dictionary = {}
const RUNE_TYPES: Dictionary = {
	"ember": {"id": "ember", "title": "Ember", "color": Color(1.0, 0.42, 0.12), "base_damage_pct": 0.0, "base_proc_chance": 0.0, "status_id": "burn", "summary": ""},
}

var owned_armor: Array[String] = ["common_armor"]
var equipped_armor_id: String = "common_armor"
# Kept synced for backward compatibility with any callers reading slot map
var equipped_armor: Dictionary = {
	"helm": "common_armor",
	"cuirass": "common_armor",
	"greaves": "common_armor",
}
var owned_runes: Array[Dictionary] = []
var weapon_sockets: Dictionary = {}
var _next_rune_seq: int = 1


func reset() -> void:
	owned_armor = ["common_armor"]
	equipped_armor_id = "common_armor"
	_sync_slot_dict()
	owned_runes.clear()
	weapon_sockets.clear()
	_next_rune_seq = 1


func _sync_slot_dict() -> void:
	equipped_armor["helm"] = equipped_armor_id
	equipped_armor["cuirass"] = equipped_armor_id
	equipped_armor["greaves"] = equipped_armor_id


static func normalize_armor_id(raw_id: String) -> String:
	if ARMOR_DB.has(raw_id):
		return raw_id
	var low := raw_id.to_lower()
	if low.begins_with("vanguard_"):
		return "rare_armor"
	if low.begins_with("glacial_") or low.begins_with("infernal_") or low.begins_with("blighted_"):
		return "epic_armor"
	if low.begins_with("abyssal_") or low.begins_with("seraph_"):
		return "legendary_armor"
	return "common_armor"


func get_rarity_color(rarity: String) -> Color:
	var key := IconRegistry.normalize_rarity(rarity)
	var meta: Dictionary = RARITY_META.get(key, RARITY_META["common"])
	return meta.get("color", Color.WHITE) as Color


func get_rarity_title(rarity: String) -> String:
	var key := IconRegistry.normalize_rarity(rarity)
	var meta: Dictionary = RARITY_META.get(key, RARITY_META["common"])
	return str(meta.get("title", "Common"))


func get_rarity_multiplier(rarity: String) -> float:
	var key := IconRegistry.normalize_rarity(rarity)
	var meta: Dictionary = RARITY_META.get(key, RARITY_META["common"])
	return float(meta.get("mult", 1.0))


# ================= ARMOR MANAGEMENT =================

func unlock_armor(armor_id: String, auto_equip_if_better: bool = false) -> bool:
	var nid := normalize_armor_id(armor_id)
	if not ARMOR_DB.has(nid):
		return false
	var is_new := not owned_armor.has(nid)
	if is_new:
		owned_armor.append(nid)
	if auto_equip_if_better:
		var item: Dictionary = ARMOR_DB[nid]
		if _rarity_rank(str(item.get("rarity", "common"))) > _rarity_rank(get_armor_rarity(equipped_armor_id)):
			equipped_armor_id = nid
			_sync_slot_dict()
	return is_new


func equip_armor(armor_id: String) -> bool:
	var nid := normalize_armor_id(armor_id)
	if not owned_armor.has(nid) or not ARMOR_DB.has(nid):
		return false
	equipped_armor_id = nid
	_sync_slot_dict()
	return true


func get_equipped_armor_id(_slot: String = "cuirass") -> String:
	return equipped_armor_id


func get_armor_def(armor_id: String) -> Dictionary:
	var nid := normalize_armor_id(armor_id)
	return ARMOR_DB.get(nid, {})


func get_armor_rarity(armor_id: String) -> String:
	var d: Dictionary = get_armor_def(armor_id)
	return str(d.get("rarity", "common"))


func _rarity_rank(rarity: String) -> int:
	var key := IconRegistry.normalize_rarity(rarity)
	var idx := RARITY_ORDER.find(key)
	return idx if idx >= 0 else 0


func get_set_piece_count(set_id: String) -> int:
	return 3 if equipped_armor_id == set_id else 0


func has_set_bonus(set_id: String, _min_pieces: int = 2) -> bool:
	if set_id == "blighted_stalker" or set_id == "infernal_forged":
		return equipped_armor_id in ["epic_armor", "legendary_armor"]
	if set_id == "abyssal_sovereign" or set_id == "celestial_seraph":
		return equipped_armor_id == "legendary_armor"
	if set_id == "glacial_runemail":
		return equipped_armor_id in ["epic_armor", "legendary_armor"]
	return equipped_armor_id == set_id


func get_active_set_summaries() -> Array[String]:
	return []


# ================= ARMOR AGGREGATE STATS =================

func _eq_def() -> Dictionary:
	return ARMOR_DB.get(equipped_armor_id, ARMOR_DB["common_armor"])


func get_total_hp_bonus() -> float:
	return float(_eq_def().get("hp_bonus", 35.0))


func get_total_mana_bonus() -> float:
	return float(_eq_def().get("mana_bonus", 0.0))


func get_total_stamina_bonus() -> float:
	return float(_eq_def().get("stamina_bonus", 15.0))


func get_total_defense_reduction() -> float:
	return clampf(float(_eq_def().get("defense", 0.10)), 0.0, 0.55)


func get_total_melee_bonus() -> float:
	return float(_eq_def().get("melee_bonus", 0.0))


func get_total_spell_bonus() -> float:
	return float(_eq_def().get("spell_bonus", 0.0))


func get_total_crit_bonus() -> float:
	return float(_eq_def().get("crit_bonus", 0.0))


func get_total_move_bonus() -> float:
	return float(_eq_def().get("move_bonus", 0.0))


func get_cooldown_speed_mult() -> float:
	return 1.18 if equipped_armor_id == "legendary_armor" else (1.08 if equipped_armor_id == "epic_armor" else 1.0)


func get_overdrive_charge_mult() -> float:
	return 1.0


func is_poison_immune() -> bool:
	return equipped_armor_id in ["epic_armor", "legendary_armor"]


func get_ice_traction_mult() -> float:
	return 0.78 if equipped_armor_id in ["epic_armor", "legendary_armor"] else 0.30


# ================= 3D KNIGHT ARMOR VISUAL SYNC =================

func apply_armor_visuals_to_knight(knight_root: Node3D, override_armor_id: String = "") -> void:
	if knight_root == null:
		return
	var aid: String = normalize_armor_id(override_armor_id) if not override_armor_id.is_empty() else equipped_armor_id
	var adef: Dictionary = ARMOR_DB.get(aid, ARMOR_DB["common_armor"])
	var body_tint: Color = adef.get("tint", Color.WHITE) as Color
	var helm_tint: Color = adef.get("helm_tint", body_tint) as Color
	var limb_tint: Color = adef.get("limb_tint", body_tint) as Color
	var cape_keep_orig: bool = bool(adef.get("cape_keep_orig", true))
	var cape_col: Color = adef.get("cape_color", Color(0.76, 0.14, 0.16)) as Color
	var met: float = float(adef.get("metallic", 0.45))
	var rough: float = float(adef.get("roughness", 0.42))

	var mesh_names: Array[String] = [
		"Knight_Helmet", "Knight_Body", "Knight_ArmLeft", "Knight_ArmRight",
		"Knight_Cape", "Knight_LegLeft", "Knight_LegRight"
	]
	for mname: String in mesh_names:
		var mi := knight_root.find_child(mname, true, false) as MeshInstance3D
		if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		if not mi.has_meta("orig_surface_mat"):
			var base_mat := mi.get_active_material(0)
			if base_mat != null:
				mi.set_meta("orig_surface_mat", base_mat.duplicate())
		var orig := mi.get_meta("orig_surface_mat", null) as StandardMaterial3D
		if aid == "common_armor":
			# Classic unpainted silver-steel Knight with original KayKit Crimson Cape!
			mi.set_surface_override_material(0, orig.duplicate() if orig != null else null)
			continue
		if mname == "Knight_Cape":
			if cape_keep_orig and orig != null:
				mi.set_surface_override_material(0, orig.duplicate())
			else:
				var cmat := StandardMaterial3D.new()
				cmat.albedo_color = cape_col
				cmat.metallic = 0.06
				cmat.roughness = 0.58
				cmat.emission_enabled = false
				mi.set_surface_override_material(0, cmat)
			continue
		var styled := (orig.duplicate() as StandardMaterial3D) if orig != null else StandardMaterial3D.new()
		if mname == "Knight_Helmet":
			styled.albedo_color = helm_tint
		elif mname == "Knight_Body":
			styled.albedo_color = body_tint
		else:
			styled.albedo_color = limb_tint
		styled.metallic = met
		styled.roughness = rough
		styled.emission_enabled = false
		mi.set_surface_override_material(0, styled)

	# Shield visual strictly follows equipped Armor tier — never tied to Swords!
	for sh_name: String in ["Badge_Shield", "Round_Shield", "Spike_Shield", "Rectangle_Shield"]:
		var sh := knight_root.find_child(sh_name, true, false) as MeshInstance3D
		if sh == null:
			continue
		sh.visible = false
		sh.material_override = null
		if sh.mesh != null and sh.mesh.get_surface_count() > 0:
			if not sh.has_meta("orig_shield_mat"):
				var base_sh := sh.get_active_material(0)
				if base_sh != null:
					sh.set_meta("orig_shield_mat", base_sh.duplicate())
			sh.set_surface_override_material(0, null)

	var target_sh_name := "Badge_Shield"
	var sh_tint := Color(1.0, 1.0, 1.0)
	match aid:
		"rare_armor":
			target_sh_name = "Round_Shield"
			sh_tint = Color(0.72, 0.88, 1.0)
		"epic_armor":
			target_sh_name = "Spike_Shield"
			sh_tint = Color(0.68, 0.54, 0.94)
		"legendary_armor":
			target_sh_name = "Rectangle_Shield"
			sh_tint = Color(1.0, 0.90, 0.56)
	var active_sh := knight_root.find_child(target_sh_name, true, false) as MeshInstance3D
	if active_sh != null:
		active_sh.visible = true
		if aid != "common_armor" and active_sh.mesh != null and active_sh.mesh.get_surface_count() > 0:
			var orig_sh := active_sh.get_meta("orig_shield_mat", null) as StandardMaterial3D
			var sh_mat := (orig_sh.duplicate() as StandardMaterial3D) if orig_sh != null else StandardMaterial3D.new()
			sh_mat.albedo_color = sh_tint
			sh_mat.metallic = met + 0.14
			sh_mat.roughness = maxf(0.24, rough - 0.06)
			sh_mat.emission_enabled = false
			active_sh.set_surface_override_material(0, sh_mat)


# ================= LIGHTWEIGHT COMPATIBILITY STUBS =================

func add_rune(_rune_type: String, _rarity: String = "common") -> Dictionary:
	return {}


func get_socketed_runes(_weapon_id: String) -> Array[Dictionary]:
	return []


func socket_rune(_weapon_id: String, _slot_index: int, _rune_uid: String) -> bool:
	return false


func unsocket_rune(_weapon_id: String, _slot_index: int) -> void:
	pass


func format_rune_title(_rune: Dictionary) -> String:
	return ""


func format_rune_description(_rune: Dictionary) -> String:
	return ""


func ensure_weapon_sockets(_weapon_id: String) -> Array[String]:
	return ["", ""]


func get_rune_by_uid(_uid: String) -> Dictionary:
	return {}


func is_rune_socketed(_uid: String) -> String:
	return ""


func combine_three_runes(_uid_a: String, _uid_b: String, _uid_c: String) -> Dictionary:
	return {}


func get_weapon_rune_damage_bonus(_weapon_id: String) -> float:
	return 0.0


func get_weapon_rune_crit_bonus(_weapon_id: String) -> float:
	return 0.0


func get_weapon_rune_gold_bonus(_weapon_id: String) -> float:
	return 0.0


func get_weapon_rune_lifesteal(_weapon_id: String) -> float:
	return 0.0


# ================= SERIALIZATION =================

func to_dict() -> Dictionary:
	return {
		"owned_armor": owned_armor.duplicate(),
		"equipped_armor_id": equipped_armor_id,
		"equipped_armor": equipped_armor.duplicate(true),
	}


func from_dict(data: Dictionary) -> void:
	reset()
	var saved_armor: Array = data.get("owned_armor", ["common_armor"])
	owned_armor.clear()
	for a in saved_armor:
		var aid := normalize_armor_id(str(a))
		if ARMOR_DB.has(aid) and not owned_armor.has(aid):
			owned_armor.append(aid)
	if not owned_armor.has("common_armor"):
		owned_armor.insert(0, "common_armor")

	var cand_eq: String = str(data.get("equipped_armor_id", ""))
	if cand_eq.is_empty():
		var eq_map: Dictionary = data.get("equipped_armor", {})
		cand_eq = str(eq_map.get("cuirass", "common_armor"))
	var norm_eq := normalize_armor_id(cand_eq)
	equipped_armor_id = norm_eq if owned_armor.has(norm_eq) else "common_armor"
	_sync_slot_dict()
