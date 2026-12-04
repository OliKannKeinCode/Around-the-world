extends RefCounted
class_name WorkerManager

var game_state: GameState
var definitions: Dictionary = {}  # id -> WorkerDefinition
var worker_counts: Dictionary = {}  # id -> count
var unlocked_workers: Array[String] = []
var worker_assignments: Dictionary = {}  # building_id -> {worker_id: count}
var morale: float = 1.0
var base_morale: float = 1.0

func load_definitions() -> void:
	var resource = ResourceLoader.load("res://data/workers.tres")
	if resource:
		for def in resource.definitions:
			definitions[def.id] = def
	else:
		_create_default_definitions()

func _create_default_definitions() -> void:
	# Laborer
	var laborer = WorkerDefinition.new()
	laborer.id = "laborer"
	laborer.display_name = "Tagelöhner"
	laborer.base_cost = {"food": 10, "gold": 5}
	laborer.cost_growth = 1.15
	laborer.efficiency = 0.5
	laborer.specialization = "general"
	laborer.food_consumption = 0.05
	laborer.housing_requirement = "barracks"
	definitions["laborer"] = laborer
	
	# Mason
	var mason = WorkerDefinition.new()
	mason.id = "mason"
	mason.display_name = "Maurer"
	mason.base_cost = {"food": 50, "gold": 50, "stone": 20}
	mason.cost_growth = 1.18
	mason.efficiency = 1.5
	mason.specialization = "mason"
	mason.neighbor_bonus = 0.05
	mason.food_consumption = 0.1
	mason.housing_requirement = "barracks"
	mason.unlock_tech = "masonry"
	definitions["mason"] = mason
	
	# Carpenter
	var carpenter = WorkerDefinition.new()
	carpenter.id = "carpenter"
	carpenter.display_name = "Zimmermann"
	carpenter.base_cost = {"food": 50, "gold": 50, "wood": 20}
	carpenter.cost_growth = 1.18
	carpenter.efficiency = 1.5
	carpenter.specialization = "carpenter"
	carpenter.neighbor_bonus = 0.05
	carpenter.food_consumption = 0.1
	carpenter.housing_requirement = "barracks"
	carpenter.unlock_tech = "carpentry"
	definitions["carpenter"] = carpenter
	
	# Master Builder
	var master = WorkerDefinition.new()
	master.id = "master_builder"
	master.display_name = "Baumeister"
	master.base_cost = {"food": 200, "gold": 500, "stone": 100, "wood": 100}
	master.cost_growth = 1.2
	master.efficiency = 3.0
	master.specialization = "general"
	master.neighbor_bonus = 0.1
	master.food_consumption = 0.2
	master.housing_requirement = "guild_hall"
	master.unlock_tech = "guild_halls"
	master.active_ability = {"cooldown": 60.0, "effect": "boost_neighbors", "value": 2.0, "duration": 30.0}
	definitions["master_builder"] = master
	
	# Machine Operator
	var operator = WorkerDefinition.new()
	operator.id = "machine_operator"
	operator.display_name = "Maschinenführer"
	operator.base_cost = {"food": 500, "gold": 2000, "knowledge": 100}
	operator.cost_growth = 1.25
	operator.efficiency = 5.0
	operator.specialization = "operator"
	operator.neighbor_bonus = 0.02
	operator.food_consumption = 0.3
	operator.housing_requirement = "dormitory"
	operator.unlock_tech = "automation"
	definitions["machine_operator"] = operator
	
	# Scientist
	var scientist = WorkerDefinition.new()
	scientist.id = "scientist"
	scientist.display_name = "Wissenschaftler"
	scientist.base_cost = {"food": 100, "gold": 200, "knowledge": 50}
	scientist.cost_growth = 1.2
	scientist.efficiency = 2.0
	scientist.specialization = "scientist"
	scientist.neighbor_bonus = 0.03
	scientist.food_consumption = 0.15
	scientist.housing_requirement = "barracks"
	scientist.unlock_tech = "scientific_method"
	definitions["scientist"] = scientist
	
	# Robot
	var robot = WorkerDefinition.new()
	robot.id = "robot"
	robot.display_name = "Roboter"
	robot.base_cost = {"gold": 10000, "knowledge": 500, "stone": 500}
	robot.cost_growth = 1.3
	robot.efficiency = 10.0
	robot.specialization = "general"
	robot.neighbor_bonus = 0.0
	robot.food_consumption = 0.0
	robot.housing_requirement = "automated_habitat"
	robot.unlock_tech = "robotics"
	definitions["robot"] = robot
	
	# Drone
	var drone = WorkerDefinition.new()
	drone.id = "drone"
	drone.display_name = "Drohne"
	drone.base_cost = {"gold": 5000, "knowledge": 1000}
	drone.cost_growth = 1.25
	drone.efficiency = 20.0
	drone.specialization = "operator"
	drone.neighbor_bonus = 0.0
	drone.food_consumption = 0.0
	drone.housing_requirement = "automated_habitat"
	drone.unlock_tech = "drone_tech"
	definitions["drone"] = drone

