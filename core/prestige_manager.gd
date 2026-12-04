extends RefCounted
class_name PrestigeManager

var game_state: GameState
var dynasty_count: int = 0
var current_planet: int = 0  # 0 = Earth, 1 = Moon, 2 = Mars, etc.
var meta_nodes: Dictionary = {}  # node_id -> level
var meta_tree_definitions: Dictionary = {}  # id -> DynastyMetaNode
var planet_definitions: Dictionary = {}  # id -> PlanetDefinition
var total_prestige_earned: float = 0.0
var current_dynasty_bonus: Dictionary = {}

func load_definitions() -> void:
	var resource = ResourceLoader.load("res://data/prestige.tres")
	if resource:
		for def in resource.meta_nodes:
			meta_tree_definitions[def.id] = def
		for def in resource.planets:
			planet_definitions[def.id] = def
	else:
		_create_default_definitions()

func _create_default_definitions() -> void:
	# META TREE - Starting Bonuses
	var ancestral_resources = DynastyMetaNode.new()
	ancestral_resources.id = "ancestral_resources"
	ancestral_resources.display_name = "Ahnenressourcen"
	ancestral_resources.description = "Starte mit zusätzlichen Basisressourcen."
	ancestral_resources.cost_prestige = 50
	ancestral_resources.max_level = 5
	ancestral_resources.effects = {"start_stone": 100, "start_wood": 50, "start_food": 20}
	ancestral_resources.category = "starting"
	meta_tree_definitions["ancestral_resources"] = ancestral_resources
	
	var experienced_workers = DynastyMetaNode.new()
	experienced_workers.id = "experienced_workers"
	experienced_workers.display_name = "Erfahrene Arbeiter"
	experienced_workers.description = "Starte mit qualifizierten Arbeitern."
	experienced_workers.cost_prestige = 100
	experienced_workers.max_level = 3
	experienced_workers.effects = {"start_mason": 1, "start_carpenter": 1}
	experienced_workers.category = "starting"
	meta_tree_definitions["experienced_workers"] = experienced_workers
	
	var blueprint_library = DynastyMetaNode.new()
	blueprint_library.id = "blueprint_library"
	blueprint_library.display_name = "Bauplanbibliothek"
	blueprint_library.description = "Starte mit einer freigeschalteten Technologie."
	blueprint_library.cost_prestige = 200
	blueprint_library.max_level = 3
	blueprint_library.effects = {"start_tech": "masonry"}
	blueprint_library.category = "starting"
	meta_tree_definitions["blueprint_library"] = blueprint_library
	
	var family_fortune = DynastyMetaNode.new()
	family_fortune.id = "family_fortune"
	family_fortune.display_name = "Familienvermögen"
	family_fortune.description = "Starte mit Gold."
	family_fortune.cost_prestige = 75
	family_fortune.max_level = 5
	family_fortune.effects = {"start_gold": 500}
	family_fortune.category = "starting"
	meta_tree_definitions["family_fortune"] = family_fortune
	
	# META TREE - Efficiency
	var bloodline_mastery = DynastyMetaNode.new()
	bloodline_mastery.id = "bloodline_mastery"
	bloodline_mastery.display_name = "Blutlinien-Meisterschaft"
	bloodline_mastery.description = "Alle Produktion +5% pro Dynastie."
	bloodline_mastery.cost_prestige = 100
	bloodline_mastery.max_level = 10
	bloodline_mastery.effects = {"global_production_multiplier": 0.05}
	bloodline_mastery.category = "efficiency"
	meta_tree_definitions["bloodline_mastery"] = bloodline_mastery
	
	var institutional_memory = DynastyMetaNode.new()
	institutional_memory.id = "institutional_memory"
	institutional_memory.display_name = "Institutionelles Gedächtnis"
	institutional_memory.description = "Arbeitereffizienz +2% pro Dynastie."
	institutional_memory.cost_prestige = 150
	institutional_memory.max_level = 10
	institutional_memory.effects = {"worker_efficiency": 0.02}
	institutional_memory.category = "efficiency"
	meta_tree_definitions["institutional_memory"] = institutional_memory
	
	var trade_connections = DynastyMetaNode.new()
	trade_connections.id = "trade_connections"
	trade_connections.display_name = "Handelsverbindungen"
	trade_connections.description = "Gold-Einkommen +3% pro Dynastie."
	trade_connections.cost_prestige = 150
	trade_connections.max_level = 10
	trade_connections.effects = {"gold_multiplier": 0.03}
	trade_connections.category = "efficiency"
	meta_tree_definitions["trade_connections"] = trade_connections
	
	# META TREE - Path Specialization
	var craft_dynasty = DynastyMetaNode.new()
	craft_dynasty.id = "craft_dynasty"
	craft_dynasty.display_name = "Handwerker-Dynastie"
	craft_dynasty.description = "Spezialisierung auf Handwerk: +Qualität, +Tourismus, +Klickkraft."
	craft_dynasty.cost_prestige = 500
	craft_dynasty.max_level = 1
	craft_dynasty.excludes = ["industry_dynasty", "trade_dynasty", "tech_dynasty", "hybrid_dynasty"]
	craft_dynasty.effects = {"quality_bonus": 0.5, "tourism_multiplier": 2.0, "click_power": 3.0}
	craft_dynasty.category = "path"
	meta_tree_definitions["craft_dynasty"] = craft_dynasty
	
	var industry_dynasty = DynastyMetaNode.new()
	industry_dynasty.id = "industry_dynasty"
	industry_dynasty.display_name = "Industrie-Dynastie"
	industry_dynasty.description = "Spezialisierung auf Industrie: +Durchsatz, -Verschmutzung, +Automatisierung."
	industry_dynasty.cost_prestige = 500
	industry_dynasty.max_level = 1
	industry_dynasty.excludes = ["craft_dynasty", "trade_dynasty", "tech_dynasty", "hybrid_dynasty"]
	industry_dynasty.effects = {"production_speed": 2.0, "pollution_reduction": 0.3, "automation_bonus": 1.5}
	industry_dynasty.category = "path"
	meta_tree_definitions["industry_dynasty"] = industry_dynasty
	
	var trade_dynasty = DynastyMetaNode.new()
	trade_dynasty.id = "trade_dynasty"
	trade_dynasty.display_name = "Händler-Dynastie"
	trade_dynasty.description = "Spezialisierung auf Handel: +Marktzugang, +Karawanen, +Preisstabilität."
	trade_dynasty.cost_prestige = 500
	trade_dynasty.max_level = 1
	trade_dynasty.excludes = ["craft_dynasty", "industry_dynasty", "tech_dynasty", "hybrid_dynasty"]
	trade_dynasty.effects = {"market_access": 2.0, "caravan_capacity": 2.0, "price_stability": 0.5}
	trade_dynasty.category = "path"
	meta_tree_definitions["trade_dynasty"] = trade_dynasty
	
	var tech_dynasty = DynastyMetaNode.new()
	tech_dynasty.id = "tech_dynasty"
	tech_dynasty.display_name = "Technologie-Dynastie"
	tech_dynasty.description = "Spezialisierung auf Technologie: +Forschung, +Roboter, -Energiekosten."
	tech_dynasty.cost_prestige = 500
	tech_dynasty.max_level = 1
	tech_dynasty.excludes = ["craft_dynasty", "industry_dynasty", "trade_dynasty", "hybrid_dynasty"]
	tech_dynasty.effects = {"research_speed": 2.0, "robot_efficiency": 2.0, "energy_cost_reduction": 0.3}
	tech_dynasty.category = "path"
	meta_tree_definitions["tech_dynasty"] = tech_dynasty
	
	var hybrid_dynasty = DynastyMetaNode.new()
	hybrid_dynasty.id = "hybrid_dynasty"
	hybrid_dynasty.display_name = "Hybrid-Dynastie"
	hybrid_dynasty.description = "Schwächere Boni, aber zwei Pfade kombinierbar."
	hybrid_dynasty.cost_prestige = 750
	hybrid_dynasty.max_level = 1
	hybrid_dynasty.excludes = ["craft_dynasty", "industry_dynasty", "trade_dynasty", "tech_dynasty"]
	hybrid_dynasty.effects = {"dual_path": true, "hybrid_penalty": 0.7}
	hybrid_dynasty.category = "path"
	meta_tree_definitions["hybrid_dynasty"] = hybrid_dynasty
	
	# META TREE - New Content
	var new_route_transatlantic = DynastyMetaNode.new()
	new_route_transatlantic.id = "new_route_transatlantic"
	new_route_transatlantic.display_name = "Transatlantische Route"
	new_route_transatlantic.description = "Schaltet eine neue Route über den Atlantik frei."
	new_route_transatlantic.cost_prestige = 1000
	new_route_transatlantic.max_level = 1
	new_route_transatlantic.effects = {"unlock_route": "transatlantic_route"}
	new_route_transatlantic.category = "content"
	meta_tree_definitions["new_route_transatlantic"] = new_route_transatlantic
	
	var new_building_wonder = DynastyMetaNode.new()
	new_building_wonder.id = "new_building_wunder"
	new_building_wonder.display_name = "Weltwunder"
	new_building_wunder.description = "Schaltet den Bau von Weltwundern frei."
	new_building_wonder.cost_prestige = 2000
	new_building_wonder.max_level = 1
	new_building_wonder.effects = {"unlock_building": "wonder"}
	new_building_wonder.category = "content"
	meta_tree_definitions["new_building_wunder"] = new_building_wonder
	
	# PLANETS
	var moon = PlanetDefinition.new()
	moon.id = "moon"
	moon.display_name = "Mond"
	moon.circumference_meters = 10900000
	moon.gravity = 0.16
	moon.atmosphere = "none"
	moon.new_resources = ["regolith", "helium3", "water_ice"]
	moon.new_buildings = ["regolith_miner", "ice_extractor", "helium3_collector", "vacuum_habitat"]
	moon.new_workers = ["moon_miner", "vacuum_engineer"]
	moon.new_techs = ["vacuum_construction", "life_support", "isru"]
	moon.mechanics = {"vacuum": true, "radiation": true, "temperature_extremes": true}
	moon.unlock_requirement = {"dynasties": 3}
	moon.environment_modifiers = {"stone": 2.0, "decay": 0.1}
	planet_definitions["moon"] = moon
	
	var mars = PlanetDefinition.new()
	mars.id = "mars"
	mars.display_name = "Mars"
	mars.circumference_meters = 21300000
	mars.gravity = 0.38
	mars.atmosphere = "thin"
	mars.new_resources = ["iron", "co2", "perchlorates", "water"]
	mars.new_buildings = ["iron_mine", "co2_extractor", "perchlorate_processor", "greenhouse", "radiation_shield"]
	mars.new_workers = ["mars_miner", "terraformer"]
	mars.new_techs = ["terraforming", "radiation_protection", "atmosphere_processing"]
	mars.mechanics = {"radiation": true, "dust_storms": true, "terraforming_progress": true}
	mars.unlock_requirement = {"dynasties": 5, "achievements": "mars_ready"}
	mars.environment_modifiers = {"iron": 3.0, "decay": 0.5}
	planet_definitions["mars"] = mars
	
	var europa = PlanetDefinition.new()
	europa.id = "europa"
	europa.display_name = "Europa"
	europa.circumference_meters = 9800000
	europa.gravity = 0.13
	europa.atmosphere = "tenuous"
	europa.new_resources = ["water", "salt", "organics"]
	europa.new_buildings = ["ice_drill", "submarine_base", "organics_extractor"]
	europa.new_workers = ["ice_diver", "xenobiologist"]
	europa.new_techs = ["ice_drilling", "subsurface_exploration", "cryobiology"]
	europa.mechanics = {"subsurface_ocean": true, "radiation": true, "cryovolcanism": true}
	europa.unlock_requirement = {"dynasties": 7, "planets": ["moon", "mars"]}
	europa.environment_modifiers = {"water": 5.0, "decay": 0.2}
	planet_definitions["europa"] = europa
	
	var titan = PlanetDefinition.new()
	titan.id = "titan"
	titan.display_name = "Titan"
	titan.circumference_meters = 16200000
	titan.gravity = 0.14
	titan.atmosphere = "thick"
	titan.new_resources = ["methane", "nitrogen", "tholins"]
	titan.new_buildings = ["methane_lake_harvester", "nitrogen_extractor", "tholin_processor", "cryovolcano_tap"]
	titan.new_workers = ["methane_harvester", "atmosphere_chemist"]
	titan.new_techs = ["hydrocarbon_chemistry", "cryovolcanism", "thick_atmosphere_ops"]
	titan.mechanics = {"methane_cycle": true, "cryovolcanism": true, "organic_chemistry": true}
	titan.unlock_requirement = {"dynasties": 10, "planets": ["moon", "mars", "europa"]}
	titan.environment_modifiers = {"methane": 5.0, "decay": 0.3}
	planet_definitions["titan"] = titan

