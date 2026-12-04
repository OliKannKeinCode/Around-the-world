extends Panel
class_name Tooltip

@onready var title_label = %TitleLabel
@onready var body_label = %BodyLabel
@onready var cost_label = %CostLabel
@onready var effect_label = %EffectLabel
@onready var downside_label = %DownsideLabel

var show_timer: float = 0.0
var hide_timer: float = 0.0
var hover_delay: float = 0.5

func show(title: String, body: String = "", cost: String = "", effect: String = "", downside: String = "") -> void:
	title_label.text = title
	body_label.text = body
	body_label.visible = body != ""
	cost_label.text = "Kosten: %s" % cost if cost != "" else ""
	cost_label.visible = cost != ""
	effect_label.text = "Wirkung: %s" % effect if effect != "" else ""
	effect_label.visible = effect != ""
	downside_label.text = "Nachteil: %s" % downside if downside != "" else ""
	downside_label.visible = downside != ""
	
	visible = true
	position = get_global_mouse_position() + Vector2(15, 15)
	
	# Keep on screen
	var viewport_size = get_viewport_rect().size
	if position.x + size.x > viewport_size.x:
		position.x = viewport_size.x - size.x - 10
	if position.y + size.y > viewport_size.y:
		position.y = viewport_size.y - size.y - 10

func hide() -> void:
	visible = false

func _process(delta: float) -> void:
	if visible:
		# Follow mouse slowly
		var target = get_global_mouse_position() + Vector2(15, 15)
		position = position.lerp(target, 0.1)