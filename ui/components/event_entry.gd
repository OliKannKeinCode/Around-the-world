extends VBoxContainer
class_name EventEntry

@onready var name_label = %NameLabel
@onready var description_label = %DescriptionLabel
@onready var options_container = %OptionsContainer

var game_state: GameState
var event_data: Dictionary
var parent_tab: ContractsTab

func _ready() -> void:
	pass

func initialize(gs: GameState, data: Dictionary, parent: ContractsTab) -> void:
	game_state = gs
	event_data = data
	parent_tab = parent
	
	name_label.text = data["name"]
	description_label.text = data["description"]
	
	for i in range(data["options"].size()):
		var opt = data["options"][i]
		var btn = Button.new()
		btn.text = opt["text"]
		btn.custom_minimum_size = Vector2(150, 35)
		btn.flat = false
		btn.pressed.connect(_on_option_selected.bind(i))
		options_container.add_child(btn)

func _on_option_selected(option_index: int) -> void:
	game_state.events.choose_option(event_data["id"], option_index)
	# Remove this entry
	queue_free()