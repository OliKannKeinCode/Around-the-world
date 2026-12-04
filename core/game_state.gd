extends RefCounted
class_name GameState

signal state_changed
signal resource_changed(resource_id, old_value, new_value)
signal building_changed(building_id, level)
signal worker_changed(worker_id, count)
signal tech_researched(tech_id)
signal wall_progress_changed(meters, percentage)
signal region_completed(region_id)
signal event_triggered(event_id)
signal achievement_unlocked(achievement_id)
signal dynasty_started(dynasty_number)
signal planet_changed(planet_id)
signal game_speed_changed(speed)

@export var config: GameConfig
@export var rng: RandomNumberGenerator

# Core state
var game_time: float = 0.0  # Total seconds played this session
var total_game_time: float = 0.0  # Across all sessions
var is_paused: bool = false
var game_speed: float = 1.0
var is_background: bool = false
var background_fps: int = 10

# Resources
var resources: Dictionary = {}  # resource_id -> amount
var resource_rates: Dictionary = {}  # resource_id -> per second

# Systems (initialized in _init)
var buildings: BuildingManager
var workers: WorkerManager
var technology: TechnologyManager
var wall: WallManager
var world_map: WorldMapManager
var events: EventManager
var prestige: PrestigeManager
var achievements: AchievementManager
var modifiers: ModifierManager
var statistics: StatisticsManager
var settings: SettingsManager

# Tick accumulation
var _accumulated_time: float = 0.0
var _tick_rate: float = 1.0 / 60.0

func _init():
	# Load config
	config = ResourceLoader.load("res://data/config.tres")
	if not config:
		config = GameConfig.new()
	
	# Initialize RNG
	rng = RandomNumberGenerator.new()
	if config.rng_seed != 0:
		rng.seed = config.rng_seed
	else:
		rng.randomize()
	
	# Initialize systems
	buildings = BuildingManager.new()
	buildings.game_state = self
	
	workers = WorkerManager.new()
	workers.game_state = self
	
	technology = TechnologyManager.new()
	technology.game_state = self
	
	wall = WallManager.new()
	wall.game_state = self
	
	world_map = WorldMapManager.new()
	world_map.game_state = self
	
	events = EventManager.new()
	events.game_state = self
	
	prestige = PrestigeManager.new()
	prestige.game_state = self
	
	achievements = AchievementManager.new()
	achievements.game_state = self
	
	modifiers = ModifierManager.new()
	modifiers.game_state = self
	
	statistics = StatisticsManager.new()
	statistics.game_state = self
	
	settings = SettingsManager.new()
	settings.game_state = self
	
	# Initialize resources
	_initialize_resources()
	
	# Load data definitions
	_load_data_definitions()

func _initialize_resources():
	var resource_defs = [
		["stone", "Stein", "float"],
		["wood", "Holz", "float"],
		["mortar", "Mörtel", "float"],
		["food", "Nahrung", "float"],
		["gold", "Gold", "float"],
		["knowledge", "Wissen", "float"],
		["prestige", "Ruhm", "float"]
	]
	
	for def in resource_defs:
		resources[def[0]] = 0.0
		resource_rates[def[0]] = 0.0
	
	# Starting resources
	resources["stone"] = 100.0
	resources["wood"] = 50.0
	resources["food"] = 20.0

func _load_data_definitions():
	# Load all data from res://data/
	buildings.load_definitions()
	workers.load_definitions()
	technology.load_definitions()
	world_map.load_definitions()
	events.load_definitions()
	achievements.load_definitions()
	prestige.load_definitions()
	
	# Initialize starting state
	buildings.initialize()
	workers.initialize()
	technology.initialize()
	wall.initialize()
	world_map.initialize()
	events.initialize()
	prestige.initialize()
	achievements.initialize()
	modifiers.initialize()
	statistics.initialize()
	settings.initialize()

func tick(delta: float) -> void:
	if is_paused:
		return
	
	var effective_delta = delta * game_speed
	_accumulated_time += effective_delta
	
	var tick_rate = _tick_rate
	if is_background:
		tick_rate = config.background_tick_rate
	
	while _accumulated_time >= tick_rate:
		_process_tick(tick_rate)
		_accumulated_time -= tick_rate
	
	game_time += effective_delta
	total_game_time += effective_delta

func _process_tick(dt: float) -> void:
	# 1. Calculate production/consumption
	_calculate_production(dt)
	
	# 2. Apply worker efficiency
	workers.update_efficiency()
	
	# 3. Process building synergies
	buildings.process_synergies()
	
	# 4. Handle wall construction (auto-build if enabled)
	wall.process_auto_build(dt)
	
	# 5. Process maintenance/decay
	wall.process_decay(dt)
	
	# 6. Process modifiers (temporary effects)
	modifiers.tick(dt)
	
	# 7. Check events
	events.check_events()
	
	# 8. Check achievements
	achievements.check_achievements()
	
	# 9. Update statistics
	statistics.tick(dt)
	
	emit_signal("state_changed")

