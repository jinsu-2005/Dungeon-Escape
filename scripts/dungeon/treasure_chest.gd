class_name TreasureChest
extends StaticBody3D

@export var chest_id: String = "chest_01"
@export var is_gold_chest: bool = false
@export var gold_reward: int = 35
@export var consumable_reward: String = "health_potion"
@export var consumable_count: int = 1
@export var grant_key_id: String = ""
@export var grant_key_name: String = ""
@export var grant_weapon_id: String = ""
@export var grant_armor_id: String = ""

var opened: bool = false
var _lid_node: Node3D
var _glow_light: OmniLight3D


func _ready() -> void:
	collision_layer = 1 # world solid
	collision_mask = 0

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.55, 0.95, 1.05)
	col.shape = box
	col.position = Vector3(0.0, 0.48, 0.0)
	add_child(col)

	var scene_path := "res://assets/models/props/chest_gold.glb" if is_gold_chest else "res://assets/models/props/chest.glb"
	if ResourceLoader.exists(scene_path):
		var ps := load(scene_path) as PackedScene
		if ps:
			var model := ps.instantiate() as Node3D
			add_child(model)
			_lid_node = model.find_child("chest_lid", true, false) as Node3D
			if _lid_node == null:
				_lid_node = model.find_child("chest_gold_lid", true, false) as Node3D

	# Interaction trigger (layer 6) — generous 2.2m radius so chests always feel responsive
	var area := Area3D.new()
	area.collision_layer = 1 << 5
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	var acol := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.20
	acol.shape = sph
	acol.position = Vector3(0.0, 0.6, 0.0)
	area.add_child(acol)
	add_child(area)

	_glow_light = OmniLight3D.new()
	_glow_light.position = Vector3(0.0, 1.15, 0.0)
	_glow_light.light_color = Color(1.0, 0.82, 0.25) if (is_gold_chest or not grant_weapon_id.is_empty() or not grant_armor_id.is_empty() or not grant_key_id.is_empty()) else Color(1.0, 0.72, 0.35)
	_glow_light.light_energy = 1.35
	_glow_light.omni_range = 4.2
	_glow_light.shadow_enabled = false
	add_child(_glow_light)

	if GameManager.opened_chests.get(chest_id, false):
		opened = true
		if _lid_node:
			_lid_node.rotation_degrees.x = -105.0
		_glow_light.visible = false


func can_interact() -> bool:
	return not opened


func get_interact_prompt() -> String:
	return SaveManager.format_prompt("interact", "Open Chest") if not opened else ""


func interact(_player: Node) -> void:
	if opened:
		return
	opened = true
	GameManager.opened_chests[chest_id] = true
	AudioManager.play_sfx("chest_open", 0.06)
	VFXManager.spawn_gold_burst(global_position + Vector3(0.0, 0.9, 0.0))

	if _lid_node:
		var tw := create_tween()
		tw.tween_property(_lid_node, "rotation_degrees:x", -105.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _glow_light:
		var ltw := create_tween()
		ltw.tween_property(_glow_light, "light_energy", 0.0, 0.55)
		ltw.tween_callback(func() -> void: _glow_light.visible = false)

	var msgs: PackedStringArray = []
	if gold_reward > 0:
		GameManager.add_gold(gold_reward)
		AudioManager.play_sfx("coin", 0.08)
		msgs.append("+%d Gold" % gold_reward)
	if not consumable_reward.is_empty() and consumable_count > 0:
		var nid := GameManager.normalize_consumable_id(consumable_reward)
		var added := GameManager.add_consumable(nid, consumable_count)
		var overflow := consumable_count - added
		var cdata: ConsumableData = GameManager.consumables_db.get(nid)
		if added > 0:
			msgs.append("+%d %s" % [added, cdata.display_name if cdata else nid])
		if overflow > 0:
			var bonus_g := overflow * 20
			GameManager.add_gold(bonus_g)
			msgs.append("+%d Gold (Bag Full)" % bonus_g)
	if not grant_key_id.is_empty():
		GameManager.add_key(grant_key_id, grant_key_name)
		AudioManager.play_sfx("key", 0.05)
	if not grant_weapon_id.is_empty():
		GameManager.unlock_weapon(grant_weapon_id)
		AudioManager.play_sfx("shrine_upgrade", 0.06)
	if not grant_armor_id.is_empty():
		GameManager.grant_armor(grant_armor_id, false)
		AudioManager.play_sfx("shrine_upgrade", 0.06)
	if not msgs.is_empty():
		GameManager.toast_requested.emit("Chest Opened: " + ", ".join(msgs), Color(1.0, 0.86, 0.34))
	GameManager.request_autosave(true)
