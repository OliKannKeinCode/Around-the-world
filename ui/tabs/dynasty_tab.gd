extends ScrollContainer
class_name DynastyTab

@onready var prestige_label = %PrestigeLabel
@onready var dynasty_label = %DynastyLabel
@onready var planet_label = %PlanetLabel
@onready var dynasty_button = %DynastyButton
@onready var meta_tree_tabs = %MetaTreeTabs
@onready var meta_nodes_list = %MetaNodesList
@onready var planets_section = %PlanetsSection
@onready var planets_list = %PlanetsList

var game_state: GameState
var current_meta_category: int = 0

func _ready() -> void:
	dynasty_button.pressed.connect(_on_dynasty_pressed)
	meta_tree_tabs.tab_changed.connect(_on_meta_category_changed)

func initialize(gs: GameState) -> void:
	game_state = gs

func refresh() -> void:
	prestige_label.text = "Ruhm: %s" % MathUtils.format_number(game_state.resources.get("prestige", 0))
	dynasty_label.text = "Dynastie: %d" % game_state.prestige.dynasty_count
	
	var planet_names = ["Erde", "Mond", "Mars", "Europa", "Titan"]
	planet_label.text = "Planet: %s" % planet_names[game_state.prestige.current_planet]
	
	var can_prestige = game_state.prestige.can_prestige_dynasty()
	dynasty_button.disabled = not can_prestige
	dynasty_button.text = "Neue Dynastie starten" if can_prestige else "Benötigt 50%+ Mauerfortschritt"
	
	_update_meta_nodes()
	_update_planets()

func _update_meta_nodes() -> void:
	for child in meta_nodes_list.get_children():
		child.queue_free()
	
	var category_names = ["starting", "efficiency", "path", "content"]
	var cat = category_names[current_meta_category]
	
	var available = game_state.prestige.get_available_meta_nodes()
	for node_data in available:
		if node_data["category"] != cat:
			continue
		
		var entry = MetaNodeEntry.new()
		entry.initialize(game_state, node_data, self)
		meta_nodes_list.add_child(entry)

func _on_meta_category_changed(tab_idx: int) -> void:
	current_meta_category = tab_idx
	_update_meta_nodes()

func _update_planets() -> void:
	planets_section.visible = game_state.prestige.dynasty_count >= 3
	
	for child in planets_list.get_children():
		child.queue_free()
	
	for planet_id in game_state.prestige.planet_definitions:
		var info = game_state.prestige.get_planet_info(planet_id)
		if not info:
			continue
		
		var entry = PlanetEntry.new()
		entry.initialize(game_state, info, self)
		planets_list.add_child(entry)

func _on_dynasty_pressed() -> void:
	game_state.execute_command("prestige_dynasty", {})
	refresh()

func on_tab_selected() -> void:
	refresh()