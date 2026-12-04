extends HBoxContainer
class_name TechEntry

@onready var name_label = %NameLabel
@onready var description_label = %DescriptionLabel
@onready var cost_label = %CostLabel
@onready var research_button = %ResearchButton
@onready var excludes_label = %ExcludesLabel

var game_state: GameState
var tech_info: Dictionary
var parent_tab: ResearchTab

func _ready() -> void:
	research_button.pressed.connect(_on_research_pressed)

func initialize(gs: GameState, info: Dictionary, parent: ResearchTab) -> void:
	game_state = gs
	tech_info = info
	parent_tab = parent
	
	name_label.text = "%s (Tier %d)" % [info["name"], info.get("tier", 1)]
	description_label.text = info.get("description", "")
	cost_label.text = "Kosten: %s Wissen" % MathUtils.format_number(info["cost"])
	
	if info.get("is_path_choice", false):
		name_label.add_theme_color_override("font_color", Color(1, 0.8, 0.3))
		cost_label.text += " [PFADWAHL]"
	
	if info.get("excludes").size() > 0:
		excludes_label.visible = true
		excludes_label.text = "Schließt aus: %s" % info["excludes"].join(", ")
	
	update_display()

func update_display() -> void:
	var researched = info["researched"]
	var available = info["available"]
	
	if researched:
		research_button.text = "Erforscht ✓"
		research_button.disabled = true
		research_button.button_pressed = true
		name_label.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
	elif available:
		research_button.text = "Forschen"
		research_button.disabled = false
		research_button.button_pressed = false
	else:
		research_button.text = "Nicht verfügbar"
		research_button.disabled = true
		name_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))

func _on_research_pressed() -> void:
	if tech_info["available"]:
		game_state.execute_command("research_tech", {"id": tech_info["id"]})
		update_display()