extends HBoxContainer
class_name StatusBar

@onready var progress_label = %ProgressLabel
@onready var speed_label = %SpeedLabel
@onready var pause_label = %PauseLabel
@onready var message_label = %MessageLabel
@onready var dynasty_label = %DynastyLabel
@onready var planet_label = %PlanetLabel

var message_timer: float = 0.0

func update_progress(percentage: float) -> void:
	progress_label.text = "Fortschritt: %s" % MathUtils.format_percentage(percentage / 100.0, 2)

func update_speed(speed: float) -> void:
	speed_label.text = "Geschwindigkeit: %sx" % MathUtils.format_number(speed, 1)

func update_pause(paused: bool) -> void:
	pause_label.text = "⏸ PAUSIERT" if paused else ""

func update_dynasty(dynasty: int) -> void:
	dynasty_label.text = "Dynastie: %d" % dynasty

func update_planet(planet: String) -> void:
	planet_label.text = "Planet: %s" % planet

func show_message(text: String, duration: float = 3.0, type: String = "info") -> void:
	message_label.visible = true
	message_label.text = text
	message_timer = duration
	
	match type:
		"error": message_label.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
		"warning": message_label.add_theme_color_override("font_color", Color(1, 0.8, 0.2))
		"success": message_label.add_theme_color_override("font_color", Color(0.4, 1, 0.4))
		_: message_label.add_theme_color_override("font_color", Color(0.6, 1, 0.6))

func _process(delta: float) -> void:
	if message_timer > 0:
		message_timer -= delta
		if message_timer <= 0:
			message_label.visible = false
			message_label.text = ""