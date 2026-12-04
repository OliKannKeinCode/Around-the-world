extends RefCounted
class_name WorkerDefinition

@export var id: String
@export var display_name: String
@export var description: String = ""
@export var base_cost: Dictionary = {}
@export var cost_growth: float = 1.2
@export var efficiency: float = 1.0
@export var specialization: String = "general"  # general, mason, carpenter, engineer, scientist, operator
@export var neighbor_bonus: float = 0.0  # Per adjacent same-type worker
@export var food_consumption: float = 1.0  # Per second
@export var housing_requirement: String = ""  # Building ID
@export var unlock_tech: String = ""
@export var max_count: int = 0  # 0 = unlimited
@export var active_ability: Dictionary = {}  # {cooldown, effect, resource_cost}
@export var icon_path: String = ""
@export var sort_order: int = 0

func _init(p_id: String = "", p_name: String = "", p_specialization: String = "general"):
	id = p_id
	display_name = p_name
	specialization = p_specialization

func get_cost_for_count(count: int, resource_id: String) -> float:
	var base = base_cost.get(resource_id, 0.0)
	if base == 0.0: return 0.0
	return MathUtils.calculate_cost_growth(base, count, cost_growth, [])

func get_total_cost(current_count: int, amount: int, resource_id: String) -> float:
	var base = base_cost.get(resource_id, 0.0)
	if base == 0.0: return 0.0
	return MathUtils.calculate_total_cost(base, current_count, amount, cost_growth, [])

func get_efficiency_with_neighbors(base_efficiency: float, neighbor_count: int) -> float:
	return base_efficiency * (1.0 + neighbor_bonus * neighbor_count)

func matches_specialization(building_type: String) -> bool:
	if specialization == "general": return true
	match building_type:
		"quarry", "lime_kiln": return specialization == "mason"
		"sawmill": return specialization == "carpenter"
		"research_tower": return specialization == "scientist"
		"factory", "power_plant", "automated_habitat": return specialization == "operator"
		"workshop": return specialization == "engineer"
	return false

func get_specialization_bonus(building_type: String) -> float:
	if matches_specialization(building_type):
		return 1.5  # 50% bonus for correct specialization
	return 1.0

func can_afford(resources: Dictionary, current_count: int, amount: int = 1) -> bool:
	for resource_id in base_cost:
		var cost = get_total_cost(current_count, amount, resource_id)
		var available = resources.get(resource_id, 0.0)
		if available < cost:
			return false
	return true

func spend_cost(resources: Dictionary, current_count: int, amount: int = 1) -> void:
	for resource_id in base_cost:
		var cost = get_total_cost(current_count, amount, resource_id)
		resources[resource_id] -= cost