func initialize() -> void:
	dynasty_count = 0
	current_planet = 0
	meta_nodes.clear()
	current_dynasty_bonus.clear()
	total_prestige_earned = 0.0

func calculate_prestige_gain() -> float:
	# Formula: sqrt(wall_meters) * quality * path_multiplier * dynasty_bonus
	var wall_meters = game_state.wall.total_meters_built
	var quality = game_state.wall.get_average_quality()
	
	var path_multiplier = 1.0
	var path = game_state.technology.committed_path
	match path:
		"craft": path_multiplier = 1.5
		"industry": path_multiplier = 1.2
		"trade": path_multiplier = 1.3
		"tech": path_multiplier = 1.4
		"hybrid": path_multiplier = 1.1
	
	var base = MathUtils.safe_pow(wall_meters, 0.5) * quality * path_multiplier
	
	# Dynasty diminishing returns
	var dynasty_mult = MathUtils.safe_pow(game_state.config.dynasty_diminishing_returns, dynasty_count)
	
	return MathUtils.safe_mul(base, dynasty_mult)

func can_prestige_dynasty() -> bool:
	# Can prestige at 50%+ or 100%
	var pct = game_state.get_wall_percentage()
	return pct >= 50.0

def start_dynasty() -> bool:
	if not can_prestige_dynasty():
		return false
	
	var prestige_gain = calculate_prestige_gain()
	if prestige_gain <= 0:
		return false
	
	# Award prestige
	game_state.resources["prestige"] = MathUtils.safe_add(game_state.resources.get("prestige", 0), prestige_gain)
	total_prestige_earned = MathUtils.safe_add(total_prestige_earned, prestige_gain)
	game_state.emit_signal("resource_changed", "prestige", 0, game_state.resources["prestige"])
	
	# Increment dynasty
	dynasty_count += 1
	
	# Apply meta-tree bonuses for new dynasty
	_apply_dynasty_bonuses()
	
	# Reset game state but keep meta progress
	_reset_for_new_dynasty()
	
	game_state.emit_signal("dynasty_started", dynasty_count)
	game_state.statistics.dynasties_completed += 1
	game_state.statistics.total_prestige_earned = total_prestige_earned
	
	return true

