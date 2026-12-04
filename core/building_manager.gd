extends RefCounted
class_name BuildingManager

var game_state: GameState
var definitions: Dictionary = {}  # id -> BuildingDefinition
var owned_buildings: Dictionary = {}  # id -> BuildingInstance
var unlocked_buildings: Array[String] = []

class BuildingInstance:
	var id: String
	var level: int = 0
	var assigned_workers: int = 0
	var efficiency_modifier: float = 1.0
	var auto_build_enabled: bool = false
	
	func get_efficiency() -> float:
		return efficiency_modifier
	
	func get_synergy_multiplier() -> float:
		# Calculated by process_synergies
		return 1.0

func load_definitions() -> void:
	# Load from resource file
	var resource = ResourceLoader.load("res://data/buildings.tres")
	if resource:
		for def in resource.definitions:
			definitions[def.id] = def
	else:
		# Create default definitions for testing
		_create_default_definitions()

func _create_default_definitions() -> void:
	# Quarry
	var quarry = BuildingDefinition.new()
	quarry.id = "quarry"
	quarry.display_name = "Steinbruch"
	quarry.category = "production"
	quarry.base_cost = {"stone": 10, "wood": 5}
	quarry.cost_growth = 1.15
	quarry.production = {"stone": 0.5}
	quarry.worker_slots = 2
	quarry.preferred_worker_type = "mason"
	quarry.milestone_bonuses = {
		10: {"type": "production_multiplier", "value": 2.0},
		25: {"type": "production_multiplier", "value": 2.0},
		50: {"type": "production_multiplier", "value": 2.0},
		100: {"type": "production_multiplier", "value": 2.0}
	}
	definitions["quarry"] = quarry
	
	# Sawmill
	var sawmill = BuildingDefinition.new()
	sawmill.id = "sawmill"
	sawmill.display_name = "Sägewerk"
	sawmill.category = "production"
	sawmill.base_cost = {"stone": 5, "wood": 20}
	sawmill.cost_growth = 1.15
	sawmill.production = {"wood": 0.8}
	sawmill.worker_slots = 2
	sawmill.preferred_worker_type = "carpenter"
	sawmill.milestone_bonuses = {
		10: {"type": "production_multiplier", "value": 2.0},
		25: {"type": "production_multiplier", "value": 2.0},
		50: {"type": "production_multiplier", "value": 2.0}
	}
	definitions["sawmill"] = sawmill
	
	# Lime Kiln
	var lime_kiln = BuildingDefinition.new()
	lime_kiln.id = "lime_kiln"
	lime_kiln.display_name = "Kalkofen"
	lime_kiln.category = "production"
	lime_kiln.base_cost = {"stone": 30, "wood": 15}
	lime_kiln.cost_growth = 1.15
	lime_kiln.production = {"mortar": 0.3}
	lime_kiln.consumption = {"wood": 0.2}  # Fuel
	lime_kiln.worker_slots = 1
	lime_kiln.preferred_worker_type = "mason"
	definitions["lime_kiln"] = lime_kiln
	
	# Farm
	var farm = BuildingDefinition.new()
	farm.id = "farm"
	farm.display_name = "Feld / Farm"
	farm.category = "production"
	farm.base_cost = {"wood": 10, "food": 5}
	farm.cost_growth = 1.12
	farm.production = {"food": 1.0}
	farm.worker_slots = 3
	farm.preferred_worker_type = "laborer"
	definitions["farm"] = farm
	
	# Kitchen
	var kitchen = BuildingDefinition.new()
	kitchen.id = "kitchen"
	kitchen.display_name = "Küche"
	kitchen.category = "production"
	kitchen.base_cost = {"stone": 20, "wood": 10}
	kitchen.cost_growth = 1.15
	kitchen.production = {"food": 2.0}
	kitchen.consumption = {"wood": 0.5}
	kitchen.worker_slots = 2
	kitchen.preferred_worker_type = "laborer"
	definitions["kitchen"] = kitchen
	
	# Barracks
	var barracks = BuildingDefinition.new()
	barracks.id = "barracks"
	barracks.display_name = "Kaserne"
	barracks.category = "housing"
	barracks.base_cost = {"stone": 50, "wood": 30}
	barracks.cost_growth = 1.2
	barracks.worker_slots = 0
	barracks.max_level = 10
	definitions["barracks"] = barracks
	
	# Market
	var market = BuildingDefinition.new()
	market.id = "market"
	market.display_name = "Markt"
	market.category = "utility"
	market.base_cost = {"stone": 100, "wood": 50, "gold": 20}
	market.cost_growth = 1.18
	market.production = {"gold": 0.5}
	market.worker_slots = 1
	market.preferred_worker_type = "laborer"
	definitions["market"] = market
	
	# Research Tower
	var research = BuildingDefinition.new()
	research.id = "research_tower"
	research.display_name = "Forschungsturm"
	research.category = "utility"
	research.base_cost = {"stone": 200, "wood": 100, "gold": 50}
	research.cost_growth = 1.2
	research.production = {"knowledge": 0.2}
	research.worker_slots = 2
	research.preferred_worker_type = "scientist"
	definitions["research_tower"] = research
	
	# Road Network
	var roads = BuildingDefinition.new()
	roads.id = "road_network"
	roads.display_name = "Straßennetz"
	roads.category = "utility"
	roads.base_cost = {"stone": 50, "wood": 20}
	roads.cost_growth = 1.15
	roads.synergies = [
		{"target_id": "quarry", "bonus_type": "transport", "value": 0.1},
		{"target_id": "sawmill", "bonus_type": "transport", "value": 0.1},
		{"target_id": "lime_kiln", "bonus_type": "transport", "value": 0.1}
	]
	definitions["road_network"] = roads
	
	# Caravanserai
	var caravan = BuildingDefinition.new()
	caravan.id = "caravanserai"
	caravan.display_name = "Karawanserei"
	caravan.category = "utility"
	caravan.base_cost = {"stone": 150, "wood": 100, "gold": 100}
	caravan.cost_growth = 1.18
	caravan.production = {"gold": 1.0}
	caravan.worker_slots = 2
	caravan.preferred_worker_type = "laborer"
	definitions["caravanserai"] = caravan
	
	# Workshop
	var workshop = BuildingDefinition.new()
	workshop.id = "workshop"
	workshop.display_name = "Werkstatt"
	workshop.category = "production"
	workshop.base_cost = {"stone": 100, "wood": 50, "gold": 50}
	workshop.cost_growth = 1.15
	workshop.production = {"stone": 0.2, "wood": 0.2, "mortar": 0.1}
	workshop.worker_slots = 3
	workshop.preferred_worker_type = "engineer"
	definitions["workshop"] = workshop
	
	# Factory (Industry path)
	var factory = BuildingDefinition.new()
	factory.id = "factory"
	factory.display_name = "Fabrik"
	factory.category = "production"
	factory.base_cost = {"stone": 500, "wood": 200, "gold": 500, "knowledge": 100}
	factory.cost_growth = 1.2
	factory.production = {"stone": 5.0, "wood": 3.0, "mortar": 2.0}
	factory.consumption = {"food": 2.0, "wood": 1.0}  # Energy/fuel
	factory.pollution = 5.0
	factory.worker_slots = 10
	factory.preferred_worker_type = "operator"
	factory.unlock_requirement = {"tech": "mass_production"}
	definitions["factory"] = factory
	
	# Automated Habitat (Tech path)
	var auto_habitat = BuildingDefinition.new()
	auto_habitat.id = "automated_habitat"
	auto_habitat.display_name = "Automatisiertes Habitat"
	auto_habitat.category = "housing"
	auto_habitat.base_cost = {"stone": 1000, "gold": 1000, "knowledge": 500}
	auto_habitat.cost_growth = 1.25
	auto_habitat.worker_slots = 0
	auto_habitat.max_level = 5
	auto_habitat.unlock_requirement = {"tech": "robotics"}
	definitions["automated_habitat"] = auto_habitat

