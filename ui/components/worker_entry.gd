extends HBoxContainer
class_name WorkerEntry

@onready var name_label = %NameLabel
@onready var details_label = %DetailsLabel
@onready var count_label = %CountLabel
@onready var hire_button = %HireButton
@onready var fire_button = %FireButton

var game_state: GameState
var worker_def: WorkerDefinition
var parent_tab: WorkersTab

func _ready() -> void:
	hire_button.pressed.connect(_on_hire_pressed)
	fire_button.pressed.connect(_on_fire_pressed)

func initialize(gs: GameState, def: WorkerDefinition, parent: WorkersTab) -> void:
	game_state = gs
	worker_def = def
	parent_tab = parent
	
	name_label.text = def.display_name
	details_label.text = "Effizienz: %.1f | Spezialisierung: %s | Nahrung: %s/s" % [
		def.efficiency, def.specialization, MathUtils.format_rate(def.food_consumption)
	]
	
	update_display()

func update_display() -> void:
	var count = game_state.workers.get_count(worker_def.id)
	var can_afford = worker_def.can_afford(game_state.resources, count, 1)
	var has_housing = game_state.workers._has_housing_for(worker_def, 1)
	
	count_label.text = "Anzahl: %d" % count
	hire_button.disabled = not (can_afford and has_housing)
	fire_button.disabled = count <= 0

func _on_hire_pressed() -> void:
	var amount = 1
	if get_parent().get_parent().has_method("get_buy_multiplier"):
		amount = get_parent().get_parent().get_buy_multiplier()
	
	if amount == -1:
		# Max affordable
		var max_amount = 999999
		for res_id in worker_def.base_cost:
			var cost = worker_def.get_total_cost(game_state.workers.get_count(worker_def.id), 1, res_id)
			var available = game_state.resources.get(res_id, 0)
			if cost > 0:
				max_amount = min(max_amount, int(available / cost))
		amount = max(1, max_amount)
	
	if amount > 0:
		game_state.execute_command("hire_worker", {"id": worker_def.id, "amount": amount})
		update_display()
		parent_tab.update_housing_display()

func _on_fire_pressed() -> void:
	var amount = 1
	if get_parent().get_parent().has_method("get_buy_multiplier"):
		amount = get_parent().get_parent().get_buy_multiplier()
	
	if amount == -1:
		amount = game_state.workers.get_count(worker_def.id)
	
	if amount > 0:
		game_state.execute_command("fire_worker", {"id": worker_def.id, "amount": amount})
		update_display()
		parent_tab.update_housing_display()