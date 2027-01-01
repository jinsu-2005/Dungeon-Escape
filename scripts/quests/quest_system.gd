class_name QuestSystem
extends RefCounted

# Streamlined 8-Quest System across 4 Hub NPCs (2 quests per NPC).
# Meeting/talking to an NPC (or entering their wing) unlocks ALL of that NPC's quests.
# All rewards are clean Gold + Potions (never weapons, armor, or runes).

const NPC_DB: Dictionary = {
	"vex": {
		"id": "vex",
		"name": "Hunter Vex",
		"title": "Dungeon Scout",
		"model": "res://assets/models/characters/Rogue_Hooded.glb",
		"accent": Color(0.46, 0.94, 0.54),
		"greeting": "Clear monsters and defeat the Crypt Necrolord for Gold & Potions!",
		"quests": ["q_vex_crypt_cull", "q_vex_necrolord"],
	},
	"lyra": {
		"id": "lyra",
		"name": "Archivist Lyra",
		"title": "Ice Vault Guide",
		"model": "res://assets/models/characters/Mage.glb",
		"accent": Color(0.42, 0.88, 1.0),
		"greeting": "Defeat the Frost Lich in the Frozen Catacombs to break his Ice Seal!",
		"quests": ["q_lyra_ice_foes", "q_lyra_frost_lich"],
	},
	"torin": {
		"id": "torin",
		"name": "Blacksmith Torin",
		"title": "Forge Master",
		"model": "res://assets/models/characters/Barbarian.glb",
		"accent": Color(1.0, 0.56, 0.22),
		"greeting": "Power up at a Blue Shrine and smash the Forge Golem in the west!",
		"quests": ["q_torin_shrine_upgrade", "q_torin_forge_golem"],
	},
	"morwen": {
		"id": "morwen",
		"name": "Alchemist Morwen",
		"title": "Mire & Star Seer",
		"model": "res://assets/models/characters/Rogue.glb",
		"accent": Color(0.40, 0.96, 0.56),
		"greeting": "Purge the Blighted Matriarch and conquer the Astral Seraph for big Gold rewards!",
		"quests": ["q_morwen_matriarch", "q_morwen_seraph"],
	},
}

const QUEST_ORDER: Array[String] = [
	"q_vex_crypt_cull",
	"q_vex_necrolord",
	"q_lyra_ice_foes",
	"q_lyra_frost_lich",
	"q_torin_shrine_upgrade",
	"q_torin_forge_golem",
	"q_morwen_matriarch",
	"q_morwen_seraph",
]