func _apply_dynasty_bonuses() -> void:
	current_dynasty_bonus.clear()
	
	# Starting bonuses
	for node_id in meta_nodes:
		var level = meta_nodes[node_id]
		var def = meta_tree_definitions.get(node_id)
		if not def: continue
		
		for effect_key in def.effects:
			var value = def.effects[effect_key] * level
			current_dynasty_bonus[effect_key] = current_dynasty_bonus.get(effect_key, 0.0) + value
	
	# Dynasty count bonuses
	var bloodline_level = meta_nodes.get("bloodline_mastery", 0)
	if bloodline_level > 0:
		current_dynasty_bonus["global_production_multiplier"] = current_dynasty_bonus.get("global_production_multiplier", 0.0) + 0.05 * dynasty_count * bloodline_level
	
	var memory_level = meta_nodes.get("institutional_memory", 0)
	if memory_level > 0:
		current_dynasty_bonus["worker_efficiency"] = current_dynasty_bonus.get("worker_efficiency", 0.0) + 0.02 * dynasty_count * memory_level
	
	var trade_level = meta_nodes.get("trade_connections", 0)
	if trade_level > 0:
		current_dynasty_bonus["gold_multiplier"] = current_dynasty_bonus.get("gold_multiplier", 0.0) + 0.03 * dynasty_count * trade_level

