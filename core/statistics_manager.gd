extends RefCounted
class_name StatisticsManager

var game_state: GameState

# Lifetime statistics (persist across dynasties)
var total_resources_gained: Dictionary = {}  # resource_id -> total amount
var total_resources_spent: Dictionary = {}
var total_wall_meters_built: float = 0.0
var total_wall_meters_lost_to_decay: float = 0.0
var total_wall_meters_repaired: float = 0.0
var buildings_purchased: Dictionary = {}  # building_id -> count
var buildings_sold: Dictionary = {}
var workers_hired: Dictionary = {}  # worker_id -> count
var workers_fired: Dictionary = {}
var techs_researched: Array[String] = []
var paths_completed: Array[String] = []
var regions_completed: Array[String] = []
var events_triggered: Dictionary = {}  # event_id -> count
var achievements_unlocked: int = 0
var cosmetics_unlocked: Array[String] = []
var dynasties_completed: int = 0
var total_prestige_earned: float = 0.0
var planets_visited: Array[String] = []
var meta_nodes_purchased: Dictionary = {}  # node_id -> level

# Session statistics (reset per dynasty/run)
var session_resources_gained: Dictionary = {}
var session_resources_spent: Dictionary = {}
var session_wall_meters_built: float = 0.0
var session_clicks: int = 0
var session_start_time: float = 0.0
var time_without_clicks: float = 0.0
var min_gold_reached: float = 0.0
var max_gold_reached: float = 0.0
var peak_workers: int = 0
var peak_production_rate: Dictionary = {}

func initialize() -> void:
	# Lifetime stats persist - only reset on full game reset
	if total_resources_gained.is_empty():
		_reset_lifetime()
	_reset_session()

func _reset_lifetime() -> void:
	total_resources_gained.clear()
	total_resources_spent.clear()
	total_wall_meters_built = 0.0
	total_wall_meters_lost_to_decay = 0.0
	total_wall_meters_repaired = 0.0
	buildings_purchased.clear()
	buildings_sold.clear()
	workers_hired.clear()
	workers_fired.clear()
	techs_researched.clear()
	paths_completed.clear()
	regions_completed.clear()
	events_triggered.clear()
	achievements_unlocked = 0
	cosmetics_unlocked.clear()
	dynasties_completed = 0
	total_prestige_earned = 0.0
	planets_visited.clear()
	meta_nodes_purchased.clear()

func _reset_session() -> void:
	session_resources_gained.clear()
	session_resources_spent.clear()
	session_wall_meters_built = 0.0
	session_clicks = 0
	session_start_time = game_state.game_time
	time_without_clicks = 0.0
	min_gold_reached = game_state.resources.get("gold", 0)
	max_gold_reached = game_state.resources.get("gold", 0)
	peak_workers = 0
	peak_production_rate.clear()

func tick(dt: float) -> void:
	# Track gold min/max
	var gold = game_state.resources.get("gold", 0)
	if gold < min_gold_reached:
		min_gold_reached = gold
	if gold > max_gold_reached:
		max_gold_reached = gold
	
	# Track peak workers
	var total_workers = 0
	for count in game_state.workers.worker_counts.values():
		total_workers += count
	if total_workers > peak_workers:
		peak_workers = total_workers
	
	# Track peak production rates
	for res_id in game_state.resource_rates:
		var rate = game_state.resource_rates[res_id]
		if rate > peak_production_rate.get(res_id, 0):
			peak_production_rate[res_id] = rate
	
	# Track time without clicks (for idle achievement)
	time_without_clicks += dt

func record_click() -> void:
	session_clicks += 1
	time_without_clicks = 0.0

def record_resource_gained(resource_id: String, amount: float) -> void:
	total_resources_gained[resource_id] = total_resources_gained.get(resource_id, 0.0) + amount
	session_resources_gained[resource_id] = session_resources_gained.get(resource_id, 0.0) + amount

func record_resource_spent(resource_id: String, amount: float) -> void:
	total_resources_spent[resource_id] = total_resources_spent.get(resource_id, 0.0) + amount
	session_resources_spent[resource_id] = session_resources_spent.get(resource_id, 0.0) + amount

func record_wall_built(meters: float) -> void:
	total_wall_meters_built += meters
	session_wall_meters_built += meters

func record_building_purchased(building_id: String, count: int = 1) -> void:
	buildings_purchased[building_id] = buildings_purchased.get(building_id, 0) + count

func record_building_sold(building_id: String, count: int = 1) -> void:
	buildings_sold[building_id] = buildings_sold.get(building_id, 0) + count

func record_worker_hired(worker_id: String, count: int = 1) -> void:
	workers_hired[worker_id] = workers_hired.get(worker_id, 0) + count

func record_worker_fired(worker_id: String, count: int = 1) -> void:
	workers_fired[worker_id] = workers_fired.get(worker_id, 0) + count

func record_tech_researched(tech_id: String) -> void:
	if not techs_researched.has(tech_id):
		techs_researched.append(tech_id)

