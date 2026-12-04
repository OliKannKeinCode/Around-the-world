extends RefCounted
class_name ResourceDefinition

@export var id: String
@export var display_name: String
@export var description: String = ""
@export var base_format: String = "float"  # "integer", "float", "percentage"
@export var icon_path: String = ""
@export var can_go_negative: bool = false
@export var cap: float = 0.0  # 0 = unlimited
@export var decay_rate: float = 0.0  # Per second
@export var is_prestige_currency: bool = false
@export var show_in_main_panel: bool = true
@export var sort_order: int = 0

func _init(p_id: String = "", p_name: String = "", p_format: String = "float"):
	id = p_id
	display_name = p_name
	base_format = p_format

func format_value(value: float, precision: int = 2, german: bool = true) -> String:
	match base_format:
		"integer": return MathUtils.format_number(value, 0, german)
		"percentage": return MathUtils.format_percentage(value, precision, german)
		"float": return MathUtils.format_number(value, precision, german)
	return MathUtils.format_number(value, precision, german)

func format_rate(value: float, precision: int = 2, german: bool = true) -> String:
	return MathUtils.format_rate(value, precision, german)

func validate_value(value: float) -> float:
	if not MathUtils.is_finite(value):
		return 0.0
	if not can_go_negative and value < 0.0:
		return 0.0
	if cap > 0.0 and value > cap:
		return cap
	return value