extends RefCounted
class_name EventDefinition

@export var id: String
@export var display_name: String
@export var description: String = ""
@export var weight: float = 1.0
@export var conditions: Dictionary = {}  # Requires region, tech, resources, etc.
@export var cooldown: float = 300.0
@export var options: Array[Dictionary] = []  # EventOption dictionaries
@export var category: String = "random"  # random, region, path, crisis, opportunity
@export var min_wall_percent: float = 0.0
@export var max_wall_percent: float = 100.0

func _init(p_id: String = "", p_name: String = "", p_category: String = "random"):
	id = p_id
	display_name = p_name
	category = p_category

func can_trigger(game_state) -> bool:
	# Check wall progress
	var wall_pct = game_state.get_wall_percentage()
	if wall_pct < min_wall_percent or wall_pct > max_wall_percent:
		return false
	
	# Check region
	if conditions.has("region"):
		if game_state.world_map.current_region != conditions["region"]:
			return false
	
	# Check technology
	if conditions.has("requires_tech"):
		for tech in conditions["requires_tech"]:
			if not game_state.technology.has_researched(tech):
				return false
	
	# Check resources
	if conditions.has("requires_resources"):
		for res_id in conditions["requires_resources"]:
			if game_state.resources.get(res_id, 0) < conditions["requires_resources"][res_id]:
				return false
	
	# Check path
	if conditions.has("path"):
		if game_state.technology.committed_path != conditions["path"]:
			return false
	
	# Check cooldown
	var last_triggered = game_state.events.last_triggered.get(id, 0)
	if game_state.game_time - last_triggered < cooldown:
		return false
	
	return true

func get_available_options(game_state) -> Array[Dictionary]:
	var available = []
	for option in options:
		if _check_option_requirements(option, game_state):
			available.append(option)
	return available

func _check_option_requirements(option: Dictionary, game_state) -> bool:
	if not option.has("requirements"): return true
	var reqs = option["requirements"]
	for res_id in reqs:
		if game_state.resources.get(res_id, 0) < reqs[res_id]:
			return false
	if reqs.has("tech"):
		for tech in reqs["tech"]:
			if not game_state.technology.has_researched(tech):
				return false
	return true

class_name EventOption

@export var text: String
@export var requirements: Dictionary = {}
@export var effects: Array[Dictionary] = []  # EventEffect dictionaries
@export var flavor_text: String = ""

class_name EventEffect

@export var type: String  # "resource", "building", "worker", "tech", "modifier", "wall", "quality", "morale", "event"
@export var target: String  # resource_id, building_id, etc.
@export var value: float = 0.0
@export var duration: float = 0.0  # 0 = permanent
@export var chance: float = 1.0  # Probability of effect occurring

func apply(game_state, rng) -> void:
	if rng.randi() / float(RAND_MAX) > chance:
		return
	
	match type:
		"resource":
			game_state.resources[target] = MathUtils.safe_add(game_state.resources.get(target, 0), value)
		"building_level":
			game_state.buildings.add_level(target, int(value))
		"worker_count":
			game_state.workers.add_count(target, int(value))
		"tech":
			game_state.technology.force_research(target)
		"modifier":
			game_state.modifiers.add_temporary_modifier(target, value, duration)
		"wall":
			game_state.wall.build_meters(value)
		"quality":
			game_state.wall.adjust_quality(value)
		"morale":
			game_state.workers.adjust_morale(value)
		"event":
			game_state.events.trigger_event(target)