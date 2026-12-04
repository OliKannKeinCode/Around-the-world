extends RefCounted
class_name ModifierManager

var game_state: GameState
var permanent_modifiers: Dictionary = {}  # modifier_id -> value
var temporary_modifiers: Dictionary = {}  # modifier_id -> {value, end_time, source}

func initialize() -> void:
	permanent_modifiers.clear()
	temporary_modifiers.clear()

func get_modifier(modifier_id: String, default: float = 0.0) -> float:
	var perm = permanent_modifiers.get(modifier_id, 0.0)
	var temp = 0.0
	if temporary_modifiers.has(modifier_id):
		var data = temporary_modifiers[modifier_id]
		if game_state.game_time < data.end_time:
			temp = data.value
		else:
			temporary_modifiers.erase(modifier_id)
	return perm + temp + default

func get_all_modifiers() -> Dictionary:
	var result = permanent_modifiers.duplicate()
	for mod_id in temporary_modifiers:
		var data = temporary_modifiers[mod_id]
		if game_state.game_time < data.end_time:
			result[mod_id] = result.get(mod_id, 0.0) + data.value
	return result

func add_permanent_modifier(modifier_id: String, value: float) -> void:
	permanent_modifiers[modifier_id] = permanent_modifiers.get(modifier_id, 0.0) + value

func set_permanent_modifier(modifier_id: String, value: float) -> void:
	permanent_modifiers[modifier_id] = value

func remove_permanent_modifier(modifier_id: String) -> void:
	permanent_modifiers.erase(modifier_id)

func add_temporary_modifier(modifier_id: String, value: float, duration: float) -> void:
	if duration <= 0:
		add_permanent_modifier(modifier_id, value)
		return
	
	var end_time = game_state.game_time + duration
	var existing = temporary_modifiers.get(modifier_id)
	if existing:
		# Stack or replace? For now, replace with stronger/longer
		if value > existing.value or end_time > existing.end_time:
			temporary_modifiers[modifier_id] = {"value": value, "end_time": end_time, "source": "event"}
	else:
		temporary_modifiers[modifier_id] = {"value": value, "end_time": end_time, "source": "event"}

def remove_temporary_modifier(modifier_id: String) -> void:
	temporary_modifiers.erase(modifier_id)

func tick(dt: float) -> void:
	# Clean expired temporary modifiers
	var current_time = game_state.game_time
	var to_remove = []
	for mod_id in temporary_modifiers:
		if current_time >= temporary_modifiers[mod_id].end_time:
			to_remove.append(mod_id)
	for mod_id in to_remove:
		temporary_modifiers.erase(mod_id)

# Convenience methods for common modifiers
func get_production_multiplier(resource_id: String = "") -> float:
	var base = 1.0
	base *= get_modifier("global_production_multiplier", 1.0)
	if resource_id != "":
		base *= get_modifier("production_multiplier_" + resource_id, 1.0)
	return base

func get_worker_efficiency_multiplier() -> float:
	return get_modifier("worker_efficiency", 1.0)

func get_gold_multiplier() -> float:
	return get_modifier("gold_multiplier", 1.0)

func get_pollution_level() -> float:
	return get_modifier("pollution", 0.0)

func get_quality_bonus() -> float:
	return get_modifier("quality_bonus", 0.0)

func get_click_power() -> float:
	return get_modifier("click_power", 1.0)

func get_research_speed() -> float:
	return get_modifier("research_speed", 1.0)

func get_auto_build_rate() -> float:
	return get_modifier("auto_build", 0.0)

def serialize() -> Dictionary:
	return {
		"permanent": permanent_modifiers,
		"temporary": temporary_modifiers
	}

func deserialize(data: Dictionary) -> void:
	permanent_modifiers = data.get("permanent", {})
	temporary_modifiers = data.get("temporary", {})
	
	# Clean expired
	var current_time = game_state.game_time
	var to_remove = []
	for mod_id in temporary_modifiers:
		if current_time >= temporary_modifiers[mod_id].end_time:
			to_remove.append(mod_id)
	for mod_id in to_remove:
		temporary_modifiers.erase(mod_id)