func initialize() -> void:
	# Unlock starting buildings
	unlock_building("quarry")
	unlock_building("sawmill")
	unlock_building("farm")
	unlock_building("barracks")
	
	# Create instances for unlocked buildings
	for id in unlocked_buildings:
		owned_buildings[id] = BuildingInstance.new()
		owned_buildings[id].id = id

func unlock_building(building_id: String) -> bool:
	if building_id in unlocked_buildings:
		return false
	if not definitions.has(building_id):
		return false
	
	var def = definitions[building_id]
	# Check unlock requirements
	if def.unlock_requirement:
		if not _check_unlock_requirements(def.unlock_requirement):
			return false
	
	unlocked_buildings.append(building_id)
	owned_buildings[building_id] = BuildingInstance.new()
	owned_buildings[building_id].id = building_id
	game_state.emit_signal("building_changed", building_id, 0)
	return true

func _check_unlock_requirements(req: Dictionary) -> bool:
	if req.has("tech"):
		return game_state.technology.has_researched(req["tech"])
	if req.has("building_count"):
		for b_id in req["building_count"]:
			if get_level(b_id) < req["building_count"][b_id]:
				return false
	return true

func buy_building(building_id: String, amount: int = 1) -> bool:
	if not definitions.has(building_id):
		return false
	
	var def = definitions[building_id]
	if not unlocked_buildings.has(building_id):
		if not unlock_building(building_id):
			return false
	
	var instance = owned_buildings[building_id]
	var current_level = instance.level
	
	if def.max_level > 0 and current_level + amount > def.max_level:
		amount = def.max_level - current_level
		if amount <= 0: return false
	
	# Check costs
	var total_costs = {}
	for res_id in def.base_cost:
		total_costs[res_id] = def.get_total_cost(current_level, amount, res_id)
	
	if not game_state.can_afford(total_costs):
		return false
	
	# Spend resources
	game_state.spend_resources(total_costs)
	
	# Apply
	instance.level += amount
	game_state.emit_signal("building_changed", building_id, instance.level)
	game_state.statistics.buildings_purchased[building_id] = game_state.statistics.buildings_purchased.get(building_id, 0) + amount
	
	# Check milestones
	_check_milestones(building_id, instance.level)
	
	return true

