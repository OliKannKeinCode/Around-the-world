extends HBoxContainer
class_name RouteEntry

@onready var name_label = %NameLabel
@onready var description_label = %DescriptionLabel
@onready var details_label = %DetailsLabel
@onready var select_button = %SelectButton

var game_state: GameState
var route_def: RouteDefinition
var parent_tab: MapTab

func _ready() -> void:
	select_button.pressed.connect(_on_select_pressed)

func initialize(gs: GameState, def: RouteDefinition, parent: MapTab) -> void:
	game_state = gs
	route_def = def
	parent_tab = parent
	
	name_label.text = def.display_name
	description_label.text = def.description
	details_label.text = "Länge: %s km | Regionen: %d" % [
		MathUtils.format_number(def.total_length / 1000),
		def.regions.size()
	]
	
	var is_current = game_state.world_map.current_route_id == def.id
	select_button.disabled = is_current
	select_button.text = "Aktiv" if is_current else "Wählen"

func _on_select_pressed() -> void:
	game_state.execute_command("select_route", {"route_id": route_def.id})
	select_button.disabled = true
	select_button.text = "Aktiv"
	parent_tab.refresh()