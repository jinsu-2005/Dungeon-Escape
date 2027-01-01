class_name PickupItem
extends Node3D

# Supports: "gold", "health_potion", "stamina_tonic", "ironbark_elixir", "fury_draught",
#           "key", "rune", "armor", "weapon"
var item_type: String = "gold"
var amount: int = 10
var key_id: String = ""
var key_name: String = ""
var extra_id: String = ""
var rarity: String = "common"

var _visual: Node3D
var _phase: float = 0.0
var _collected: bool = false
var _base_y: float = 0.45


static func create_pickup(p_type: String, p_amount: int = 10, p_key_id: String = "", p_key_name: String = "") -> PickupItem:
	var item := PickupItem.new()
	item.item_type = p_type
	item.amount = p_amount
	item.key_id = p_key_id
	item.key_name = p_key_name
	if p_type == "key":
		item.rarity = "epic"
	elif p_type in ["ironbark_elixir", "fury_draught"]:
		item.rarity = "rare"
	return item


static func create_gear_pickup(p_type: String, p_extra_id: String, p_rarity: String = "rare") -> PickupItem:
	var item := PickupItem.new()
	item.item_type = p_type
	item.extra_id = p_extra_id
	item.rarity = p_rarity
	item.amount = 1
	return item


func _ready() -> void:
	_phase = randf() * TAU
	_visual = Node3D.new()
	add_child(_visual)

	var model_path := "res://assets/models/props/coin_stack_small.glb"
	var glow_col := Color(1.0, 0.85, 0.22)
	var sc := 1.0
	match item_type:
		"gold":
			model_path = "res://assets/models/props/coin_stack_large.glb" if amount >= 25 else "res://assets/models/props/coin_stack_small.glb"
			glow_col = Color(1.0, 0.84, 0.20)
			sc = 0.85
		"health_potion":
			model_path = "res://assets/models/props/bottle_A_brown.glb"
			glow_col = Color(0.95, 0.20, 0.25)
			sc = 1.15
		"power_potion", "fury_draught":
			model_path = "res://assets/models/props/bottle_C_green.glb"
			glow_col = Color(0.78, 0.30, 1.0)
			sc = 1.15
		"shield_potion", "ironbark_elixir":
			model_path = "res://assets/models/props/bottle_B_brown.glb"
			glow_col = Color(1.0, 0.74, 0.20)
			sc = 1.15
		"stamina_tonic":
			model_path = "res://assets/models/props/bottle_A_brown.glb"
			glow_col = Color(0.95, 0.20, 0.25)
			sc = 1.15
		"key":
			model_path = "res://assets/models/props/key.glb"
			glow_col = Color(1.0, 0.88, 0.30)
			sc = 1.45
		"rune":
			model_path = "res://assets/models/sculta/warden_crown.glb"
			glow_col = GameManager.equipment.get_rarity_color(rarity)
			sc = 0.68
		"armor":
			model_path = "res://assets/models/weapons/shield_spikes_color.gltf"
			glow_col = GameManager.equipment.get_rarity_color(rarity)
			sc = 0.62
		"weapon":
			model_path = "res://assets/models/weapons/axe_2handed.gltf"
			glow_col = GameManager.equipment.get_rarity_color(rarity)
			sc = 0.65

	if ResourceLoader.exists(model_path):
		var ps := load(model_path) as PackedScene
		if ps:
			var inst := ps.instantiate() as Node3D
			inst.scale = Vector3.ONE * sc
			_visual.add_child(inst)
			if item_type in ["health_potion", "power_potion", "shield_potion", "ironbark_elixir", "fury_draught", "key", "rune", "armor", "weapon"]:
				var tint := StandardMaterial3D.new()
				tint.albedo_color = glow_col
				tint.metallic = 0.7 if item_type in ["key", "rune", "armor", "weapon"] else 0.1
				tint.roughness = 0.22
				tint.emission_enabled = true
				tint.emission = glow_col
				tint.emission_energy_multiplier = 1.35 if item_type in ["rune", "armor", "weapon"] else 0.9
				for child in inst.find_children("*", "MeshInstance3D", true, false):
					(child as MeshInstance3D).material_override = tint

	# Color-coded vertical Loot Rarity Pillar Beam for Uncommon..Mythic drops!
	var rmeta: Dictionary = EquipmentSystem.RARITY_META.get(rarity, {})
	var beam_h: float = float(rmeta.get("beam_height", 0.0))
	if beam_h > 0.1 and item_type in ["rune", "armor", "weapon", "key"]:
		var beam_col: Color = rmeta.get("color", glow_col)
		var beam := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.04
		cyl.bottom_radius = 0.16
		cyl.height = beam_h
		cyl.radial_segments = 10
		var bmat := StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		bmat.albedo_color = Color(beam_col.r, beam_col.g, beam_col.b, 0.36)
		cyl.material = bmat
		beam.mesh = cyl
		beam.position = Vector3(0.0, beam_h * 0.5, 0.0)
		add_child(beam)

	var light := OmniLight3D.new()
	light.light_color = glow_col
	light.light_energy = 1.35 if beam_h > 0.1 else 1.1
	light.omni_range = 3.6 if beam_h > 0.1 else 3.2
	light.position = Vector3(0.0, 0.55, 0.0)
	light.shadow_enabled = false
	add_child(light)