func initialize() -> void:
	unlock_worker("laborer")
	worker_counts["laborer"] = 5
	
	for id in unlocked_workers:
		if not worker_counts.has(id):
			worker_counts[id] = 0
	
	_update_morale()

func unlock_worker(worker_id: String) -> bool:
	if worker_id in unlocked_workers:
		return false
	if not definitions.has(worker_id):
		return false
	
	var def = definitions[worker_id]
	if def.unlock_tech != "":
		if not game_state.technology.has_researched(def.unlock_tech):
			return false
	
	unlocked_workers.append(worker_id)
	if not worker_counts.has(worker_id):
		worker_counts[worker_id] = 0
	game_state.emit_signal("worker_changed", worker_id, worker_counts[worker_id])
	return true

func hire_worker(worker_id: String, amount: int = 1) -> bool:
	if not definitions.has(worker_id):
		return false
	if not unlocked_workers.has(worker_id):
		if not unlock_worker(worker_id):
			return false
	
	var def = definitions[worker_id]
	var current = worker_counts.get(worker_id, 0)
	
	if def.max_count > 0 and current + amount > def.max_count:
		amount = def.max_count - current
		if amount <= 0: return false
	
	# Check housing
	if not _has_housing_for(def, amount):
		return false
	
	# Check costs
	var total_costs = {}
	for res_id in def.base_cost:
		total_costs[res_id] = def.get_total_cost(current, amount, res_id)
	
	if not game_state.can_afford(total_costs):
		return false
	
	# Spend resources
	game_state.spend_resources(total_costs)
	
	# Apply
	worker_counts[worker_id] = current + amount
	game_state.emit_signal("worker_changed", worker_id, worker_counts[worker_id])
	game_state.statistics.workers_hired[worker_id] = game_state.statistics.workers_hired.get(worker_id, 0) + amount
	
	_update_morale()
	return true

func fire_worker(worker_id: String, amount: int = 1) -> bool:
	var current = worker_counts.get(worker_id, 0)
	if current < amount:
		return false
	
	var def = definitions[worker_id]
	
	# Refund 50% of last hired cost
	var refund = {}
	for res_id in def.base_cost:
		var cost = def.get_total_cost(current - amount, amount, res_id)
		refund[res_id] = cost * 0.5
	
	game_state.gain_resources(refund)
	worker_counts[worker_id] = current - amount
	game_state.emit_signal("worker_changed", worker_id, worker_counts[worker_id])
	
	_update_morale()
	return true

func get_count(worker_id: String) -> int:
	return worker_counts.get(worker_id, 0)

func get_total_count(worker_id: String) -> int:
	return get_count(worker_id)

func get_total_food_consumption() -> float:
	var total = 0.0
	for worker_id in worker_counts:
		var def = definitions.get(worker_id)
		if def:
			total += def.food_consumption * worker_counts[worker_id]
	return total

func get_housing_capacity() -> int:
	var capacity = 0
	for building_id in game_state.buildings.owned_buildings:
		var building = game_state.buildings.owned_buildings[building_id]
		var def = game_state.buildings.definitions.get(building_id)
		if def and def.category == "housing":
			var housing_cap = game_state.config.housing_capacity_per_level.get(building_id, 10)
			capacity += building.level * housing_cap
	return capacity

