extends RefCounted
class_name PrestigeDefinition

@export var id: String
@export var display_name: String
@export var description: String = ""
@export var type: String = "dynasty"  # dynasty, planet
@export var cost_formula: String = ""
@export var currency_id: String = "prestige"
@export var unlocks: Dictionary = {}
@export var modifiers: Dictionary = {}

func _init(p_id: String = "", p_name: String = "", p_type: String = "dynasty"):
	id = p_id
	display_name = p_name
	type = p_type

class_name DynastyMetaNode

@export var id: String
@export var display_name: String
@export var description: String = ""
@export var cost_prestige: float = 10.0
@export var prerequisites: Array[String] = []
@export var excludes: Array[String] = []
@export var max_level: int = 1
@export var effects: Dictionary = {}  # Applied per level
@export var category: String = "starting"  # starting, efficiency, path, content
@export var icon_path: String = ""

func can_purchase(meta_state) -> bool:
	for prereq in prerequisites:
		if meta_state.get_node_level(prereq) == 0:
			return false
	for excluded in excludes:
		if meta_state.get_node_level(excluded) > 0:
			return false
	if meta_state.get_node_level(id) >= max_level:
		return false
	if meta_state.prestige_currency < cost_prestige * (1.5 ** meta_state.get_node_level(id)):
		return false
	return true

func get_cost_for_level(level: int) -> float:
	return cost_prestige * pow(1.5, level)

class_name PlanetDefinition

@export var id: String
@export var display_name: String
@export var description: String = ""
@export var circumference_meters: int = 40000000
@export var gravity: float = 1.0
@export var atmosphere: String = "earth_like"  # none, thin, earth_like, thick, toxic
@export var new_resources: Array[String] = []
@export var new_buildings: Array[String] = []
@export var new_workers: Array[String] = []
@export var new_techs: Array[String] = []
@export var mechanics: Dictionary = {}  # Special mechanics
@export var unlock_requirement: Dictionary = {}  # dynasties, achievements, etc.
@export var environment_modifiers: Dictionary = {}

func _init(p_id: String = "", p_name: String = "", p_circumference: int = 40000000):
	id = p_id
	display_name = p_name
	circumference_meters = p_circumference

func get_build_cost_multiplier() -> float:
	# Gravity affects construction cost
	return 1.0 / gravity

func get_resource_production_modifier(resource_id: String) -> float:
	return environment_modifiers.get(resource_id, 1.0)

func get_decay_multiplier() -> float:
	match atmosphere:
		"none": return 0.5  # No weathering
		"thin": return 0.8
		"earth_like": return 1.0
		"thick": return 1.3
		"toxic": return 2.0
	return 1.0