func _reset_for_new_dynasty() -> void:
	# Reset resources (keep prestige)
	var keep_resources = ["prestige"]
	var new_resources = {}
	for res_id in game_state.resources:
		if res_id in keep_resources:
			new_resources[res_id] = game_state.resources[res_id]
		else:
			new_resources[res_id] = 0.0
	
	# Apply starting bonuses
	for bonus_key in current_dynasty_bonus:
		if bonus_key == "start_stone":
			new_resources["stone"] = MathUtils.safe_add(new_resources.get("stone", 0), current_dynasty_bonus[bonus_key])
		elif bonus_key == "start_wood":
			new_resources["wood"] = MathUtils.safe_add(new_resources.get("wood", 0), current_dynasty_bonus[bonus_key])
		elif bonus_key == "start_food":
			new_resources["food"] = MathUtils.safe_add(new_resources.get("food", 0), current_dynasty_bonus[bonus_key])
		elif bonus_key == "start_gold":
			new_resources["gold"] = MathUtils.safe_add(new_resources.get("gold", 0), current_dynasty_bonus[bonus_key])
	
	game_state.resources = new_resources
	
	# Reset buildings
	game_state.buildings.owned_buildings.clear()
	game_state.buildings.initialize()
	
	# Reset workers
	game_state.workers.worker_counts.clear()
	game_state.workers.initialize()
	
	# Reset technology (keep meta-tree unlocks)
	game_state.technology.researched.clear()
	game_state.technology.committed_path = ""
	game_state.technology.completed_paths.clear()
	game_state.technology.initialize()
	
	# Reset wall
	game_state.wall.initialize()
	
	# Reset world map
	game_state.world_map.initialize()
	
	# Reset events
	game_state.events.initialize()
	
	# Reset modifiers
	game_state.modifiers.initialize()
	
	# Reset statistics (keep lifetime)
	game_state.statistics.initialize()
	
	# Re-apply meta bonuses to modifiers
	for bonus_key in current_dynasty_bonus:
		if bonus_key != "start_stone" and bonus_key != "start_wood" and bonus_key != "start_food" and bonus_key != "start_gold":
			game_state.modifiers.add_permanent_modifier(bonus_key, current_dynasty_bonus[bonus_key])