func _process(delta: float) -> void:
	if _collected:
		return
	_phase += delta * 2.8
	_visual.rotation.y += delta * 1.9
	_visual.position.y = _base_y + sin(_phase) * 0.14

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var diff := (player.global_position + Vector3(0.0, 0.6, 0.0)) - global_position
	var dist := diff.length()
	if dist < 2.6:
		global_position += diff.normalized() * minf(dist, 9.0 * delta)
	if dist < 0.85:
		_collect()


func _collect() -> void:
	_collected = true
	match item_type:
		"gold":
			GameManager.add_gold(amount)
			AudioManager.play_sfx("coin", 0.12)
			VFXManager.spawn_gold_burst(global_position)
			VFXManager.spawn_damage_number(global_position, "+%d Gold" % amount, Color(1.0, 0.88, 0.28))
		"key":
			GameManager.add_key(key_id, key_name)
			AudioManager.play_sfx("key", 0.06)
			VFXManager.spawn_gold_burst(global_position)
		"rune":
			var rtype := extra_id if not extra_id.is_empty() else "ember"
			var created := GameManager.grant_rune(rtype, rarity)
			AudioManager.play_sfx("key", 0.08, 1.5)
			var rcol := GameManager.equipment.get_rarity_color(rarity)
			VFXManager.spawn_burst(global_position, rcol, 16, 5.2, 0.13, 0.48)
			VFXManager.spawn_damage_number(global_position, GameManager.equipment.format_rune_title(created), rcol, true)
		"armor":
			if not extra_id.is_empty():
				GameManager.grant_armor(extra_id, true)
				AudioManager.play_sfx("shrine_upgrade", 0.08, 1.2)
				var acol := GameManager.equipment.get_rarity_color(rarity)
				VFXManager.spawn_burst(global_position, acol, 18, 5.5, 0.14, 0.50)
		"weapon":
			if not extra_id.is_empty():
				GameManager.unlock_weapon(extra_id)
				AudioManager.play_sfx("shrine_upgrade", 0.06, 1.0)
				var wcol := GameManager.equipment.get_rarity_color(rarity)
				VFXManager.spawn_burst(global_position, wcol, 20, 6.0, 0.15, 0.55)
		_:
			GameManager.add_consumable(item_type, amount)
			AudioManager.play_sfx("coin", 0.10)
			var cdata: ConsumableData = GameManager.consumables_db.get(item_type)
			var cname := cdata.display_name if cdata else item_type
			VFXManager.spawn_damage_number(global_position, "+%d %s" % [amount, cname], Color(0.45, 0.95, 0.65))
	queue_free()
