extends ScrollContainer
class_name ContractsTab

@onready var active_events_list = %ActiveEventsList
@onready var contracts_list = %ContractsList

var game_state: GameState

func _ready() -> void:
	pass

func initialize(gs: GameState) -> void:
	game_state = gs

func refresh() -> void:
	refresh_events()

func refresh_events() -> void:
	for child in active_events_list.get_children():
		child.queue_free()
	
	for event in game_state.events.get_active_events():
		var entry = EventEntry.new()
		entry.initialize(game_state, event, self)
		active_events_list.add_child(entry)

func on_tab_selected() -> void:
	refresh()