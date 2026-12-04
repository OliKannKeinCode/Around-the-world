extends RefCounted
class_name BuildingDefinition

@export var id: String
@export var display_name: String
@export var description: String = ""
@export var category: String = "production"  # production, housing, utility, special
@export var base_cost: Dictionary = {}  # resource_id -> amount
@export var cost_growth: float = 1.15
@export var cost_growth_curve: Array[float] = []  # Optional custom curve per level
@export var production: Dictionary = {}  # resource_id -> per second per level
@export var consumption: Dictionary = {}  # resource_id -> per second per level
@export var worker_slots: int = 0
@export var preferred_worker_type: String = ""
@export var unlock_requirement: Dictionary = {}  # tech, building_count, etc.
@export var synergies: Array[Dictionary] = []  # {target_id, bonus_type, value}
@export var milestone_bonuses: Dictionary = {}  # count -> {bonus_type, value}
@export var pollution: float = 0.0
@export var quality_bonus: float = 0.0
@export var max_level: int = 0  # 0 = unlimited
@export var icon_path: String = ""
@export var sort_order: int = 0

func _init(p_id: String = "", p_name: String = "", p_category: String = "production"):
	id = p_id
	display_name = p_name
	category = p_category

func get_cost_for_level(level: int, resource_id: String) -> float:
	var base = base_cost.get(resource_id, 0.0)
	if base == 0.0: return 0.0
	return MathUtils.calculate_cost_growth(base, level, cost_growth, cost_growth_curve)

func get_total_cost(current_level: int, amount: int, resource_id: String) -> float:
	var base = base_cost.get(resource_id, 0.0)
	if base == 0.0: return 0.0
	return MathUtils.calculate_total_cost(base, current_level, amount, cost_growth, cost_growth_curve)

func get_production_at_level(level: int, resource_id: String) -> float:
	var base = production.get(resource_id, 0.0)
	if base == 0.0: return 0.0
	var milestone_mult = get_milestone_multiplier(level)
	return base * level * milestone_mult

func get_consumption_at_level(level: int, resource_id: String) -> float:
	var base = consumption.get(resource_id, 0.0)
	if base == 0.0: return 0.0
	var milestone_mult = get_milestone_multiplier(level)
	return base * level * milestone_mult

func get_milestone_multiplier(count: int) -> float:
	var mult = 1.0
	for threshold in milestone_bonuses:
		if count >= int(threshold):
			var bonus = milestone_bonuses[threshold]
			if bonus.get("type") == "production_multiplier":
				mult *= bonus.get("value", 1.0)
	return mult

func get_synergy_bonus(target_building_id: String, bonus_type: String) -> float:
	var total = 0.0
	for synergy in synergies:
		if synergy.get("target_id") == target_building_id and synergy.get("bonus_type") == bonus_type:
			total += synergy.get("value", 0.0)
	return total

func can_afford(resources: Dictionary, current_level: int, amount: int = 1) -> bool:
	for resource_id in base_cost:
		var cost = get_total_cost(current_level, amount, resource_id)
		var available = resources.get(resource_id, 0.0)
		if available < cost:
			return false
	return true

func spend_cost(resources: Dictionary, current_level: int, amount: int = 1) -> void:
	for resource_id in base_cost:
		var cost = get_total_cost(current_level, amount, resource_id)
		resources[resource_id] -= cost