const QUEST_DB: Dictionary = {
	# --- Hunter Vex (Act I) ---
	"q_vex_crypt_cull": {
		"id": "q_vex_crypt_cull",
		"npc_id": "vex",
		"title": "Clear 6 Monsters",
		"description": "Defeat any 6 monsters in the dungeon.",
		"objective_type": "any_kills",
		"target_id": "",
		"goal": 6,
		"offer_line": "Defeat 6 dungeon monsters for Gold and Health Potions.",
		"complete_line": "Well fought! Claim your Gold and Health Potions.",
		"reward_xp": 110,
		"reward_gold": 120,
		"reward_potion_id": "health_potion",
		"reward_potion_count": 2,
	},
	"q_vex_necrolord": {
		"id": "q_vex_necrolord",
		"npc_id": "vex",
		"title": "Defeat Crypt Necrolord",
		"description": "Beat the Crypt Necrolord in the Ossuary Vault.",
		"objective_type": "species_kills",
		"target_id": "crypt_necrolord",
		"goal": 1,
		"offer_line": "Hunt down the Crypt Necrolord west of the Crypts.",
		"complete_line": "One sub-boss down! Take this Gold and Power Potions.",
		"reward_xp": 220,
		"reward_gold": 250,
		"reward_potion_id": "power_potion",
		"reward_potion_count": 2,
	},

	# --- Archivist Lyra (Act IV) ---
	"q_lyra_ice_foes": {
		"id": "q_lyra_ice_foes",
		"npc_id": "lyra",
		"title": "Clear 4 Ice Monsters",
		"description": "Defeat 4 Wraiths, Stalkers or Assassins in the Ice Vaults.",
		"objective_type": "group_kills",
		"target_id": "frost_wraith,shadow_assassin,plague_stalker",
		"goal": 4,
		"offer_line": "Clear 4 monsters stalking the Frozen Catacombs.",
		"complete_line": "The icy halls are safer now! Claim your reward.",
		"reward_xp": 190,
		"reward_gold": 200,
		"reward_potion_id": "power_potion",
		"reward_potion_count": 2,
	},
	"q_lyra_frost_lich": {
		"id": "q_lyra_frost_lich",
		"npc_id": "lyra",
		"title": "Defeat the Frost Lich",
		"description": "Smash his ice pillars and beat the Frost Lich.",
		"objective_type": "species_kills",
		"target_id": "frost_lich_sovereign",
		"goal": 1,
		"offer_line": "Break the Lich's glowing ice pillars first, then strike!",
		"complete_line": "The eternal winter is broken! Take this Gold & Shield Potions.",
		"reward_xp": 360,
		"reward_gold": 350,
		"reward_potion_id": "shield_potion",
		"reward_potion_count": 2,
	},

	# --- Blacksmith Torin (Act V) ---
	"q_torin_shrine_upgrade": {
		"id": "q_torin_shrine_upgrade",
		"npc_id": "torin",
		"title": "Upgrade at a Shrine",
		"description": "Buy any 1 upgrade at a Blue Runic Shrine.",
		"objective_type": "shrine_upgrade",
		"target_id": "",
		"goal": 1,
		"offer_line": "Visit any glowing Blue Shrine and upgrade your hero once.",
		"complete_line": "Stronger already! Take this Gold and Health Potions.",
		"reward_xp": 150,
		"reward_gold": 180,
		"reward_potion_id": "health_potion",
		"reward_potion_count": 3,
	},
	"q_torin_forge_golem": {
		"id": "q_torin_forge_golem",
		"npc_id": "torin",
		"title": "Defeat the Forge Golem",
		"description": "Beat the Infernal Forge Golem in the Lava Forge.",
		"objective_type": "species_kills",
		"target_id": "infernal_forge_golem",
		"goal": 1,
		"offer_line": "Smash the giant Forge Golem guarding the west wing!",
		"complete_line": "The Forge is free! Spend this Gold on better gear!",
		"reward_xp": 420,
		"reward_gold": 400,
		"reward_potion_id": "shield_potion",
		"reward_potion_count": 2,
	},

	# --- Alchemist Morwen (Acts VI & VII) ---
	"q_morwen_matriarch": {
		"id": "q_morwen_matriarch",
		"npc_id": "morwen",
		"title": "Defeat Blighted Matriarch",
		"description": "Smash her cauldrons and beat the Blighted Matriarch.",
		"objective_type": "species_kills",
		"target_id": "blighted_matriarch",
		"goal": 1,
		"offer_line": "Smash her green cauldrons fast so she cannot heal!",
		"complete_line": "The swamp is cleansed! Claim your Gold & Health Potions.",
		"reward_xp": 440,
		"reward_gold": 420,
		"reward_potion_id": "health_potion",
		"reward_potion_count": 3,
	},
	"q_morwen_seraph": {
		"id": "q_morwen_seraph",
		"npc_id": "morwen",
		"title": "Defeat the Astral Seraph",
		"description": "Beat the Astral Seraph at the top of the Star Citadel.",
		"objective_type": "species_kills",
		"target_id": "astral_seraph",
		"goal": 1,
		"offer_line": "Climb to the Star Citadel's peak and face the Astral Seraph!",
		"complete_line": "Incredible victory! Claim this huge Gold & Power Potion bounty!",
		"reward_xp": 550,
		"reward_gold": 550,
		"reward_potion_id": "power_potion",
		"reward_potion_count": 3,
	},
}

