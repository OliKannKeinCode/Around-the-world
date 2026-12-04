extends HBoxContainer
class_name PlanetEntry

@onready var name_label = %NameLabel
@onready var details_label = %DetailsLabel
@onready var status_label = %StatusLabel
@onready var travel_button = %TravelButton

var game_state: GameState
var planet_info: Dictionary
var parent_tab: DynastyTab

func _ready() -> void:
	travel_button.pressed.connect(_on_travel_pressed)

func initialize(gs: GameState, info: Dictionary, parent: DynastyTab) -> void:
	game_state = gs
	planet_info = info
	parent_tab = parent
	
	name_label.text = info["name"]
	details_label.text = "Umfang: %s km | Gravitation: %.2fg | Atmosphäre: %s" % [
		MathUtils.format_number(info["circumference"] / 1000),
		info["gravity"],
		info["atmosphere"]
	]
	
	if info["visited"]:
		status_label.text = "Besucht ✓"
		status_label.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
		travel_button.disabled = true
		travel_button.text = "Besucht"
	elif info["unlocked"]:
		status_label.text = "Verfügbar"
		status_label.add_theme_color_override("font_color", Color(1, 0.9, 0.4))
		travel_button.disabled = false
		travel_button.text = "Reisen"
	else:
		status_label.text = "Gesperrt"
		status_label.add_theme_color_override("font_color", Color(1, 0.5, 0.5))
		travel_button.disabled = true
		travel_button.text = "Gesperrt"

func _on_travel_pressed() -> void:
	game_state.execute_command("prestige_planet", {"planet_id": planet_info["id"]})
	parent_tab.refresh()