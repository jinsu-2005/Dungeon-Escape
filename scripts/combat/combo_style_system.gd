class_name ComboStyleSystem
extends RefCounted

# Devil-May-Cry / Hades-inspired Combat Style Rank (D -> SSS) & Sovereign Overdrive Gauge.

const RANK_LABELS: Array[String] = ["D", "C", "B", "A", "S", "SS", "SSS"]
const RANK_TITLES: Array[String] = [
	"Dismal", "Cruel", "Brutal", "Arcane", "Savage", "Sovereign", "SUPREME"
]
const RANK_THRESHOLDS: Array[float] = [0.0, 18.0, 42.0, 72.0, 110.0, 155.0, 210.0]
const RANK_COLORS: Array[Color] = [
	Color(0.68, 0.72, 0.78),
	Color(0.42, 0.86, 0.56),
	Color(0.36, 0.78, 1.0),
	Color(0.76, 0.44, 1.0),
	Color(1.0, 0.56, 0.18),
	Color(1.0, 0.30, 0.24),
	Color(1.0, 0.86, 0.26),
]
const RANK_REWARD_MULTS: Array[float] = [1.00, 1.05, 1.10, 1.16, 1.22, 1.28, 1.35]
const RANK_DAMAGE_BONUSES: Array[float] = [0.00, 0.02, 0.04, 0.07, 0.11, 0.15, 0.20]

const MAX_SCORE := 260.0
const OVERDRIVE_DURATION := 10.0

var style_score: float = 0.0
var combo_hits: int = 0
var decay_grace_timer: float = 0.0
var last_action_tag: String = ""
var repeat_count: int = 0

var overdrive_charge: float = 0.0 # 0.0 .. 100.0
var overdrive_remaining: float = 0.0 # > 0 while Sovereign Overdrive is active

var peak_rank_index: int = 0
var peak_combo_hits: int = 0
var overdrives_triggered: int = 0


func reset() -> void:
	style_score = 0.0
	combo_hits = 0
	decay_grace_timer = 0.0
	last_action_tag = ""
	repeat_count = 0
	overdrive_charge = 0.0
	overdrive_remaining = 0.0
	peak_rank_index = 0
	peak_combo_hits = 0
	overdrives_triggered = 0


func tick(delta: float) -> bool:
	var changed := false
	if overdrive_remaining > 0.0:
		overdrive_remaining = maxf(0.0, overdrive_remaining - delta)
		changed = true

	if decay_grace_timer > 0.0:
		decay_grace_timer = maxf(0.0, decay_grace_timer - delta)
	elif style_score > 0.0:
		var rank_idx := get_rank_index()
		var decay_rate := 8.5 + float(rank_idx) * 3.8
		style_score = maxf(0.0, style_score - decay_rate * delta)
		if style_score <= 0.01:
			combo_hits = 0
			last_action_tag = ""
			repeat_count = 0
		changed = true
	return changed


func register_action(action_tag: String, base_points: float, charge_gain: float, count_hit: bool = true) -> int:
	var variety_mult := 1.0
	if not last_action_tag.is_empty():
		if action_tag == last_action_tag:
			repeat_count += 1
			variety_mult = maxf(0.45, 0.78 - float(repeat_count) * 0.14)
		else:
			repeat_count = 0
			variety_mult = 1.30
	last_action_tag = action_tag

	var gained := base_points * variety_mult
	style_score = clampf(style_score + gained, 0.0, MAX_SCORE)
	decay_grace_timer = 3.6
	if count_hit:
		combo_hits += 1
		if combo_hits > peak_combo_hits:
			peak_combo_hits = combo_hits

	if overdrive_remaining <= 0.0 and charge_gain > 0.0:
		overdrive_charge = clampf(overdrive_charge + charge_gain * variety_mult, 0.0, 100.0)

	var rank_idx := get_rank_index()
	if rank_idx > peak_rank_index:
		peak_rank_index = rank_idx
	return rank_idx


func register_player_damaged(unblocked: bool) -> void:
	if not unblocked:
		return
	var penalty := maxf(24.0, style_score * 0.36)
	style_score = maxf(0.0, style_score - penalty)
	if style_score < RANK_THRESHOLDS[1]:
		combo_hits = 0
	decay_grace_timer = minf(decay_grace_timer, 1.5)


func add_overdrive_charge(amount: float) -> void:
	if amount <= 0.0:
		return
	overdrive_charge = clampf(overdrive_charge + amount, 0.0, 100.0)


func can_trigger_overdrive() -> bool:
	return overdrive_remaining <= 0.0 and overdrive_charge >= 99.5


func trigger_overdrive() -> bool:
	if not can_trigger_overdrive():
		return false
	overdrive_charge = 0.0
	overdrive_remaining = OVERDRIVE_DURATION
	overdrives_triggered += 1
	style_score = clampf(style_score + 36.0, 0.0, MAX_SCORE)
	decay_grace_timer = 5.0
	var idx := get_rank_index()
	if idx > peak_rank_index:
		peak_rank_index = idx
	return true


func is_overdrive_active() -> bool:
	return overdrive_remaining > 0.0


func get_rank_index() -> int:
	var idx := 0
	for i in range(RANK_THRESHOLDS.size()):
		if style_score >= RANK_THRESHOLDS[i]:
			idx = i
	return idx


func get_rank_label() -> String:
	return RANK_LABELS[get_rank_index()]


func get_rank_title() -> String:
	return RANK_TITLES[get_rank_index()]


func get_rank_color() -> Color:
	return RANK_COLORS[get_rank_index()]


func get_reward_multiplier() -> float:
	return RANK_REWARD_MULTS[get_rank_index()]


func get_damage_bonus() -> float:
	var b := RANK_DAMAGE_BONUSES[get_rank_index()]
	if is_overdrive_active():
		b += 0.35
	return b


func get_speed_bonus() -> float:
	return 0.22 if is_overdrive_active() else 0.0


func get_cooldown_speed_mult() -> float:
	return 1.40 if is_overdrive_active() else 1.0


func get_rank_progress() -> float:
	var idx := get_rank_index()
	if idx >= RANK_THRESHOLDS.size() - 1:
		return clampf((style_score - RANK_THRESHOLDS[idx]) / (MAX_SCORE - RANK_THRESHOLDS[idx]), 0.0, 1.0)
	var lo := RANK_THRESHOLDS[idx]
	var hi := RANK_THRESHOLDS[idx + 1]
	return clampf((style_score - lo) / maxf(1.0, hi - lo), 0.0, 1.0)


func to_dict() -> Dictionary:
	return {
		"overdrive_charge": overdrive_charge,
		"peak_rank_index": peak_rank_index,
		"peak_combo_hits": peak_combo_hits,
		"overdrives_triggered": overdrives_triggered,
	}


func from_dict(data: Dictionary) -> void:
	reset()
	overdrive_charge = clampf(float(data.get("overdrive_charge", 0.0)), 0.0, 100.0)
	peak_rank_index = clampi(int(data.get("peak_rank_index", 0)), 0, RANK_LABELS.size() - 1)
	peak_combo_hits = maxi(0, int(data.get("peak_combo_hits", 0)))
	overdrives_triggered = maxi(0, int(data.get("overdrives_triggered", 0)))