func sell_building(building_id: String, amount: int = 1) -> bool:
	if not owned_buildings.has(building_id):
		return false
	
	var instance = owned_buildings[building_id]
	if instance.level < amount:
		return false
	
	var def = definitions[building_id]
	
	# Refund 50% of current level cost
	var refund = {}
	for res_id in def.base_cost:
		var cost = def.get_total_cost(instance.level - amount, amount, res_id)
		refund[res_id] = cost * 0.5
	
	game_state.gain_resources(refund)
	instance.level -= amount
	game_state.emit_signal("building_changed", building_id, instance.level)
	
	return true

func get_level(building_id: String) -> int:
	return owned_buildings.get(building_id, BuildingInstance.new()).level

func get_total_count(building_id: String) -> int:
	return get_level(building_id)

func get_production_rate(building_id: String) -> Dictionary:
	var instance = owned_buildings.get(building_id)
	if not instance or instance.level <= 0:
		return {}
	
	var def = definitions[building_id]
	var efficiency = instance.get_efficiency()
	var milestone_mult = def.get_milestone_multiplier(instance.level)
	var synergy_mult = instance.get_synergy_multiplier()
	
	var rates = {}
	for res_id in def.production:
		rates[res_id] = def.production[res_id] * instance.level * efficiency * milestone_mult * synergy_mult
	for res_id in def.consumption:
		rates[res_id] = -def.consumption[res_id] * instance.level * efficiency * milestone_mult
	
	return rates

func process_synergies() -> void:
	# Calculate synergy multipliers for each building
	for building_id in owned_buildings:
		var instance = owned_buildings[building_id]
		var def = definitions.get(building_id)
		if not def: continue
		
		var total_mult = 1.0
		for synergy in def.synergies:
			var target_id = synergy.get("target_id")
			var bonus_type = synergy.get("bonus_type")
			var value = synergy.get("value", 0.0)
			
			if owned_buildings.has(target_id):
				var target_level = owned_buildings[target_id].level
				if target_level > 0:
					if bonus_type == "transport":
						total_mult += value * target_level
		
		instance.efficiency_modifier = total_mult

func _check_milestones(building_id: String, level: int) -> void:
	var def = definitions[building_id]
	for threshold in def.milestone_bonuses:
		if level >= int(threshold):
			# Milestone reached - bonus applied via get_milestone_multiplier
			game_state.statistics.milestones_reached["%s_%d" % [building_id, threshold]] = true

func serialize() -> Dictionary:
	var data = {}
	for id in owned_buildings:
		var instance = owned_buildings[id]
		data[id] = {
			"level": instance.level,
			"assigned_workers": instance.assigned_workers,
			"auto_build_enabled": instance.auto_build_enabled
		}
	return {
		"owned": data,
		"unlocked": unlocked_buildings
	}

func deserialize(data: Dictionary) -> void:
	owned_buildings.clear()
	unlocked_buildings.clear()
	
	if data.has("owned"):
		for id in data["owned"]:
			var inst_data = data["owned"][id]
			var instance = BuildingInstance.new()
			instance.id = id
			instance.level = inst_data.get("level", 0)
			instance.assigned_workers = inst_data.get("assigned_workers", 0)
			instance.auto_build_enabled = inst_data.get("auto_build_enabled", false)
			owned_buildings[id] = instance
	
	if data.has("unlocked"):
		unlocked_buildings = data["unlocked"]
	else:
		# Fallback: unlock all owned
		for id in owned_buildings:
			if not unlocked_buildings.has(id):
				unlocked_buildings.append(id)