extends HBoxContainer
class_name Ticker

@onready var mask = %Mask
@onready var ticker_container = %TickerContainer
@onready var label = %Label

var messages: Array[Dictionary] = []
var scroll_speed: float = 50.0  # pixels per second
var current_offset: float = 0.0
var message_index: int = 0
var pause_time: float = 0.0
var max_messages: int = 50

# Message types with colors
const MESSAGE_COLORS = {
	"default": Color(0.8, 0.8, 0.9),
	"success": Color(0.4, 1, 0.4),
	"error": Color(1, 0.4, 0.4),
	"warning": Color(1, 0.8, 0.2),
	"event": Color(1, 0.6, 0.9),
	"achievement": Color(1, 0.9, 0.3),
	"dynasty": Color(0.9, 0.6, 1),
	"planet": Color(0.4, 0.8, 1)
}

func _ready() -> void:
	label.text = ""
	ticker_container.position = Vector2(mask.size.x, 0)

func _process(delta: float) -> void:
	if messages.is_empty():
		if label.text == "":
			label.text = "Alles ruhig an der Mauerfront..."
		return
	
	# Update scroll
	current_offset -= scroll_speed * delta
	ticker_container.position.x = current_offset
	
	# Check if current message has scrolled past
	var label_width = label.get_text_width(label.text) + 50  # padding
	if ticker_container.position.x + label_width < 0:
		_next_message()

func add_message(text: String, type: String = "default") -> void:
	var color = MESSAGE_COLORS.get(type, MESSAGE_COLORS["default"])
	messages.append({"text": text, "color": color, "timestamp": Time.get_ticks_msec() / 1000.0})
	
	if messages.size() > max_messages:
		messages.remove_at(0)
	
	if label.text == "Alles ruhig an der Mauerfront...":
		_next_message()

func _next_message() -> void:
	if messages.is_empty():
		label.text = ""
		return
	
	var msg = messages[0]
	label.text = msg.text
	label.add_theme_color_override("font_color", msg.color)
	
	var label_width = label.get_text_width(label.text) + 50
	ticker_container.position.x = mask.size.x
	current_offset = mask.size.x
	
	# Remove after showing
	messages.remove_at(0)

func update() -> void:
	# Called from main loop to ensure ticker updates
	pass

func clear() -> void:
	messages.clear()
	label.text = ""