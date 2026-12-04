extends RefCounted
class_name WorldMapManager

var game_state: GameState
var regions: Dictionary = {}  # id -> RegionDefinition
var routes: Dictionary = {}  # id -> RouteDefinition
var current_region_index: int = 0
var current_route_id: String = ""
var unlocked_routes: Array[String] = []
var completed_regions: Array[String] = []
var current_branch_path: Array[String] = []  # Track branch choices

func load_definitions() -> void:
	var resource = ResourceLoader.load("res://data/regions.tres")
	if resource:
		for def in resource.regions:
			regions[def.id] = def
		for def in resource.routes:
			routes[def.id] = def
	else:
		_create_default_definitions()

func _create_default_definitions() -> void:
	# NORTHERN ROUTE
	var north_route = RouteDefinition.new()
	north_route.id = "northern_route"
	north_route.display_name = "Nördliche Route"
	north_route.description = "Über Gebirge und Tundra. Kurz aber hart."
	north_route.regions = ["europe_plains", "alps_mountains", "scandinavia_tundra", "arctic_ocean", "bering_strait", "alaska_tundra", "rockies_mountains", "great_plains"]
	north_route.total_length = 18000000
	north_route.unlock_tech = ""
	routes["northern_route"] = north_route
	
	# CENTRAL ROUTE
	var central_route = RouteDefinition.new()
	central_route.id = "central_route"
	central_route.display_name = "Zentrale Route"
	central_route.description = "Ausgewogen durch Wüste und Dschungel. Schifffahrt nötig."
	central_route.regions = ["mediterranean", "sahara_desert", "sahel", "congo_jungle", "atlantic_ocean", "caribbean_islands", "central_america", "pacific_coast"]
	central_route.total_length = 20000000
	central_route.unlock_tech = "shipbuilding"
	routes["central_route"] = central_route
	
	# SOUTHERN ROUTE
	var south_route = RouteDefinition.new()
	south_route.id = "southern_route"
	south_route.display_name = "Südliche Route"
	south_route.description = "Längste Route, extreme Bedingungen, einzigartige Belohnungen."
	south_route.regions = ["mediterranean", "sahara_desert", "kalahari", "antarctic_coast", "southern_ocean", "new_zealand", "pacific_islands", "south_america_coast"]
	south_route.total_length = 22000000
	south_route.unlock_tech = "polar_exploration"
	routes["southern_route"] = south_route
	
	# REGIONS
	# Europe Plains (Start)
	var eu = RegionDefinition.new()
	eu.id = "europe_plains"
	eu.display_name = "Europäische Ebenen"
	eu.length_meters = 2000000
	eu.environment = "plains"
	eu.resource_modifiers = {"food": 1.2, "stone": 1.0}
	eu.milestone_reward = {"resources": {"gold": 100, "knowledge": 50}}
	regions["europe_plains"] = eu
	
	# Alps Mountains
	var alps = RegionDefinition.new()
	alps.id = "alps_mountains"
	alps.display_name = "Die Alpen"
	alps.length_meters = 1500000
	alps.base_cost_multiplier = 2.0
	alps.environment = "mountain"
	alps.resource_modifiers = {"stone": 2.0, "food": 0.5}
	alps.modifiers = {"cost_multiplier": 1.5}
	alps.milestone_reward = {"resources": {"stone": 500, "knowledge": 100}}
	regions["alps_mountains"] = alps
	
	# Scandinavia Tundra
	var scan = RegionDefinition.new()
	scan.id = "scandinavia_tundra"
	scan.display_name = "Skandinavische Tundra"
	scan.length_meters = 2000000
	scan.base_cost_multiplier = 1.5
	scan.environment = "tundra"
	scan.resource_modifiers = {"wood": 1.5, "food": 0.7}
	scan.modifiers = {"heating_required": true}
	scan.milestone_reward = {"resources": {"wood": 1000, "gold": 200}}
	regions["scandinavia_tundra"] = scan
	
	# Arctic Ocean
	var arctic = RegionDefinition.new()
	arctic.id = "arctic_ocean"
	arctic.display_name = "Arktischer Ozean"
	arctic.length_meters = 3000000
	arctic.base_cost_multiplier = 3.0
	arctic.environment = "ocean"
	arctic.required_tech = "ice_bridges"
	arctic.modifiers = {"requires_ships": true, "cost_multiplier": 2.0}
	arctic.milestone_reward = {"resources": {"gold": 500, "knowledge": 200}, "tech": "polar_exploration"}
	regions["arctic_ocean"] = arctic
	
	# Bering Strait
	var bering = RegionDefinition.new()
	bering.id = "bering_strait"
	bering.display_name = "Beringstraße"
	bering.length_meters = 100000
	bering.base_cost_multiplier = 5.0
	bering.environment = "ocean"
	bering.required_tech = "ice_bridges"
	bering.modifiers = {"bridge_cost": 10.0}
	bering.milestone_reward = {"resources": {"stone": 2000, "prestige": 10}}
	regions["bering_strait"] = bering
	
	# Alaska Tundra
	var alaska = RegionDefinition.new()
	alaska.id = "alaska_tundra"
	alaska.display_name = "Alaska"
	alaska.length_meters = 2000000
	alaska.base_cost_multiplier = 1.5
	alaska.environment = "tundra"
	alaska.resource_modifiers = {"stone": 1.5, "gold": 1.2}
	alaska.milestone_reward = {"resources": {"stone": 1000, "gold": 300}}
	regions["alaska_tundra"] = alaska
	
	# Rockies Mountains
	var rockies = RegionDefinition.new()
	rockies.id = "rockies_mountains"
	rockies.display_name = "Rocky Mountains"
	rockies.length_meters = 2500000
	rockies.base_cost_multiplier = 2.0
	rockies.environment = "mountain"
	rockies.resource_modifiers = {"stone": 2.5, "food": 0.5}
	rockies.milestone_reward = {"resources": {"stone": 2000, "knowledge": 300}}
	regions["rockies_mountains"] = rockies
	
	# Great Plains
	var plains = RegionDefinition.new()
	plains.id = "great_plains"
	plains.display_name = "Große Ebenen"
	plains.length_meters = 3000000
	plains.environment = "plains"
	plains.resource_modifiers = {"food": 1.5, "wood": 1.0}
	plains.milestone_reward = {"resources": {"food": 2000, "gold": 500}, "prestige": 20}
	regions["great_plains"] = plains
	
	# CENTRAL ROUTE REGIONS
	var med = RegionDefinition.new()
	med.id = "mediterranean"
	med.display_name = "Mittelmeerraum"
	med.length_meters = 2000000
	med.environment = "plains"
	med.resource_modifiers = {"food": 1.3, "gold": 1.2}
	regions["mediterranean"] = med
	
	var sahara = RegionDefinition.new()
	sahara.id = "sahara_desert"
	sahara.display_name = "Sahara"
	sahara.length_meters = 4000000
	sahara.base_cost_multiplier = 1.5
	sahara.environment = "desert"
	sahara.resource_modifiers = {"stone": 1.2, "food": 0.2, "water": 0.1}
	sahara.modifiers = {"water_consumption": 2.0, "heat_penalty": 0.8}
	sahara.milestone_reward = {"resources": {"gold": 300, "knowledge": 150}}
	regions["sahara_desert"] = sahara
	
	var sahel = RegionDefinition.new()
	sahel.id = "sahel"
	sahel.display_name = "Sahelzone"
	sahel.length_meters = 1500000
	sahel.environment = "plains"
	sahel.resource_modifiers = {"food": 1.0, "wood": 1.2}
	regions["sahel"] = sahel
	
	var congo = RegionDefinition.new()
	congo.id = "congo_jungle"
	congo.display_name = "Kongobecken"
	congo.length_meters = 3000000
	congo.base_cost_multiplier = 1.3
	congo.environment = "jungle"
	congo.resource_modifiers = {"wood": 2.0, "food": 1.2}
	congo.modifiers = {"overgrowth": 1.5, "disease_risk": 1.2}
	congo.milestone_reward = {"resources": {"wood": 2000, "food": 1000}}
	regions["congo_jungle"] = congo
	
	var atlantic = RegionDefinition.new()
	atlantic.id = "atlantic_ocean"
	atlantic.display_name = "Atlantischer Ozean"
	atlantic.length_meters = 4000000
	atlantic.base_cost_multiplier = 3.0
	atlantic.environment = "ocean"
	atlantic.required_tech = "shipbuilding"
	atlantic.modifiers = {"requires_ships": true}
	atlantic.milestone_reward = {"resources": {"gold": 500, "knowledge": 200}}
	regions["atlantic_ocean"] = atlantic
	
	var caribbean = RegionDefinition.new()
	caribbean.id = "caribbean_islands"
	caribbean.display_name = "Karibik"
	caribbean.length_meters = 1000000
	caribbean.environment = "ocean"
	caribbean.required_tech = "shipbuilding"
	caribbean.resource_modifiers = {"gold": 2.0, "food": 1.5}
	regions["caribbean_islands"] = caribbean
	
	var central_am = RegionDefinition.new()
	central_am.id = "central_america"
	central_am.display_name = "Zentralamerika"
	central_am.length_meters = 1500000
	central_am.environment = "jungle"
	central_am.resource_modifiers = {"stone": 1.5, "gold": 1.5}
	regions["central_america"] = central_am
	
	var pacific = RegionDefinition.new()
	pacific.id = "pacific_coast"
	pacific.display_name = "Pazifikküste"
	pacific.length_meters = 2000000
	pacific.environment = "plains"
	pacific.resource_modifiers = {"food": 1.3, "wood": 1.3}
	pacific.milestone_reward = {"prestige": 30}
	regions["pacific_coast"] = pacific
	
	# SOUTHERN ROUTE REGIONS (reuse some)
	var kalahari = RegionDefinition.new()
	kalahari.id = "kalahari"
	kalahari.display_name = "Kalahari"
	kalahari.length_meters = 2000000
	kalahari.base_cost_multiplier = 1.5
	kalahari.environment = "desert"
	kalahari.resource_modifiers = {"stone": 1.0, "food": 0.3}
	regions["kalahari"] = kalahari
	
	var antarctic = RegionDefinition.new()
	antarctic.id = "antarctic_coast"
	antarctic.display_name = "Antarktis-Küste"
	antarctic.length_meters = 3000000
	antarctic.base_cost_multiplier = 2.5
	antarctic.environment = "tundra"
	antarctic.required_tech = "polar_exploration"
	antarctic.modifiers = {"extreme_cold": true, "heating_required": true}
	antarctic.resource_modifiers = {"stone": 1.5}
	antarctic.milestone_reward = {"resources": {"knowledge": 500, "prestige": 20}}
	regions["antarctic_coast"] = antarctic
	
	var southern_ocean = RegionDefinition.new()
	southern_ocean.id = "southern_ocean"
	southern_ocean.display_name = "Südlicher Ozean"
	southern_ocean.length_meters = 4000000
	southern_ocean.base_cost_multiplier = 4.0
	southern_ocean.environment = "ocean"
	southern_ocean.required_tech = "polar_exploration"
	southern_ocean.modifiers = {"stormy_seas": true}
	regions["southern_ocean"] = southern_ocean
	
	var nz = RegionDefinition.new()
	nz.id = "new_zealand"
	nz.display_name = "Neuseeland"
	nz.length_meters = 1000000
	nz.environment = "mountain"
	nz.resource_modifiers = {"stone": 2.0, "food": 1.5}
	regions["new_zealand"] = nz
	
	var pacific_islands = RegionDefinition.new()
	pacific_islands.id = "pacific_islands"
	pacific_islands.display_name = "Pazifikinseln"
	pacific_islands.length_meters = 1500000
	pacific_islands.environment = "ocean"
	pacific_islands.required_tech = "shipbuilding"
	pacific_islands.resource_modifiers = {"gold": 1.5, "food": 1.0}
	regions["pacific_islands"] = pacific_islands
	
	var sa_coast = RegionDefinition.new()
	sa_coast.id = "south_america_coast"
	sa_coast.display_name = "Südamerikanische Küste"
	sa_coast.length_meters = 3000000
	sa_coast.environment = "jungle"
	sa_coast.resource_modifiers = {"wood": 2.0, "gold": 1.2}
	sa_coast.milestone_reward = {"prestige": 50}
	regions["south_america_coast"] = sa_coast

