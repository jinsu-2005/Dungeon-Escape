extends SceneTree

func _initialize() -> void:
	for path: String in [
		"res://assets/models/characters/Knight.glb",
		"res://assets/models/characters/Skeleton_Warrior.glb",
		"res://assets/models/characters/Barbarian.glb",
		"res://assets/models/props/chest.glb",
		"res://assets/models/dungeon/wall_doorway.glb",
		"res://assets/models/sculta/spike_trap.glb",
		"res://assets/models/sculta/runic_lever.glb",
		"res://assets/models/sculta/upgrade_shrine.glb",
		"res://assets/models/sculta/escape_portal.glb",
		"res://assets/models/sculta/dungeon_slime.glb",
	]:
		print("=== ", path, " ===")
		var ps := load(path) as PackedScene
		if ps == null:
			print("  FAILED TO LOAD")
			continue
		var inst := ps.instantiate()
		_dump(inst, 0)
		inst.free()
	quit(0)

func _dump(n: Node, depth: int) -> void:
	if depth > 4:
		return
	var indent := "  ".repeat(depth + 1)
	var extra := ""
	if n is Skeleton3D:
		var sk := n as Skeleton3D
		var bnames: Array[String] = []
		for i in sk.get_bone_count():
			var bn := sk.get_bone_name(i)
			if bn.contains("hand") or bn.contains("head") or bn.contains("chest"):
				bnames.append(bn)
		extra = " [bones=%d key=%s]" % [sk.get_bone_count(), str(bnames)]
	elif n is AnimationPlayer:
		var ap := n as AnimationPlayer
		extra = " [anims=%d sample=%s]" % [ap.get_animation_list().size(), str(Array(ap.get_animation_list()).slice(0, 6))]
	print("%s%s (%s)%s" % [indent, n.name, n.get_class(), extra])
	for c in n.get_children():
		_dump(c, depth + 1)
