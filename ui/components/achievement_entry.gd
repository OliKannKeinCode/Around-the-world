extends HBoxContainer
class_name AchievementEntry

@onready var icon = %Icon
@onready var name_label = %NameLabel
@onready var description_label = %DescriptionLabel
@onready var progress_label = %ProgressLabel
@onready var reward_label = %RewardLabel
@onready var points_label = %PointsLabel

var achievement_data: Dictionary

func _ready() -> void:
	pass

func initialize(data: Dictionary) -> void:
	achievement_data = data
	
	name_label.text = data["name"]
	description_label.text = data["description"]
	progress_label.text = "%s%%" % MathUtils.format_percentage(data["progress"] * 100.0, 0)
	reward_label.text = "Belohnung: %s" % data["reward_desc"]
	points_label.text = "%d Pkt" % data["points"]
	
	if data["unlocked"]:
		modulate = Color(1, 1, 1)
		name_label.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
		progress_label.text = "✓ Freigeschaltet"
	else:
		modulate = Color(0.6, 0.6, 0.6)
		if data["hidden"]:
			name_label.text = "???"
			description_label.text = "Versteckter Erfolg"
			progress_label.text = "??"