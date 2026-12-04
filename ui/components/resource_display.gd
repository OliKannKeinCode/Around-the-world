extends HBoxContainer
class_name ResourceDisplay

@export var resource_id: String = ""
@export var show_rate: bool = true
@export var compact_mode: bool = false

@onready var name_label = %NameLabel
@onready var value_label = %ValueLabel
@onready var rate_label = %RateLabel
@onready var icon = %Icon

var game_state: GameState
var last_value: float = 0.0

func _ready() -> void:
	game_state = GameState
	
	if resource_id != "":
		name_label.text = _get_display_name(resource_id)
		_update_display()

func _get_display_name(resource_id: String) -> String:
	match resource_id:
		"stone": return "Stein"
		"wood": return "Holz"
		"mortar": return "Mörtel"
		"food": return "Nahrung"
		"gold": return "Gold"
		"knowledge": return "Wissen"
		"prestige": return "Ruhm"
	return resource_id.capitalize()

func set_game_state(gs: GameState) -> void:
	game_state = gs
	if resource_id != "":
		name_label.text = _get_display_name(resource_id)

func set_resource_id(id: String) -> void:
	resource_id = id
	name_label.text = _get_display_name(id)
	_update_display()

func update_value(value: float) -> void:
	if not game_state: return
	
	var def = _get_resource_def()
	var formatted = def.format_value(value) if def else MathUtils.format_number(value)
	value_label.text = formatted
	
	# Color coding for change
	if value > last_value:
		value_label.add_theme_color_override("font_color", Color(0.4, 1, 0.4))
	elif value < last_value:
		value_label.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
	else:
		value_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	
	last_value = value

func update_rate(rate: float) -> void:
	if not show_rate:
		rate_label.visible = false
		return
	
	rate_label.visible = true
	if rate > 0:
		rate_label.text = "+%s/s" % MathUtils.format_rate(rate)
		rate_label.add_theme_color_override("font_color", Color(0.4, 1, 0.4))
	elif rate < 0:
		rate_label.text = "%s/s" % MathUtils.format_rate(rate)
		rate_label.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
	else:
		rate_label.text = "0/s"
		rate_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))

func _update_display() -> void:
	if not game_state: return
	var value = game_state.resources.get(resource_id, 0)
	var rate = game_state.resource_rates.get(resource_id, 0)
	update_value(value)
	update_rate(rate)

func _get_resource_def():
	# Would load from data, simplified
	return null