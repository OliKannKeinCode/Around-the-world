extends RefCounted
class_name WallManager

var game_state: GameState

var total_meters_built: float = 0.0
var current_region_meters: float = 0.0
var current_region_id: String = ""
var wall_quality: float = 1.0  # 0.5 - 2.0
var region_qualities: Dictionary = {}  # region_id -> quality
var auto_build_enabled: bool = false
var auto_build_target_quality: float = 1.0
var total_decayed: float = 0.0
var maintenance_cost_per_meter: Dictionary = {}

func initialize() -> void:
	total_meters_built = 0.0
	current_region_meters = 0.0
	current_region_id = game_state.world_map.get_starting_region()
	wall_quality = 1.0
	region_qualities.clear()
	auto_build_enabled = false
	auto_build_target_quality = 1.0
	total_decayed = 0.0
	_init_maintenance_costs()

func _init_maintenance_costs() -> void:
	maintenance_cost_per_meter = {
		"stone": 0.01,
		"mortar": 0.005,
		"wood": 0.002
	}

func build_manual(meters: float) -> bool:
	if meters <= 0: return false
	
	var region = game_state.world_map.get_current_region()
	if not region: return false
	
	var remaining = region.length_meters - current_region_meters
	if meters > remaining:
		meters = remaining
	if meters <= 0: return false
	
	# Calculate cost based on region, quality target
	var costs = _calculate_wall_cost(meters, region, auto_build_target_quality)
	
	if not game_state.can_afford(costs):
		return false
	
	game_state.spend_resources(costs)
	
	# Build
	current_region_meters += meters
	total_meters_built += meters
	
	# Blend quality
	wall_quality = MathUtils.lerp(wall_quality, auto_build_target_quality, game_state.config.quality_blend_rate)
	
	# Record quality for this region
	if not region_qualities.has(current_region_id):
		region_qualities[current_region_id] = wall_quality
	else:
		region_qualities[current_region_id] = MathUtils.lerp(region_qualities[current_region_id], wall_quality, 0.5)
	
	game_state.emit_signal("wall_progress_changed", total_meters_built, game_state.get_wall_percentage())
	game_state.statistics.wall_meters_built += meters
	game_state.statistics.resources_spent_on_wall = _add_dicts(game_state.statistics.resources_spent_on_wall, costs)
	
	# Check region completion
	if current_region_meters >= region.length_meters:
		_complete_region()
	
	return true

func _calculate_wall_cost(meters: float, region: RegionDefinition, quality: float) -> Dictionary:
	var base_costs = game_state.config.base_wall_cost_per_meter.duplicate()
	
	# Apply region cost multiplier
	var region_mult = region.get_effective_cost_multiplier()
	
	# Apply quality multiplier (higher quality = more materials)
	var quality_mult = quality  # Linear for now
	
	var costs = {}
	for res_id in base_costs:
		costs[res_id] = base_costs[res_id] * meters * region_mult * quality_mult
	
	return costs

func _complete_region() -> void:
	var region = game_state.world_map.get_current_region()
	if not region: return
	
	# Finalize region quality
	region_qualities[current_region_id] = wall_quality
	
	# Grant milestone reward
	if region.milestone_reward:
		_grant_reward(region.milestone_reward)
	
	# Move to next region
	game_state.world_map.advance_region()
	current_region_id = game_state.world_map.get_current_region_id()
	current_region_meters = 0.0
	
	game_state.emit_signal("region_completed", region.id)
	game_state.statistics.regions_completed.append(region.id)

func _grant_reward(reward: Dictionary) -> void:
	if reward.has("resources"):
		game_state.gain_resources(reward["resources"])
	if reward.has("prestige"):
		game_state.resources["prestige"] = MathUtils.safe_add(game_state.resources.get("prestige", 0), reward["prestige"])
		game_state.emit_signal("resource_changed", "prestige", 0, game_state.resources["prestige"])
	if reward.has("tech"):
		game_state.technology.force_research(reward["tech"])
	if reward.has("building"):
		game_state.buildings.unlock_building(reward["building"])

func process_auto_build(dt: float) -> void:
	if not auto_build_enabled: return
	
	# Auto-build uses a portion of production
	var build_rate = _calculate_auto_build_rate()
	if build_rate <= 0: return
	
	var meters = build_rate * dt
	build_manual(meters)

