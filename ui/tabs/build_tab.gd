extends ScrollContainer
class_name BuildTab

@onready var buildings_list = %BuildingsList
@onready var categories_tab_bar = %CategoriesTabBar
@onready var btn_x1 = %BtnX1
@onready var btn_x10 = %BtnX10
@onready var btn_x100 = %BtnX100
@onready var btn_max = %BtnMax
@onready var tooltip = %Tooltip

var game_state: GameState
var current_category: int = 0
var building_entries: Dictionary = {}  # building_id -> BuildingEntry
var buy_multiplier: int = 1

const CATEGORIES = ["production", "housing", "utility", "special"]
const CATEGORY_NAMES = ["Produktion", "Wohnen", "Nutzung", "Spezial"]

func _ready() -> void:
	btn_x1.pressed.connect(_on_buy_mode_changed.bind(1))
	btn_x10.pressed.connect(_on_buy_mode_changed.bind(10))
	btn_x100.pressed.connect(_on_buy_mode_changed.bind(100))
	btn_max.pressed.connect(_on_buy_mode_changed.bind(-1))
	categories_tab_bar.tab_changed.connect(_on_category_changed)
	
	# Set initial buy mode
	_update_buy_buttons()

func initialize(gs: GameState) -> void:
	game_state = gs
	_create_building_entries()
	_on_category_changed(0)

func _create_building_entries() -> void:
	# Clear existing
	for child in buildings_list.get_children():
		child.queue_free()
	building_entries.clear()
	
	# Create entries for each building definition
	for building_id in game_state.buildings.definitions:
		var def = game_state.buildings.definitions[building_id]
		if def.category != CATEGORIES[current_category]:
			continue
		
		var entry = BuildingEntry.new()
		entry.initialize(game_state, def, self)
		buildings_list.add_child(entry)
		building_entries[building_id] = entry

func _on_category_changed(tab_idx: int) -> void:
	current_category = tab_idx
	_create_building_entries()

func _on_buy_mode_changed(mult: int) -> void:
	buy_multiplier = mult
	_update_buy_buttons()
	
	# Notify parent
	if get_parent().has_method("get_buy_multiplier"):
		pass  # Parent reads via get_buy_multiplier()

func _update_buy_buttons() -> void:
	var buttons = {1: btn_x1, 10: btn_x10, 100: btn_x100, -1: btn_max}
	for mult in buttons:
		var btn = buttons[mult]
		if buy_multiplier == mult:
			btn.add_theme_color_override("font_color", Color(0.4, 1, 0.4))
			btn.button_pressed = true
		else:
			btn.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
			btn.button_pressed = false

func update_buy_mode(mult: int) -> void:
	buy_multiplier = mult
	_update_buy_buttons()

func refresh() -> void:
	for entry in building_entries.values():
		entry.update_display()

func update_building(building_id: String, level: int) -> void:
	if building_entries.has(building_id):
		building_entries[building_id].update_display()

func update_worker_slots_display() -> void:
	for entry in building_entries.values():
		entry.update_worker_display()

func on_tab_selected() -> void:
	refresh()

func get_buy_amount() -> int:
	return buy_multiplier