const LORE_TOMES_DB: Array[Dictionary] = [
	{
		"id": "tome_01_oath", "act": "Act I — Entrance", "room_id": "room_01_entrance",
		"title": "I. The Five Seals",
		"text": "Five sub-bosses seal the Obsidian Warden's gate. Beat all five to unseal it!",
	},
	{
		"id": "tome_02_crossroads", "act": "Act I — Entrance", "room_id": "room_05_crossroads",
		"title": "II. Safe Shrines",
		"text": "Blue Runic Shrines heal you, sell Health Potions, and let you fast-travel.",
	},
	{
		"id": "tome_03_armory", "act": "Act I — Entrance", "room_id": "room_04_armory",
		"title": "III. Shield Parry",
		"text": "Raise your shield right before a hit lands to stun the monster!",
	},
	{
		"id": "tome_04_crypts", "act": "Act II — Crypts", "room_id": "room_06_spike_gauntlet",
		"title": "IV. The Necrolord",
		"text": "The Crypt Necrolord holds the first seal deep inside the western Ossuary.",
	},
	{
		"id": "tome_05_ossuary", "act": "Act II — Crypts", "room_id": "room_13_ossuary_vault",
		"title": "V. Better Gear",
		"text": "Find Rare, Epic & Legendary Swords and Armors in chests — or buy them with Gold!",
	},
	{
		"id": "tome_06_alchemist", "act": "Act II — Crypts", "room_id": "room_15_alchemist_study",
		"title": "VI. Cure Poison Fast",
		"text": "Drinking a Health Potion restores HP and instantly cures Poison and Burn.",
	},
	{
		"id": "tome_07_champions", "act": "Act III — Sanctum", "room_id": "room_16_hall_of_champions",
		"title": "VII. Four Wings",
		"text": "Explore East for Ice Vaults, West for Lava Forge, South for Swamp, North-East for Star Citadel.",
	},
	{
		"id": "tome_08_reliquary", "act": "Act III — Sanctum", "room_id": "room_11_threshold",
		"title": "VIII. The Obsidian Warden",
		"text": "Defeat all 5 Sub-Bosses across the dungeon to break the Warden's final seal.",
	},
	{
		"id": "tome_09_rime_gate", "act": "Act IV — Ice Vaults", "room_id": "room_17_glacial_vestibule",
		"title": "IX. The Frozen Pact",
		"text": "Prelate Kaldr froze these halls and became the Frost Lich.",
	},
	{
		"id": "tome_10_mirror_ice", "act": "Act IV — Ice Vaults", "room_id": "room_19_mirror_ice_hall",
		"title": "X. Ice Pillars",
		"text": "Smash the Frost Lich's glowing ice pillars first to break his shield!",
	},
	{
		"id": "tome_11_pendulum", "act": "Act IV — Ice Vaults", "room_id": "room_21_pendulum_bridge",
		"title": "XI. Swinging Blades",
		"text": "Watch the shadow of each blade and dash right as it swings high.",
	},
	{
		"id": "tome_12_frost_archive", "act": "Act IV — Ice Vaults", "room_id": "room_23_frozen_archive",
		"title": "XII. Cryo-Vault Secret",
		"text": "Pull the Scriptorium lever to unlock the hidden Epic treasure room to the east.",
	},
	{
		"id": "tome_13_slag_intake", "act": "Act V — Forge", "room_id": "room_27_slag_intake",
		"title": "XIII. The Deep Forge",
		"text": "Torin's clan built huge magma furnaces deep beneath the mountain.",
	},
	{
		"id": "tome_14_piston_gauntlet", "act": "Act V — Forge", "room_id": "room_29_piston_foundry",
		"title": "XIV. Heavy Pistons",
		"text": "Foundry crushers shake before slamming down. Keep moving past the scorched tiles!",
	},
	{
		"id": "tome_15_smeltery", "act": "Act V — Forge", "room_id": "room_32_torin_smeltery",
		"title": "XV. Epic Protection",
		"text": "Epic and Legendary Armor protect you from toxic swamp pools and fierce flames.",
	},
	{
		"id": "tome_16_crucible", "act": "Act V — Forge", "room_id": "room_35_crucible_approach",
		"title": "XVI. The Forge Golem",
		"text": "Dodge the Golem's lava waves, then strike while its giant hammer cools.",
	},
	{
		"id": "tome_17_mire_descent", "act": "Act VI — Swamp", "room_id": "room_37_mire_descent",
		"title": "XVII. Sunken Gardens",
		"text": "Leaking potions turned the old royal gardens into the toxic Blighted Mire.",
	},
	{
		"id": "tome_18_cauldron_rite", "act": "Act VI — Swamp", "room_id": "room_43_shrine_of_blight",
		"title": "XVIII. Healing Cauldrons",
		"text": "Smash the Matriarch's green cauldrons right away so she cannot heal!",
	},
	{
		"id": "tome_19_astral_gate", "act": "Act VII — Citadel", "room_id": "room_45_astral_gatehouse",
		"title": "XIX. Star Citadel",
		"text": "Ancient mages carved this starry palace north of the Frozen Catacombs.",
	},
	{
		"id": "tome_20_seraph_oath", "act": "Act VII — Citadel", "room_id": "room_51_shrine_of_stars",
		"title": "XX. The Astral Seraph",
		"text": "Use Power and Shield Potions with fast dodges to beat the Seraph's falling stars!",
	},
]

