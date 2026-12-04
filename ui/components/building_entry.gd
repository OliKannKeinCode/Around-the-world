extends HBoxContainer
class_name BuildingEntry

@onready var name_label = %NameLabel
@onready var description_label = %DescriptionLabel
@onready var level_label = %LevelLabel
@onready var production_label = %ProductionLabel
@onready var workers_label = %WorkersLabel
@onready var cost_label = %CostLabel
@onready var cost_details_label = %CostDetailsLabel
@onready var buy_button = %BuyButton

var game_state: GameState
var building_def: BuildingDefinition
var parent_tab: BuildTab

func _ready() -> void:
	buy_button.pressed.connect(_on_buy_pressed)

func initialize(gs: GameState, def: BuildingDefinition, parent: BuildTab) -> void:
	game_state = gs
	building_def = def
	parent_tab = parent
	
	name_label.text = def.display_name
	description_label.text = def.description
	
	update_display()

func update_display() -> void:
	var level = game_state.buildings.get_level(building_def.id)
	var can_afford = game_state.buildings.definitions[building_def.id].can_afford(
		game_state.resources, level, parent_tab.get_buy_amount()
	)
	
	level_label.text = "Stufe: %d" % level
	
	# Production
	var rates = game_state.buildings.get_production_rate(building_def.id)
	var prod_text = ""
	for res_id in rates:
		var rate = rates[res_id]
		if rate != 0:
			var sign = "+" if rate > 0 else ""
			prod_text += "%s%s/s " % [sign, MathUtils.format_rate(rate)]
	production_label.text = "Produktion: %s" % (prod_text if prod_text != "" else "Keine")
	
	# Workers
	var instance = game_state.buildings.owned_buildings.get(building_def.id)
	var workers = instance.assigned_workers if instance else 0
	var slots = building_def.worker_slots * level
	workers_label.text = "Arbeiter: %d/%d" % [workers, slots]
	
	# Cost
	var amount = parent_tab.get_buy_amount()
	if amount == -1:
		# Max affordable
		amount = 999999
		var total_costs = {}
		for res_id in building_def.base_cost:
			total_costs[res_id] = building_def.get_total_cost(level, amount, res_id)
		var max_affordable = 999999
		for res_id in total_costs:
			var affordable = game_state.resources.get(res_id, 0) / total_costs[res_id] * amount
			max_affordable = min(max_affordable, int(affordable))
		amount = max_affordable
	
	var cost_texts = []
	for res_id in building_def.base_cost:
		var cost = building_def.get_total_cost(level, amount, res_id)
		var available = game_state.resources.get(res_id, 0)
		var color = "white"
		if available < cost:
			color = "red"
		cost_texts.append("[color=%s]%s %s[/color]" % [color, MathUtils.format_number(cost), _get_resource_short_name(res_id)])
	
	cost_details_label.text = ", ".join(cost_texts)
	
	# Button state
	var affordable = game_state.buildings.definitions[building_def.id].can_afford(
		game_state.resources, level, max(1, amount)
	)
	buy_button.disabled = not affordable or (amount <= 0 and parent_tab.get_buy_amount() == -1)
	buy_button.text = "Kaufen (%s)" % (str(amount) if amount != -1 else "Max")

func update_worker_display() -> void:
	var instance = game_state.buildings.owned_buildings.get(building_def.id)
	var workers = instance.assigned_workers if instance else 0
	var slots = building_def.worker_slots * game_state.buildings.get_level(building_def.id)
	workers_label.text = "Arbeiter: %d/%d" % [workers, slots]

func _get_resource_short_name(res_id: String) -> String:
	match res_id:
		"stone": return "🪨"
		"wood": return "🪵"
		"mortar": return "🧱"
		"food": return "🍞"
		"gold": return "💰"
		"knowledge": return "📚"
		"prestige": return "⭐"
	return res_id

func _on_buy_pressed() -> void:
	var amount = parent_tab.get_buy_amount()
	if amount == -1:
		# Calculate max affordable
		var level = game_state.buildings.get_level(building_def.id)
		var max_amount = 999999
		for res_id in building_def.base_cost:
			var cost_per = building_def.get_cost_for_level(level, res_id)
			var available = game_state.resources.get(res_id, 0)
			max_amount = min(max_amount, int(available / cost_per)) if cost_per > 0 else max_amount
			level += 1
		amount = max(1, max_amount)
	
	if amount > 0:
		game_state.execute_command("buy_building", {"id": building_def.id, "amount": amount})
		update_display()