func _calculate_auto_build_rate() -> float:
	# Based on production of wall materials
	var stone_rate = game_state.resource_rates.get("stone", 0)
	var mortar_rate = game_state.resource_rates.get("mortar", 0)
	var wood_rate = game_state.resource_rates.get("wood", 0)
	
	# Need all three, limited by bottleneck
	var base_costs = game_state.config.base_wall_cost_per_meter
	var region = game_state.world_map.get_current_region()
	if not region: return 0.0
	var region_mult = region.get_effective_cost_multiplier()
	var quality_mult = auto_build_target_quality
	
	var max_by_stone = stone_rate / (base_costs["stone"] * region_mult * quality_mult)
	var max_by_mortar = mortar_rate / (base_costs["mortar"] * region_mult * quality_mult)
	var max_by_wood = wood_rate / (base_costs["wood"] * region_mult * quality_mult)
	
	return min(max_by_stone, max_by_mortar, max_by_wood)

func process_decay(dt: float) -> void:
	# Decay affects completed regions based on quality and environment
	for region_id in region_qualities:
		var region = game_state.world_map.get_region(region_id)
		if not region: continue
		
		var quality = region_qualities[region_id]
		var harshness = region.get_harshness()
		
		var decay_rate = game_state.config.base_decay_rate * harshness * (game_state.config.quality_decay_factor - quality)
		decay_rate = max(0.0, decay_rate)  # No negative decay
		
		var meters_lost = region.length_meters * decay_rate * dt
		if meters_lost > 0:
			total_decayed += meters_lost
			# Reduce total (but not below 0)
			total_meters_built = max(0.0, total_meters_built - meters_lost)
			game_state.statistics.wall_meters_lost_to_decay += meters_lost
	
	# Current region also decays if not being built
	if current_region_meters > 0:
		var region = game_state.world_map.get_current_region()
		if region:
			var harshness = region.get_harshness()
			var decay_rate = game_state.config.base_decay_rate * harshness * (game_state.config.quality_decay_factor - wall_quality)
			decay_rate = max(0.0, decay_rate)
			var meters_lost = current_region_meters * decay_rate * dt
			if meters_lost > 0:
				current_region_meters = max(0.0, current_region_meters - meters_lost)
				total_decayed += meters_lost
				game_state.statistics.wall_meters_lost_to_decay += meters_lost

func repair_wall(meters: float) -> bool:
	# Repair uses maintenance resources
	var costs = {}
	for res_id in maintenance_cost_per_meter:
		costs[res_id] = maintenance_cost_per_meter[res_id] * meters
	
	if not game_state.can_afford(costs):
		return false
	
	game_state.spend_resources(costs)
	total_meters_built = MathUtils.safe_add(total_meters_built, meters)
	total_decayed = MathUtils.safe_sub(total_decayed, meters)
	game_state.statistics.wall_meters_repaired += meters
	return true

func set_auto_build(enabled: bool, target_quality: float = 1.0) -> void:
	auto_build_enabled = enabled
	auto_build_target_quality = clamp(target_quality, game_state.config.min_quality, game_state.config.max_quality)

func get_average_quality() -> float:
	if region_qualities.is_empty():
		return wall_quality
	var sum = 0.0
	for q in region_qualities.values():
		sum += q
	return sum / region_qualities.size()

func get_region_quality(region_id: String) -> float:
	return region_qualities.get(region_id, 1.0)

func get_completion_percentage() -> float:
	var target = game_state.world_map.get_total_wall_length()
	if target <= 0: return 0.0
	return (total_meters_built / target) * 100.0

func _add_dicts(a: Dictionary, b: Dictionary) -> Dictionary:
	var result = a.duplicate()
	for key in b:
		result[key] = result.get(key, 0) + b[key]
	return result

func serialize() -> Dictionary:
	return {
		"total_meters_built": total_meters_built,
		"current_region_meters": current_region_meters,
		"current_region_id": current_region_id,
		"wall_quality": wall_quality,
		"region_qualities": region_qualities,
		"auto_build_enabled": auto_build_enabled,
		"auto_build_target_quality": auto_build_target_quality,
		"total_decayed": total_decayed
	}

func deserialize(data: Dictionary) -> void:
	total_meters_built = data.get("total_meters_built", 0.0)
	current_region_meters = data.get("current_region_meters", 0.0)
	current_region_id = data.get("current_region_id", "")
	wall_quality = data.get("wall_quality", 1.0)
	region_qualities = data.get("region_qualities", {})
	auto_build_enabled = data.get("auto_build_enabled", false)
	auto_build_target_quality = data.get("auto_build_target_quality", 1.0)
	total_decayed = data.get("total_decayed", 0.0)