const BESTIARY_DB: Dictionary = {
	"skeleton_warrior": {"id": "skeleton_warrior", "name": "Skeleton Footman", "category": "Undead", "xp": 22},
	"crypt_rogue": {"id": "crypt_rogue", "name": "Crypt Skirmisher", "category": "Undead", "xp": 26},
	"dungeon_slime": {"id": "dungeon_slime", "name": "Acid Slime", "category": "Ooze", "xp": 24},
	"ironclad_brute": {"id": "ironclad_brute", "name": "Ironclad Brute", "category": "Heavy", "xp": 42},
	"skeleton_necromancer": {"id": "skeleton_necromancer", "name": "Necromancer", "category": "Mage", "xp": 38},
	"crypt_crossbowman": {"id": "crypt_crossbowman", "name": "Crypt Marksman", "category": "Ranged", "xp": 34},
	"frost_wraith": {"id": "frost_wraith", "name": "Frost Wraith", "category": "Ice", "xp": 48},
	"plague_stalker": {"id": "plague_stalker", "name": "Plague Stalker", "category": "Toxic", "xp": 46},
	"shadow_assassin": {"id": "shadow_assassin", "name": "Shadow Assassin", "category": "Fast", "xp": 54},
	"cinder_juggernaut": {"id": "cinder_juggernaut", "name": "Cinder Hulk", "category": "Fire", "xp": 62},
	"crypt_necrolord": {"id": "crypt_necrolord", "name": "Crypt Necrolord", "category": "Boss", "xp": 180, "is_boss": true},
	"frost_lich_sovereign": {"id": "frost_lich_sovereign", "name": "Frost Lich", "category": "Act IV Boss", "xp": 340, "is_boss": true},
	"infernal_forge_golem": {"id": "infernal_forge_golem", "name": "Forge Golem", "category": "Act V Boss", "xp": 380, "is_boss": true},
	"obsidian_warden": {"id": "obsidian_warden", "name": "Obsidian Warden", "category": "Final Boss", "xp": 500, "is_boss": true},
	"blighted_alchemist": {"id": "blighted_alchemist", "name": "Swamp Alchemist", "category": "Toxic", "xp": 56},
	"swamp_behemoth": {"id": "swamp_behemoth", "name": "Swamp Behemoth", "category": "Toxic", "xp": 68},
	"astral_sentinel": {"id": "astral_sentinel", "name": "Astral Sentinel", "category": "Star", "xp": 74},
	"void_weaver": {"id": "void_weaver", "name": "Void Weaver", "category": "Star", "xp": 70},
	"blighted_matriarch": {"id": "blighted_matriarch", "name": "Blighted Matriarch", "category": "Act VI Boss", "xp": 440, "is_boss": true},
	"astral_seraph": {"id": "astral_seraph", "name": "Astral Seraph", "category": "Act VII Boss", "xp": 520, "is_boss": true},
}