func initialize() -> void:
	current_region_index = 0
	current_route_id = ""
	unlocked_routes = ["northern_route", "central_route", "southern_route"]
	completed_regions.clear()
	current_branch_path.clear()
	
	# Start with first region of first route (will be set by select_route)
	if routes.has("northern_route"):
		var route = routes["northern_route"]
		if route.regions.size() > 0:
			current_route_id = "northern_route"
			current_region_index = 0

func select_route(route_id: String) -> bool:
	if not routes.has(route_id):
		return false
	if not unlocked_routes.has(route_id):
		return false
	
	current_route_id = route_id
	current_region_index = 0
	current_branch_path.clear()
	
	# Update wall manager
	game_state.wall.current_region_id = get_current_region_id()
	game_state.wall.current_region_meters = 0.0
	
	return true

func get_current_region_id() -> String:
	if current_route_id == "": return ""
	var route = routes.get(current_route_id)
	if not route: return ""
	if current_region_index >= route.regions.size(): return ""
	return route.regions[current_region_index]

func get_current_region() -> RegionDefinition:
	var id = get_current_region_id()
	return regions.get(id)

func advance_region() -> bool:
	if current_route_id == "": return false
	var route = routes.get(current_route_id)
	if not route: return false
	
	var completed_id = get_current_region_id()
	if completed_id != "":
		completed_regions.append(completed_id)
	
	current_region_index += 1
	
	# Check for branching
	if current_region_index < route.regions.size():
		var next_region = route.regions[current_region_index]
		var region_def = regions.get(next_region)
		if region_def and region_def.branching:
			# Handle branch - for now auto-pick first
			# In reality, UI would prompt player
			var choices = region_def.get_branch_choices()
			if choices.size() > 0:
				_select_branch(choices[0].choice_id)
	
	return current_region_index < route.regions.size()

