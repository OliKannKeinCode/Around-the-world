extends ScrollContainer
class_name WorkersTab

@onready var workers_list = %WorkersList
@onready var housing_label = %HousingLabel
@onready var food_info = %FoodInfo
@onready var morale_info = %MoraleInfo

var game_state: GameState
var worker_entries: Dictionary = {}

func _ready() -> void:
	pass

func initialize(gs: GameState) -> void:
	game_state = gs
	_create_worker_entries()

func _create_worker_entries() -> void:
	for child in workers_list.get_children():
		child.queue_free()
	worker_entries.clear()
	
	for worker_id in game_state.workers.definitions:
		var def = game_state.workers.definitions[worker_id]
		var entry = WorkerEntry.new()
		entry.initialize(game_state, def, self)
		workers_list.add_child(entry)
		worker_entries[worker_id] = entry

func refresh() -> void:
	for entry in worker_entries.values():
		entry.update_display()
	update_housing_display()

func update_worker(worker_id: String, count: int) -> void:
	if worker_entries.has(worker_id):
		worker_entries[worker_id].update_display()

func update_housing_display() -> void:
	var used = game_state.workers.get_housing_used()
	var cap = game_state.workers.get_housing_capacity()
	housing_label.text = "Wohnraum: %d/%d" % [used, cap]
	
	var food_rate = game_state.resource_rates.get("food", 0)
	var consumption = game_state.workers.get_total_food_consumption()
	food_info.text = "Nahrung/s: %s | Verbrauch: %s" % [MathUtils.format_rate(food_rate), MathUtils.format_rate(consumption)]
	
	var morale = game_state.workers.get_morale()
	morale_info.text = "Moral: %s" % MathUtils.format_percentage(morale, 0)
	
	if morale < 0.5:
		morale_info.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
	elif morale < 0.8:
		morale_info.add_theme_color_override("font_color", Color(1, 0.8, 0.2))
	else:
		morale_info.add_theme_color_override("font_color", Color(0.6, 1, 0.6))

func on_tab_selected() -> void:
	refresh()