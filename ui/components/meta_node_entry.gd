extends HBoxContainer
class_name MetaNodeEntry

@onready var name_label = %NameLabel
@onready var description_label = %DescriptionLabel
@onready var cost_label = %CostLabel
@onready var level_label = %LevelLabel
@onready var buy_button = %BuyButton

var game_state: GameState
var node_data: Dictionary
var parent_tab: DynastyTab

func _ready() -> void:
	buy_button.pressed.connect(_on_buy_pressed)

func initialize(gs: GameState, data: Dictionary, parent: DynastyTab) -> void:
	game_state = gs
	node_data = data
	parent_tab = parent
	
	name_label.text = data["name"]
	description_label.text = data["description"]
	cost_label.text = "Kosten: %s Ruhm" % MathUtils.format_number(data["cost"])
	level_label.text = "Stufe: %d/%d" % [data["level"], data["max_level"]]
	
	update_display()

func update_display() -> void:
	var can_buy = data["can_buy"]
	var level = data["level"]
	var max_level = data["max_level"]
	
	level_label.text = "Stufe: %d/%d" % [level, max_level]
	buy_button.disabled = not can_buy or level >= max_level
	
	if level >= max_level:
		buy_button.text = "Maximal"
	elif not can_buy:
		buy_button.text = "Voraussetzungen fehlen"
	else:
		buy_button.text = "Kaufen (%s Ruhm)" % MathUtils.format_number(data["cost"])

func _on_buy_pressed() -> void:
	game_state.execute_command("buy_meta_node", {"id": node_data["id"]})
	parent_tab.refresh()