# Quest states: "available", "active", "ready_to_claim", "completed"
var quest_states: Dictionary = {}
var quest_progress: Dictionary = {}
var active_tracked_quest_id: String = "q_vex_crypt_cull"
var discovered_lore: Dictionary = {}
var bestiary_kills: Dictionary = {}
var highest_abyss_floor: int = 0
var boss_kills_total: int = 0
var shrine_upgrades_bought: int = 0


func _init() -> void:
	reset()


func reset() -> void:
	quest_states.clear()
	quest_progress.clear()
	for qid: String in QUEST_ORDER:
		quest_states[qid] = "available"
		quest_progress[qid] = 0
	# Unlock Vex's 2 starter quests immediately so exploration counts from step 1
	quest_states["q_vex_crypt_cull"] = "active"
	quest_states["q_vex_necrolord"] = "active"
	active_tracked_quest_id = "q_vex_crypt_cull"
	discovered_lore.clear()
	bestiary_kills.clear()
	highest_abyss_floor = 0
	boss_kills_total = 0
	shrine_upgrades_bought = 0


func unlock_all_for_npc(npc_id: String) -> int:
	if not NPC_DB.has(npc_id):
		return 0
	var npc: Dictionary = NPC_DB[npc_id]
	var qlist: Array = npc.get("quests", [])
	var unlocked_cnt := 0
	for raw_q in qlist:
		var qid: String = str(raw_q)
		if get_quest_state(qid) == "available":
			quest_states[qid] = "active"
			unlocked_cnt += 1
	_recompute_all_active_quests()
	_pick_next_tracked_quest()
	return unlocked_cnt


func accept_quest(quest_id: String) -> bool:
	if not QUEST_DB.has(quest_id):
		return false
	if get_quest_state(quest_id) != "available":
		return false
	quest_states[quest_id] = "active"
	active_tracked_quest_id = quest_id
	_recompute_all_active_quests()
	return true


func get_quest_state(quest_id: String) -> String:
	return str(quest_states.get(quest_id, "available"))


func get_quest_progress(quest_id: String) -> int:
	return int(quest_progress.get(quest_id, 0))


func get_quest_goal(quest_id: String) -> int:
	var q: Dictionary = QUEST_DB.get(quest_id, {})
	return maxi(1, int(q.get("goal", 1)))


func can_claim_quest(quest_id: String) -> bool:
	return get_quest_state(quest_id) == "ready_to_claim"


func get_claimable_count() -> int:
	var cnt := 0
	for qid: String in QUEST_ORDER:
		if get_quest_state(qid) == "ready_to_claim":
			cnt += 1
	return cnt


func get_all_visible_quests() -> Array[String]:
	var ready: Array[String] = []
	var active_l: Array[String] = []
	var done: Array[String] = []
	for qid: String in QUEST_ORDER:
		match get_quest_state(qid):
			"ready_to_claim":
				ready.append(qid)
			"active":
				active_l.append(qid)
			"completed":
				done.append(qid)
	var out: Array[String] = []
	out.append_array(ready)
	out.append_array(active_l)
	out.append_array(done)
	return out


func claim_quest_reward(quest_id: String) -> Dictionary:
	if not can_claim_quest(quest_id):
		return {}
	quest_states[quest_id] = "completed"
	var q: Dictionary = QUEST_DB[quest_id]
	_pick_next_tracked_quest()
	return q


func _pick_next_tracked_quest() -> void:
	if get_quest_state(active_tracked_quest_id) in ["active", "ready_to_claim"]:
		return
	for qid: String in QUEST_ORDER:
		if get_quest_state(qid) == "ready_to_claim":
			active_tracked_quest_id = qid
			return
	for qid: String in QUEST_ORDER:
		if get_quest_state(qid) == "active":
			active_tracked_quest_id = qid
			return
	active_tracked_quest_id = ""


