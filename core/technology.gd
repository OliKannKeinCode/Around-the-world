extends RefCounted
class_name TechnologyDefinition

@export var id: String
@export var display_name: String
@export var description: String = ""
@export var category: String = "craft"  # craft, industry, trade, tech, hybrid
@export var path: String = ""  # craft, industry, trade, tech
@export var cost_knowledge: float = 100.0
@export var prerequisites: Array[String] = []
@export var excludes: Array[String] = []  # Mutually exclusive tech IDs
@export var unlocks: Dictionary = {}  # buildings, workers, bonuses, routes
@export var modifiers: Dictionary = {}  # Global multipliers
@export var tier: int = 1
@export var is_path_choice: bool = false
@export var path_commitment: String = ""  # Locks into path if chosen
@export var icon_path: String = ""
@export var sort_order: int = 0

func _init(p_id: String = "", p_name: String = "", p_path: String = "", p_tier: int = 1):
	id = p_id
	display_name = p_name
	path = p_path
	tier = p_tier

func can_research(game_state) -> bool:
	# Check prerequisites
	for prereq in prerequisites:
		if not game_state.technology.has_researched(prereq):
			return false
	
	# Check exclusivity
	for excluded in excludes:
		if game_state.technology.has_researched(excluded):
			return false
	
	# Check path commitment
	if path_commitment != "" and game_state.technology.committed_path != "":
		if game_state.technology.committed_path != path_commitment:
			# Allow if it's a hybrid tech
			if not is_hybrid_compatible(game_state.technology.committed_path):
				return false
	
	# Check knowledge cost
	if game_state.resources.get("knowledge", 0) < cost_knowledge:
		return false
	
	return true

func is_hybrid_compatible(other_path: String) -> bool:
	# Hybrid techs can combine with specific paths
	var hybrid_compat = {
		"industrial_craftsmanship": ["craft", "industry"],
		"tech_enhanced_trade": ["trade", "tech"],
		"sustainable_industry": ["industry", "craft"],
		"automated_artisans": ["craft", "tech"],
		"merchant_guilds": ["trade", "craft"],
	}
	if hybrid_compat.has(id):
		return other_path in hybrid_compat[id]
	return false

func apply_effects(game_state) -> void:
	# Unlock buildings
	if unlocks.has("buildings"):
		for b_id in unlocks["buildings"]:
			game_state.buildings.unlock_building(b_id)
	
	# Unlock workers
	if unlocks.has("workers"):
		for w_id in unlocks["workers"]:
			game_state.workers.unlock_worker(w_id)
	
	# Apply global modifiers
	if unlocks.has("modifiers"):
		for mod_id in unlocks["modifiers"]:
			game_state.modifiers.add_modifier(mod_id, unlocks["modifiers"][mod_id])
	
	# Unlock routes
	if unlocks.has("routes"):
		for r_id in unlocks["routes"]:
			game_state.world_map.unlock_route(r_id)
	
	# Set path commitment
	if path_commitment != "":
		game_state.technology.commit_to_path(path_commitment)

func get_description_with_effects() -> String:
	var desc = description + "\n\n"
	if unlocks.has("buildings"):
		desc += "Schaltet Gebäude frei: " + unlocks["buildings"].join(", ") + "\n"
	if unlocks.has("workers"):
		desc += "Schaltet Arbeiter frei: " + unlocks["workers"].join(", ") + "\n"
	if unlocks.has("modifiers"):
		for mod in unlocks["modifiers"]:
			desc += "Modifier: " + mod + " = " + str(unlocks["modifiers"][mod]) + "\n"
	if excludes.size() > 0:
		desc += "\nSchließt aus: " + excludes.join(", ")
	if path_commitment != "":
		desc += "\nBindet an Pfad: " + path_commitment
	return desc