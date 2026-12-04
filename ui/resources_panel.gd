extends VBoxContainer
class_name ResourcesPanel

@onready var resource_container = %ResourceContainer
@onready var rates_container = %RatesContainer
@onready var worker_food_info = %WorkerFoodInfo

var game_state: GameState
var resource_displays: Dictionary = {}  # resource_id -> ResourceDisplay
var rate_displays: Dictionary = {}

func _ready() -> void:
	game_state = GameState
	_initialize_displays()

func _initialize_displays() -> void:
	var resource_ids = ["stone", "wood", "mortar", "food", "gold", "knowledge", "prestige"]
	
	for res_id in resource_ids:
		# Main display
		var display = resource_container.get_node(res_id.capitalize() + "Display")
		if display:
			display.set_game_state(game_state)
			display.set_resource_id(res_id)
			resource_displays[res_id] = display
		
		# Rate display
		var rate_display = rates_container.get_node(res_id.capitalize() + "Rate")
		if rate_display:
			rate_display.set_game_state(game_state)
			rate_display.set_resource_id(res_id)
			rate_display.show_rate = true
			rate_displays[res_id] = rate_display

func refresh() -> void:
	for res_id in resource_displays:
		var value = game_state.resources.get(res_id, 0)
		resource_displays[res_id].update_value(value)
	
	for res_id in rate_displays:
		var rate = game_state.resource_rates.get(res_id, 0)
		rate_displays[res_id].update_rate(rate)
	
	update_worker_food_display()

func update_rates() -> void:
	for res_id in rate_displays:
		var rate = game_state.resource_rates.get(res_id, 0)
		rate_displays[res_id].update_rate(rate)

func update_resource(resource_id: String, value: float) -> void:
	if resource_displays.has(resource_id):
		resource_displays[resource_id].update_value(value)
	if rate_displays.has(resource_id):
		var rate = game_state.resource_rates.get(resource_id, 0)
		rate_displays[resource_id].update_rate(rate)

func update_worker_food_display() -> void:
	if not worker_food_info: return
	
	var total_workers = 0
	for count in game_state.workers.worker_counts.values():
		total_workers += count
	
	var food_rate = game_state.resource_rates.get("food", 0)
	var housing_used = game_state.workers.get_housing_used()
	var housing_cap = game_state.workers.get_housing_capacity()
	
	worker_food_info.text = "Arbeiter: %d | Nahrung/s: %s | Wohnraum: %d/%d" % [
		total_workers,
		MathUtils.format_rate(food_rate),
		housing_used,
		housing_cap
	]
	
	# Color code housing
	if housing_used >= housing_cap:
		worker_food_info.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
	elif housing_used >= housing_cap * 0.8:
		worker_food_info.add_theme_color_override("font_color", Color(1, 0.8, 0.4))
	else:
		worker_food_info.add_theme_color_override("font_color", Color(0.6, 1, 0.6))