func get_tracked_quest_summary() -> Dictionary:
	_pick_next_tracked_quest()
	if active_tracked_quest_id.is_empty() or not QUEST_DB.has(active_tracked_quest_id):
		return {}
	var q: Dictionary = QUEST_DB[active_tracked_quest_id]
	return {
		"id": active_tracked_quest_id,
		"title": str(q.get("title", "")),
		"state": get_quest_state(active_tracked_quest_id),
		"progress": get_quest_progress(active_tracked_quest_id),
		"goal": get_quest_goal(active_tracked_quest_id),
		"npc_id": str(q.get("npc_id", "")),
	}


func get_npc_dialogue_payload(npc_id: String) -> Dictionary:
	if not NPC_DB.has(npc_id):
		return {}
	var npc: Dictionary = NPC_DB[npc_id]
	var qlist: Array = npc.get("quests", [])
	var claimable: Array[String] = []
	var available: Array[String] = []
	var active_list: Array[String] = []
	var completed_list: Array[String] = []
	for raw_q in qlist:
		var qid: String = str(raw_q)
		match get_quest_state(qid):
			"ready_to_claim":
				claimable.append(qid)
			"available":
				available.append(qid)
			"active":
				active_list.append(qid)
			"completed":
				completed_list.append(qid)
	return {
		"npc": npc,
		"claimable": claimable,
		"available": available,
		"active": active_list,
		"completed": completed_list,
	}


# ================= EVENT NOTIFICATIONS =================

func notify_enemy_killed(species_id: String, is_boss: bool = false) -> Array[String]:
	if not species_id.is_empty():
		bestiary_kills[species_id] = int(bestiary_kills.get(species_id, 0)) + 1
	if is_boss or bool((BESTIARY_DB.get(species_id, {}) as Dictionary).get("is_boss", false)):
		boss_kills_total += 1

	var newly_ready: Array[String] = []
	for qid: String in QUEST_ORDER:
		var st := get_quest_state(qid)
		if st != "active":
			continue
		var q: Dictionary = QUEST_DB[qid]
		var otype: String = str(q.get("objective_type", ""))
		var target: String = str(q.get("target_id", ""))
		var inc: int = 0
		match otype:
			"any_kills":
				inc = 1
			"species_kills":
				if species_id == target:
					inc = 1
			"group_kills":
				var valid_targets: PackedStringArray = target.split(",")
				if valid_targets.has(species_id):
					inc = 1
			"boss_kills":
				if is_boss or bool((BESTIARY_DB.get(species_id, {}) as Dictionary).get("is_boss", false)):
					inc = 1
		if inc > 0:
			var next_p := mini(get_quest_goal(qid), get_quest_progress(qid) + inc)
			quest_progress[qid] = next_p
			if next_p >= get_quest_goal(qid):
				quest_states[qid] = "ready_to_claim"
				newly_ready.append(qid)
	return newly_ready


func notify_room_visited(room_id: String) -> Array[String]:
	var npc_to_unlock := ""
	match room_id:
		"room_01_entrance":
			npc_to_unlock = "vex"
		"room_17_glacial_vestibule":
			npc_to_unlock = "lyra"
		"room_27_slag_intake":
			npc_to_unlock = "torin"
		"room_37_mire_descent", "room_45_astral_gatehouse":
			npc_to_unlock = "morwen"
	if not npc_to_unlock.is_empty():
		unlock_all_for_npc(npc_to_unlock)
	return _recompute_all_active_quests()


func notify_shrine_upgraded() -> Array[String]:
	shrine_upgrades_bought += 1
	return _recompute_all_active_quests()


func notify_lore_discovered(tome_id: String) -> Dictionary:
	if discovered_lore.has(tome_id):
		return {}
	var found_tome: Dictionary = {}
	for t: Dictionary in LORE_TOMES_DB:
		if str(t.get("id", "")) == tome_id:
			found_tome = t
			break
	if found_tome.is_empty():
		return {}
	discovered_lore[tome_id] = true
	return found_tome


