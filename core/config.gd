@tool
extends Resource
class_name GameConfig

## Core Timing Targets
@export var target_first_completion_hours: float = 8.0
@export var target_path_variance: float = 0.25
@export var target_random_buyer_multiplier: float = 3.0

## Economy
@export var base_wall_cost_per_meter: Dictionary = {
	"stone": 10.0,
	"mortar": 5.0,
	"wood": 2.0
}
@export var cost_growth_base: float = 1.15
@export var milestone_thresholds: Array[int] = [10, 25, 50, 100, 250, 500, 1000]
@export var milestone_bonus_multiplier: float = 2.0

## Workers
@export var base_food_consumption: float = 0.1
@export var morale_food_threshold: float = 1.0
@export var housing_capacity_per_level: Dictionary = {
	"barracks": 10,
	"guild_hall": 25,
	"dormitory": 50,
	"automated_habitat": 200
}

## Offline Progress
@export var max_offline_hours: float = 8.0
@export var offline_efficiency: float = 0.15

## Events
@export var base_event_chance_per_minute: float = 0.05
@export var event_cooldown_base: float = 300.0

## Prestige
@export var prestige_base_formula: String = "sqrt(wall_meters) * quality * path_multiplier"
@export var dynasty_diminishing_returns: float = 0.95

## Simulation
@export var tick_rate: float = 1.0 / 60.0
@export var background_tick_rate: float = 1.0 / 10.0
@export var max_simulation_speed: float = 1000.0

## Save System
@export var autosave_interval_seconds: float = 60.0
@export var save_version: int = 1

## Number Formatting
@export var compact_threshold: float = 1000.0
@export var scientific_threshold: float = 1e15
@export var default_precision: int = 2

## Wall
@export var earth_circumference_meters: int = 40_000_000
@export var base_decay_rate: float = 0.0001
@export var quality_decay_factor: float = 2.0

## Quality
@export var min_quality: float = 0.5
@export var max_quality: float = 2.0
@export var quality_blend_rate: float = 0.1

## RNG
@export var rng_seed: int = 0  # 0 = random seed

func _validate_property(property_path: String, value: Variant) -> bool:
	if property_path == "cost_growth_base":
		return value > 1.0 and value < 2.0
	if property_path == "offline_efficiency":
		return value >= 0.0 and value <= 1.0
	if property_path == "target_path_variance":
		return value >= 0.0 and value <= 1.0
	return true