func can_prestige_planet(planet_id: String) -> bool:
	var planet = planet_definitions.get(planet_id)
	if not planet: return false
	
	# Check unlock requirements
	var req = planet.unlock_requirement
	if req.has("dynasties"):
		if dynasty_count < req["dynasties"]:
			return false
	if req.has("planets"):
		for p in req["planets"]:
			if not game_state.statistics.planets_visited.has(p):
				return false
	if req.has("achievements"):
		for ach in req["achievements"]:
			if not game_state.achievements.is_unlocked(ach):
				return false
	
	return true

func start_planet(planet_id: String) -> bool:
	if not can_prestige_planet(planet_id):
		return false
	
	var planet = planet_definitions.get(planet_id)
	if not planet: return false
	
	# Award prestige for planet completion
	var prestige_gain = calculate_prestige_gain() * 10.0
	game_state.resources["prestige"] = MathUtils.safe_add(game_state.resources.get("prestige", 0), prestige_gain)
	total_prestige_earned = MathUtils.safe_add(total_prestige_earned, prestige_gain)
	
	# Switch planet
	current_planet = planet_definitions.keys().find(planet_id)
	
	# Reset for new planet (more thorough reset)
	_reset_for_new_planet(planet)
	
	game_state.emit_signal("planet_changed", planet_id)
	game_state.statistics.planets_visited.append(planet_id)
	
	return true

