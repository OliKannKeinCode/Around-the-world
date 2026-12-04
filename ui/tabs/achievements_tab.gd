extends ScrollContainer
class_name AchievementsTab

@onready var filter_tabs = %FilterTabs
@onready var achievements_list = %AchievementsList
@onready var summary_label = %SummaryLabel

var game_state: GameState
var current_filter: String = "all"
var achievement_entries: Dictionary = {}

func _ready() -> void:
	filter_tabs.tab_changed.connect(_on_filter_changed)

func initialize(gs: GameState) -> void:
	game_state = gs

func refresh() -> void:
	_update_summary()
	_update_list()

func _update_summary() -> void:
	var all_achs = game_state.achievements.get_all_achievements()
	var unlocked = 0
	var total_points = 0
	var earned_points = 0
	
	for ach in all_achs:
		total_points += ach["points"]
		if ach["unlocked"]:
			unlocked += 1
			earned_points += ach["points"]
	
	summary_label.text = "Erfolge: %d/%d | Punkte: %d/%d" % [unlocked, all_achs.size(), earned_points, total_points]

func _update_list() -> void:
	for child in achievements_list.get_children():
		child.queue_free()
	achievement_entries.clear()
	
	var all_achs = game_state.achievements.get_all_achievements()
	
	for ach in all_achs:
		if current_filter != "all" and ach["category"] != current_filter:
			continue
		
		if ach["hidden"] and not ach["unlocked"]:
			continue
		
		var entry = AchievementEntry.new()
		entry.initialize(ach)
		achievements_list.add_child(entry)
		achievement_entries[ach["id"]] = entry

func _on_filter_changed(tab_idx: int) -> void:
	var filters = ["all", "progress", "strategy", "hidden", "fun"]
	if tab_idx < filters.size():
		current_filter = filters[tab_idx]
		_update_list()

func on_tab_selected() -> void:
	refresh()