func record_path_completed(path: String) -> void:
	if not paths_completed.has(path):
		paths_completed.append(path)

func record_region_completed(region_id: String) -> void:
	if not regions_completed.has(region_id):
		regions_completed.append(region_id)

func record_event_triggered(event_id: String) -> void:
	events_triggered[event_id] = events_triggered.get(event_id, 0) + 1

func get_session_playtime() -> float:
	return game_state.game_time - session_start_time

func get_total_playtime() -> float:
	return game_state.total_game_time

func get_session_summary() -> Dictionary:
	return {
		"playtime": get_session_playtime(),
		"wall_built": session_wall_meters_built,
		"clicks": session_clicks,
		"resources_gained": session_resources_gained,
		"resources_spent": session_resources_spent,
		"peak_workers": peak_workers,
		"peak_production": peak_production_rate
	}

func get_lifetime_summary() -> Dictionary:
	return {
		"total_playtime": get_total_playtime(),
		"total_wall_built": total_wall_meters_built,
		"total_wall_lost": total_wall_meters_lost_to_decay,
		"total_wall_repaired": total_wall_meters_repaired,
		"dynasties": dynasties_completed,
		"total_prestige": total_prestige_earned,
		"planets": planets_visited,
		"achievements": achievements_unlocked,
		"techs": techs_researched.size(),
		"paths": paths_completed.size(),
		"buildings_total": sum_dict_values(buildings_purchased),
		"workers_total": sum_dict_values(workers_hired)
	}

func sum_dict_values(dict: Dictionary) -> int:
	var sum = 0
	for v in dict.values():
		sum += v
	return sum

func serialize() -> Dictionary:
	return {
		# Lifetime
		"total_resources_gained": total_resources_gained,
		"total_resources_spent": total_resources_spent,
		"total_wall_meters_built": total_wall_meters_built,
		"total_wall_meters_lost_to_decay": total_wall_meters_lost_to_decay,
		"total_wall_meters_repaired": total_wall_meters_repaired,
		"buildings_purchased": buildings_purchased,
		"buildings_sold": buildings_sold,
		"workers_hired": workers_hired,
		"workers_fired": workers_fired,
		"techs_researched": techs_researched,
		"paths_completed": paths_completed,
		"regions_completed": regions_completed,
		"events_triggered": events_triggered,
		"achievements_unlocked": achievements_unlocked,
		"cosmetics_unlocked": cosmetics_unlocked,
		"dynasties_completed": dynasties_completed,
		"total_prestige_earned": total_prestige_earned,
		"planets_visited": planets_visited,
		"meta_nodes_purchased": meta_nodes_purchased,
		# Session
		"session_resources_gained": session_resources_gained,
		"session_resources_spent": session_resources_spent,
		"session_wall_meters_built": session_wall_meters_built,
		"session_clicks": session_clicks,
		"session_start_time": session_start_time,
		"time_without_clicks": time_without_clicks,
		"min_gold_reached": min_gold_reached,
		"max_gold_reached": max_gold_reached,
		"peak_workers": peak_workers,
		"peak_production_rate": peak_production_rate
	}

func deserialize(data: Dictionary) -> void:
	# Lifetime
	total_resources_gained = data.get("total_resources_gained", {})
	total_resources_spent = data.get("total_resources_spent", {})
	total_wall_meters_built = data.get("total_wall_meters_built", 0.0)
	total_wall_meters_lost_to_decay = data.get("total_wall_meters_lost_to_decay", 0.0)
	total_wall_meters_repaired = data.get("total_wall_meters_repaired", 0.0)
	buildings_purchased = data.get("buildings_purchased", {})
	buildings_sold = data.get("buildings_sold", {})
	workers_hired = data.get("workers_hired", {})
	workers_fired = data.get("workers_fired", {})
	techs_researched = data.get("techs_researched", [])
	paths_completed = data.get("paths_completed", [])
	regions_completed = data.get("regions_completed", [])
	events_triggered = data.get("events_triggered", {})
	achievements_unlocked = data.get("achievements_unlocked", 0)
	cosmetics_unlocked = data.get("cosmetics_unlocked", [])
	dynasties_completed = data.get("dynasties_completed", 0)
	total_prestige_earned = data.get("total_prestige_earned", 0.0)
	planets_visited = data.get("planets_visited", [])
	meta_nodes_purchased = data.get("meta_nodes_purchased", {})
	
	# Session
	session_resources_gained = data.get("session_resources_gained", {})
	session_resources_spent = data.get("session_resources_spent", {})
	session_wall_meters_built = data.get("session_wall_meters_built", 0.0)
	session_clicks = data.get("session_clicks", 0)
	session_start_time = data.get("session_start_time", game_state.game_time)
	time_without_clicks = data.get("time_without_clicks", 0.0)
	min_gold_reached = data.get("min_gold_reached", 0.0)
	max_gold_reached = data.get("max_gold_reached", 0.0)
	peak_workers = data.get("peak_workers", 0)
	peak_production_rate = data.get("peak_production_rate", {})