func _reset_for_new_planet(planet: PlanetDefinition) -> void:
	# Similar to dynasty reset but also:
	# - Change circumference
	game_state.config.earth_circumference_meters = planet.circumference_meters
	# - Load new resources, buildings, workers, techs
	# - Apply environment modifiers
	game_state.modifiers.clear()
	for res_id in planet.environment_modifiers:
		game_state.modifiers.add_permanent_modifier(res_id, planet.environment_modifiers[res_id])
	
	# Add new definitions dynamically (would need definition loading system)
	# For now, just reset
	_reset_for_new_dynasty()

func buy_meta_node(node_id: String) -> bool:
	var def = meta_tree_definitions.get(node_id)
	if not def: return false
	
	var current_level = meta_nodes.get(node_id, 0)
	if current_level >= def.max_level:
		return false
	
	# Check prerequisites
	for prereq in def.prerequisites:
		if meta_nodes.get(prereq, 0) == 0:
			return false
	
	# Check exclusivity
	for excluded in def.excludes:
		if meta_nodes.get(excluded, 0) > 0:
			return false
	
	# Check cost
	var cost = def.get_cost_for_level(current_level)
	if game_state.resources.get("prestige", 0) < cost:
		return false
	
	# Spend
	game_state.resources["prestige"] -= cost
	game_state.emit_signal("resource_changed", "prestige", game_state.resources["prestige"] + cost, game_state.resources["prestige"])
	
	# Apply
	meta_nodes[node_id] = current_level + 1
	
	# Apply effects immediately if in game
	if def.category == "starting":
		# Will apply on next dynasty
		pass
	else:
		game_state.modifiers.add_permanent_modifier(node_id, def.effects)
	
	game_state.statistics.meta_nodes_purchased[node_id] = meta_nodes[node_id]
	
	return true

func get_node_level(node_id: String) -> int:
	return meta_nodes.get(node_id, 0)

func get_available_meta_nodes() -> Array[Dictionary]:
	var available = []
	for node_id in meta_tree_definitions:
		var def = meta_tree_definitions[node_id]
		var level = meta_nodes.get(node_id, 0)
		if level >= def.max_level:
			continue
		
		var can_buy = true
		for prereq in def.prerequisites:
			if meta_nodes.get(prereq, 0) == 0:
				can_buy = false
				break
		for excluded in def.excludes:
			if meta_nodes.get(excluded, 0) > 0:
				can_buy = false
				break
		
		var cost = def.get_cost_for_level(level)
		available.append({
			"id": node_id,
			"name": def.display_name,
			"description": def.description,
			"cost": cost,
			"level": level,
			"max_level": def.max_level,
			"category": def.category,
			"can_buy": can_buy,
			"effects": def.effects
		})
	
	return available

func get_planet_info(planet_id: String) -> Dictionary:
	var planet = planet_definitions.get(planet_id)
	if not planet: return {}
	
	return {
		"id": planet.id,
		"name": planet.display_name,
		"circumference": planet.circumference_meters,
		"gravity": planet.gravity,
		"atmosphere": planet.atmosphere,
		"unlocked": can_prestige_planet(planet_id),
		"visited": game_state.statistics.planets_visited.has(planet_id),
		"requirements": planet.unlock_requirement
	}

func serialize() -> Dictionary:
	return {
		"dynasty_count": dynasty_count,
		"current_planet": current_planet,
		"meta_nodes": meta_nodes,
		"total_prestige_earned": total_prestige_earned,
		"current_dynasty_bonus": current_dynasty_bonus
	}

func deserialize(data: Dictionary) -> void:
	dynasty_count = data.get("dynasty_count", 0)
	current_planet = data.get("current_planet", 0)
	meta_nodes = data.get("meta_nodes", {})
	total_prestige_earned = data.get("total_prestige_earned", 0.0)
	current_dynasty_bonus = data.get("current_dynasty_bonus", {})
	
	# Re-apply permanent modifiers from meta nodes
	for node_id in meta_nodes:
		var def = meta_tree_definitions.get(node_id)
		if def and def.category != "starting":
			game_state.modifiers.add_permanent_modifier(node_id, def.effects)