extends RefCounted
class_name RegionDefinition

@export var id: String
@export var display_name: String
@export var description: String = ""
@export var length_meters: int = 1000000
@export var base_cost_multiplier: float = 1.0
@export var resource_modifiers: Dictionary = {}  # resource_id -> multiplier
@export var required_tech: String = ""
@export var environment: String = "plains"  # plains, mountain, desert, tundra, jungle, ocean
@export var modifiers: Dictionary = {}  # Special effects
@export var branching: Dictionary = {}  # {choice_id: {next_region, cost_mod, length_mod, description}}
@export var milestone_reward: Dictionary = {}
@export var event_weight: float = 1.0
@export var sort_order: int = 0

func _init(p_id: String = "", p_name: String = "", p_length: int = 1000000, p_env: String = "plains"):
	id = p_id
	display_name = p_name
	length_meters = p_length
	environment = p_env

func get_effective_cost_multiplier() -> float:
	return base_cost_multiplier * modifiers.get("cost_multiplier", 1.0)

func get_resource_modifier(resource_id: String) -> float:
	return resource_modifiers.get(resource_id, 1.0)

func get_harshness() -> float:
	# Returns decay multiplier for this environment
	match environment:
		"mountain": return 1.5
		"desert": return 2.0
		"tundra": return 1.8
		"jungle": return 1.6
		"ocean": return 2.5
		"plains": return 1.0
	return 1.0

func get_branch_choices() -> Array[Dictionary]:
	var choices = []
	for choice_id in branching:
		var branch = branching[choice_id]
		branch.choice_id = choice_id
		choices.append(branch)
	return choices

class_name RouteDefinition

@export var id: String
@export var display_name: String
@export var description: String = ""
@export var regions: Array[String] = []  # Ordered region IDs
@export var total_length: int = 0
@export var unlock_tech: String = ""
@export var starting_resources: Dictionary = {}
@export var special_mechanic: String = ""

func _init(p_id: String = "", p_name: String = "", p_regions: Array[String] = []):
	id = p_id
	display_name = p_name
	regions = p_regions