func notify_rune_socketed() -> Array[String]:
	return []


func notify_abyss_floor_reached(floor_num: int) -> Array[String]:
	highest_abyss_floor = maxi(highest_abyss_floor, floor_num)
	return []


func _recompute_all_active_quests() -> Array[String]:
	var newly_ready: Array[String] = []
	for qid: String in QUEST_ORDER:
		if get_quest_state(qid) != "active":
			continue
		var q: Dictionary = QUEST_DB[qid]
		var otype: String = str(q.get("objective_type", ""))
		var goal: int = get_quest_goal(qid)
		var cur: int = get_quest_progress(qid)
		match otype:
			"shrine_upgrade":
				cur = mini(goal, maxi(cur, shrine_upgrades_bought))
			"species_kills":
				var sp: String = str(q.get("target_id", ""))
				cur = mini(goal, maxi(cur, int(bestiary_kills.get(sp, 0))))
			"group_kills":
				var valid_targets: PackedStringArray = str(q.get("target_id", "")).split(",")
				var sum_k := 0
				for sp_id: String in valid_targets:
					sum_k += int(bestiary_kills.get(sp_id, 0))
				cur = mini(goal, maxi(cur, sum_k))
		quest_progress[qid] = cur
		if cur >= goal:
			quest_states[qid] = "ready_to_claim"
			newly_ready.append(qid)
	return newly_ready


# ================= BESTIARY MASTERY =================

func get_species_kills(species_id: String) -> int:
	return int(bestiary_kills.get(species_id, 0))


func get_species_xp_reward(species_id: String) -> int:
	var b: Dictionary = BESTIARY_DB.get(species_id, {})
	return int(b.get("xp", 25))


func has_bestiary_mastery(species_id: String) -> bool:
	if not BESTIARY_DB.has(species_id):
		return false
	var b: Dictionary = BESTIARY_DB[species_id]
	var threshold: int = 1 if bool(b.get("is_boss", false)) else 8
	return get_species_kills(species_id) >= threshold


func get_bestiary_damage_multiplier(species_id: String) -> float:
	return 1.08 if has_bestiary_mastery(species_id) else 1.0


# ================= SERIALIZATION =================

func to_dict() -> Dictionary:
	return {
		"quest_states": quest_states.duplicate(true),
		"quest_progress": quest_progress.duplicate(true),
		"active_tracked_quest_id": active_tracked_quest_id,
		"discovered_lore": discovered_lore.duplicate(true),
		"bestiary_kills": bestiary_kills.duplicate(true),
		"highest_abyss_floor": highest_abyss_floor,
		"boss_kills_total": boss_kills_total,
		"shrine_upgrades_bought": shrine_upgrades_bought,
	}


func from_dict(data: Dictionary) -> void:
	reset()
	var saved_st: Dictionary = data.get("quest_states", {})
	for qid: String in QUEST_ORDER:
		if saved_st.has(qid):
			quest_states[qid] = str(saved_st[qid])
	var saved_pr: Dictionary = data.get("quest_progress", {})
	for qid: String in QUEST_ORDER:
		if saved_pr.has(qid):
			quest_progress[qid] = clampi(int(saved_pr[qid]), 0, get_quest_goal(qid))
	active_tracked_quest_id = str(data.get("active_tracked_quest_id", "q_vex_crypt_cull"))
	discovered_lore = (data.get("discovered_lore", {}) as Dictionary).duplicate(true)
	bestiary_kills = (data.get("bestiary_kills", {}) as Dictionary).duplicate(true)
	highest_abyss_floor = int(data.get("highest_abyss_floor", 0))
	boss_kills_total = int(data.get("boss_kills_total", 0))
	shrine_upgrades_bought = int(data.get("shrine_upgrades_bought", 0))
	_recompute_all_active_quests()
	_pick_next_tracked_quest()
