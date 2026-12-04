extends RefCounted
class_name AchievementDefinition

@export var id: String
@export var display_name: String
@export var description: String = ""
@export var category: String = "progress"  # progress, strategy, hidden, fun
@export var condition: Dictionary = {}  # Evaluated each tick
@export var reward: Dictionary = {}  # prestige, permanent_bonus, cosmetic
@export var hidden: bool = false
@export var points: int = 10
@export var icon_path: String = ""

func _init(p_id: String = "", p_name: String = "", p_category: String = "progress"):
	id = p_id
	display_name = p_name
	category = p_category

func check_condition(game_state) -> bool:
	if not condition: return false
	
	var cond_type = condition.get("type", "")
	match cond_type:
		"wall_percentage":
			return game_state.get_wall_percentage() >= condition.get("value", 0)
		"resource_total":
			return game_state.statistics.total_resources_gained.get(condition.get("resource"), 0) >= condition.get("value", 0)
		"building_count":
			return game_state.buildings.get_total_count(condition.get("building")) >= condition.get("value", 0)
		"worker_count":
			return game_state.workers.get_total_count(condition.get("worker")) >= condition.get("value", 0)
		"tech_researched":
			return game_state.technology.has_researched(condition.get("tech"))
		"dynasty_count":
			return game_state.prestige.dynasty_count >= condition.get("value", 0)
		"planet_reached":
			return game_state.prestige.current_planet == condition.get("planet")
		"event_triggered":
			return game_state.statistics.events_triggered.has(condition.get("event"))
		"click_count":
			return game_state.statistics.total_clicks >= condition.get("value", 0)
		"playtime":
			return game_state.game_time >= condition.get("value", 0)
		"quality_average":
			return game_state.wall.get_average_quality() >= condition.get("value", 0)
		"path_completed":
			return game_state.technology.completed_path == condition.get("path")
		"custom":
			if condition.has("script"):
				return call(condition["script"], game_state)
	return false

func get_reward_description() -> String:
	var desc = ""
	if reward.has("prestige"):
		desc += "+%s Ruhm\n" % reward["prestige"]
	if reward.has("permanent_bonus"):
		for bonus in reward["permanent_bonus"]:
			desc += "Permanent: %s\n" % bonus
	if reward.has("cosmetic"):
		desc += "Kosmetik: %s\n" % reward["cosmetic"]
	return desc.trim_suffix("\n")