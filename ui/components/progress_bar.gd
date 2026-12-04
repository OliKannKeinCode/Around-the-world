extends Control
class_name ProgressBarComponent

@onready var background = %Background
@onready var fill = %Fill
@onready var label = %Label

@export var show_percentage: bool = true
@export var show_values: bool = false
@export var precision: int = 1

var progress: float = 0.0  # 0.0 to 1.0
var current_value: float = 0.0
var max_value: float = 1.0

func _ready() -> void:
	background.add_theme_stylebox_override("normal", StyleBoxFlat.new())
	background.get_theme_stylebox("normal").bg_color = Color(0.1, 0.1, 0.15, 1)
	background.get_theme_stylebox("normal").border_color = Color(0.3, 0.3, 0.4, 1)
	background.get_theme_stylebox("normal").border_width = 1
	background.get_theme_stylebox("normal").corner_radius_top_left = 4
	background.get_theme_stylebox("normal").corner_radius_top_right = 4
	background.get_theme_stylebox("normal").corner_radius_bottom_left = 4
	background.get_theme_stylebox("normal").corner_radius_bottom_right = 4
	
	fill.add_theme_stylebox_override("normal", StyleBoxFlat.new())
	fill.get_theme_stylebox("normal").bg_color = Color(0.3, 0.7, 0.3, 1)
	fill.get_theme_stylebox("normal").corner_radius_top_left = 4
	fill.get_theme_stylebox("normal").corner_radius_bottom_left = 4

func set_progress(p: float) -> void:
	progress = clamp(p, 0.0, 1.0)
	_update_fill()

func set_values(current: float, max_val: float) -> void:
	current_value = current
	max_value = max_val
	if max_val > 0:
		progress = clamp(current / max_val, 0.0, 1.0)
	else:
		progress = 0.0
	_update_fill()
	_update_label()

func _update_fill() -> void:
	fill.anchor_right = progress
	if progress > 0.5:
		label.horizontal_alignment = 0  # Left when fill is wide
	else:
		label.horizontal_alignment = 2  # Right when fill is narrow
	_update_label()

func _update_label() -> void:
	if show_percentage:
		label.text = "%s%%" % MathUtils.format_percentage(progress * 100.0, precision)
	elif show_values:
		label.text = "%s / %s" % [MathUtils.format_number(current_value), MathUtils.format_number(max_value)]
	else:
		label.text = ""

func set_fill_color(color: Color) -> void:
	fill.get_theme_stylebox("normal").bg_color = color
	fill.queue_redraw()