func _select_branch(choice_id: String) -> void:
	var region_def = regions.get(get_current_region_id())
	if not region_def: return
	
	var branch = region_def.branching.get(choice_id)
	if not branch: return
	
	current_branch_path.append(choice_id)
	
	# Modify route dynamically
	var route = routes[current_route_id]
	# Insert branch regions
	if branch.has("next_regions"):
		var insert_at = current_region_index
		for reg in branch["next_regions"]:
			route.regions.insert(insert_at, reg)
			insert_at += 1
	
	# Apply cost/length modifiers
	if branch.has("cost_mod"):
		route.total_length = int(route.total_length * branch["cost_mod"])
	if branch.has("length_mod"):
		route.total_length = int(route.total_length * branch["length_mod"])

func select_branch(choice_id: String) -> bool:
	var region_def = regions.get(get_current_region_id())
	if not region_def: return false
	if not region_def.branching.has(choice_id): return false
	
	_select_branch(choice_id)
	return true

func get_total_wall_length() -> int:
	if current_route_id == "": return game_state.config.earth_circumference_meters
	var route = routes.get(current_route_id)
	if not route: return game_state.config.earth_circumference_meters
	return route.total_length

func get_region(region_id: String) -> RegionDefinition:
	return regions.get(region_id)

func get_route(route_id: String) -> RouteDefinition:
	return routes.get(route_id)

func get_route_progress() -> float:
	if current_route_id == "": return 0.0
	var route = routes.get(current_route_id)
	if not route: return 0.0
	
	var completed_meters = 0
	for i in range(current_region_index):
		if i < route.regions.size():
			var reg = regions.get(route.regions[i])
			if reg: completed_meters += reg.length_meters
	
	completed_meters += game_state.wall.current_region_meters
	
	if route.total_length <= 0: return 0.0
	return (completed_meters / route.total_length) * 100.0

func unlock_route(route_id: String) -> void:
	if not unlocked_routes.has(route_id) and routes.has(route_id):
		unlocked_routes.append(route_id)

func serialize() -> Dictionary:
	return {
		"current_route_id": current_route_id,
		"current_region_index": current_region_index,
		"unlocked_routes": unlocked_routes,
		"completed_regions": completed_regions,
		"current_branch_path": current_branch_path
	}

func deserialize(data: Dictionary) -> void:
	current_route_id = data.get("current_route_id", "")
	current_region_index = data.get("current_region_index", 0)
	unlocked_routes = data.get("unlocked_routes", ["northern_route", "central_route", "southern_route"])
	completed_regions = data.get("completed_regions", [])
	current_branch_path = data.get("current_branch_path", [])