func get_housing_used() -> int:
	var used = 0
	for worker_id in worker_counts:
		var def = definitions.get(worker_id)
		if def:
			used += worker_counts[worker_id]
	return used

func _has_housing_for(def: WorkerDefinition, amount: int) -> bool:
	var current_used = get_housing_used()
	var capacity = get_housing_capacity()
	return current_used + amount <= capacity

func update_efficiency() -> void:
	# Calculate morale based on food and housing
	var food_per_worker = 0.0
	var total_workers = 0
	for worker_id in worker_counts:
		var def = definitions.get(worker_id)
		if def:
			total_workers += worker_counts[worker_id]
	
	if total_workers > 0:
		var food_production = game_state.resource_rates.get("food", 0)
		food_per_worker = food_production / total_workers
	
	var food_morale = clamp(food_per_worker / game_state.config.morale_food_threshold, 0.0, 1.5)
	
	var housing_used = get_housing_used()
	var housing_cap = get_housing_capacity()
	var housing_morale = 1.0
	if housing_cap > 0:
		housing_morale = clamp(1.0 - (housing_used / housing_cap) * 0.5, 0.5, 1.0)
	
	morale = base_morale * food_morale * housing_morale
	morale = clamp(morale, 0.1, 2.0)

func get_morale() -> float:
	return morale

func get_worker_efficiency(worker_id: String, building_id: String = "") -> float:
	var def = definitions.get(worker_id)
	if not def: return 1.0
	
	var base_eff = def.efficiency
	
	# Neighbor bonus
	var same_type_count = worker_counts.get(worker_id, 0)
	var neighbor_bonus = 1.0 + def.neighbor_bonus * (same_type_count - 1)
	
	# Specialization bonus
	var spec_bonus = 1.0
	if building_id != "":
		spec_bonus = def.get_specialization_bonus(building_id)
	
	# Morale
	var morale_mult = morale
	
	# Pollution penalty
	var pollution = game_state.modifiers.get_modifier("pollution", 0.0)
	var pollution_penalty = max(0.0, 1.0 - pollution * 0.01)
	
	return base_eff * neighbor_bonus * spec_bonus * morale_mult * pollution_penalty

func assign_worker(worker_id: String, building_id: String, amount: int = 1) -> bool:
	var available = worker_counts.get(worker_id, 0)
	# Subtract already assigned
	for b_id in worker_assignments:
		if worker_assignments[b_id].has(worker_id):
			available -= worker_assignments[b_id][worker_id]
	
	if available < amount:
		return false
	
	if not worker_assignments.has(building_id):
		worker_assignments[building_id] = {}
	
	worker_assignments[building_id][worker_id] = worker_assignments[building_id].get(worker_id, 0) + amount
	
	# Update building assigned workers
	if game_state.buildings.owned_buildings.has(building_id):
		game_state.buildings.owned_buildings[building_id].assigned_workers += amount
	
	return true

func unassign_worker(worker_id: String, building_id: String, amount: int = 1) -> bool:
	if not worker_assignments.has(building_id):
		return false
	if not worker_assignments[building_id].has(worker_id):
		return false
	
	var assigned = worker_assignments[building_id][worker_id]
	if assigned < amount:
		return false
	
	worker_assignments[building_id][worker_id] -= amount
	if worker_assignments[building_id][worker_id] <= 0:
		worker_assignments[building_id].erase(worker_id)
	
	if game_state.buildings.owned_buildings.has(building_id):
		game_state.buildings.owned_buildings[building_id].assigned_workers -= amount
	
	return true

func get_assigned(worker_id: String, building_id: String) -> int:
	return worker_assignments.get(building_id, {}).get(worker_id, 0)

func _update_morale() -> void:
	update_efficiency()

func serialize() -> Dictionary:
	return {
		"counts": worker_counts,
		"unlocked": unlocked_workers,
		"assignments": worker_assignments,
		"morale": morale
	}

func deserialize(data: Dictionary) -> void:
	worker_counts = data.get("counts", {})
	unlocked_workers = data.get("unlocked", [])
	worker_assignments = data.get("assignments", {})
	morale = data.get("morale", 1.0)
	
	# Ensure all unlocked have counts
	for id in unlocked_workers:
		if not worker_counts.has(id):
			worker_counts[id] = 0
	
	_update_morale()