func _calculate_production(dt: float) -> void:
	# Reset rates
	for res_id in resource_rates:
		resource_rates[res_id] = 0.0
	
	# Building production
	for building_id in buildings.owned_buildings:
		var building = buildings.owned_buildings[building_id]
		var level = building.level
		if level <= 0: continue
		
		var def = buildings.definitions[building_id]
		if not def: continue
		
		var efficiency = building.get_efficiency()
		var milestone_mult = def.get_milestone_multiplier(level)
		var synergy_mult = building.get_synergy_multiplier()
		
		# Production
		for res_id in def.production:
			var base = def.production[res_id]
			var amount = base * level * efficiency * milestone_mult * synergy_mult * dt
			resource_rates[res_id] = MathUtils.safe_add(resource_rates.get(res_id, 0.0), amount / dt)
			resources[res_id] = MathUtils.safe_add(resources.get(res_id, 0.0), amount)
		
		# Consumption
		for res_id in def.consumption:
			var base = def.consumption[res_id]
			var amount = base * level * efficiency * milestone_mult * dt
			resource_rates[res_id] = MathUtils.safe_add(resource_rates.get(res_id, 0.0), -amount / dt)
			resources[res_id] = MathUtils.safe_add(resources.get(res_id, 0.0), -amount)
	
	# Worker consumption (food)
	var total_food_consumption = workers.get_total_food_consumption() * dt
	resource_rates["food"] = MathUtils.safe_add(resource_rates.get("food", 0.0), -total_food_consumption / dt)
	resources["food"] = MathUtils.safe_add(resources.get("food", 0.0), -total_food_consumption)
	
	# Validate resources (no negative unless allowed)
	_validate_resources()

func _validate_resources() -> void:
	for res_id in resources:
		var value = resources[res_id]
		if not MathUtils.is_finite(value):
			resources[res_id] = 0.0
			resource_rates[res_id] = 0.0
		elif value < 0.0:
			# Check if resource can go negative
			var def = _get_resource_def(res_id)
			if def and not def.can_go_negative:
				resources[res_id] = 0.0

func _get_resource_def(resource_id: String) -> ResourceDefinition:
	# Would load from data, simplified for now
	return null

# Command Interface (called by UI)
func execute_command(command: String, params: Dictionary = {}) -> bool:
	match command:
		"buy_building":
			return buildings.buy_building(params.get("id"), params.get("amount", 1))
		"sell_building":
			return buildings.sell_building(params.get("id"), params.get("amount", 1))
		"hire_worker":
			return workers.hire_worker(params.get("id"), params.get("amount", 1))
		"fire_worker":
			return workers.fire_worker(params.get("id"), params.get("amount", 1))
		"research_tech":
			return technology.research(params.get("id"))
		"build_wall":
			return wall.build_manual(params.get("meters", 1.0))
		"select_route":
			return world_map.select_route(params.get("route_id"))
		"select_branch":
			return world_map.select_branch(params.get("choice_id"))
		"trigger_event_option":
			return events.choose_option(params.get("event_id"), params.get("option_index"))
		"prestige_dynasty":
			return prestige.start_dynasty()
		"prestige_planet":
			return prestige.start_planet(params.get("planet_id"))
		"buy_meta_node":
			return prestige.buy_meta_node(params.get("node_id"))
		"set_game_speed":
			set_game_speed(params.get("speed", 1.0))
			return true
		"toggle_pause":
			is_paused = not is_paused
			return true
		"save_game":
			return SaveSystem.save_game(params.get("slot", -1))
		"load_game":
			return SaveSystem.load_game(params.get("slot", 0))
		"export_save":
			SaveSystem.export_save(params.get("slot", 0))
			return true
		"import_save":
			return SaveSystem.import_save(params.get("data"), params.get("slot", -1))
		"update_setting":
			settings.set_setting(params.get("key"), params.get("value"))
			return true
	
	return false

func set_game_speed(speed: float) -> void:
	game_speed = clamp(speed, 0.0, config.max_simulation_speed)
	emit_signal("game_speed_changed", game_speed)

func get_wall_percentage() -> float:
	var target = world_map.get_total_wall_length()
	if target <= 0: return 0.0
	return (wall.total_meters_built / target) * 100.0

func get_resource_rate(resource_id: String) -> float:
	return resource_rates.get(resource_id, 0.0)

func can_afford(costs: Dictionary) -> bool:
	for res_id in costs:
		if resources.get(res_id, 0.0) < costs[res_id]:
			return false
	return true

func spend_resources(costs: Dictionary) -> void:
	for res_id in costs:
		resources[res_id] = MathUtils.safe_sub(resources.get(res_id, 0.0), costs[res_id])
		emit_signal("resource_changed", res_id, resources[res_id] + costs[res_id], resources[res_id])

func gain_resources(gains: Dictionary) -> void:
	for res_id in gains:
		var old = resources.get(res_id, 0.0)
		resources[res_id] = MathUtils.safe_add(old, gains[res_id])
		emit_signal("resource_changed", res_id, old, resources[res_id])

func serialize() -> Dictionary:
	return {
		"game_time": game_time,
		"total_game_time": total_game_time,
		"game_speed": game_speed,
		"is_paused": is_paused
	}

func deserialize(data: Dictionary) -> void:
	game_time = data.get("game_time", 0.0)
	total_game_time = data.get("total_game_time", 0.0)
	game_speed = data.get("game_speed", 1.0)
	is_paused = data.get("is_paused", false)
	
	# Systems deserialize themselves
	buildings.deserialize(data.get("buildings", {}))
	workers.deserialize(data.get("workers", {}))
	technology.deserialize(data.get("technology", {}))
	wall.deserialize(data.get("wall", {}))
	world_map.deserialize(data.get("world_map", {}))
	events.deserialize(data.get("events", {}))
	prestige.deserialize(data.get("prestige", {}))
	achievements.deserialize(data.get("achievements", {}))
	modifiers.deserialize(data.get("modifiers", {}))
	statistics.deserialize(data.get("statistics", {}))
	settings.deserialize(data.get("settings", {}))
	
	# Resources
	if data.has("resources"):
		resources = data["resources"]
	
	# Recalculate rates
	_calculate_production(0.0)