extends ScrollContainer
class_name ResearchTab

@onready var knowledge_label = %KnowledgeLabel
@onready var knowledge_rate_label = %KnowledgeRateLabel
@onready var path_tabs = %PathTabs
@onready var tech_tree_container = %TechTreeContainer

var game_state: GameState
var tech_entries: Dictionary = {}
var current_path_filter: String = "all"

func _ready() -> void:
	path_tabs.tab_changed.connect(_on_path_filter_changed)

func initialize(gs: GameState) -> void:
	game_state = gs
	_create_tech_tree()

func _create_tech_tree() -> void:
	for child in tech_tree_container.get_children():
		child.queue_free()
	tech_entries.clear()
	
	var tree = game_state.technology.get_tech_tree()
	
	for path_name in tree:
		if current_path_filter != "all" and current_path_filter != path_name:
			continue
		
		# Path header
		var path_label = Label.new()
		path_label.text = "=== %s ===" % path_name.capitalize()
		path_label.add_theme_color_override("font_color", Color(0.8, 0.8, 1, 1))
		path_label.theme_override_font_sizes["font_size"] = 16
		tech_tree_container.add_child(path_label)
		
		for tier in tree[path_name]:
			var tier_label = Label.new()
			tier_label.text = "  Tier %d:" % tier
			tier_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.9, 1))
			tier_label.theme_override_font_sizes["font_size"] = 13
			tech_tree_container.add_child(tier_label)
			
			for tech_info in tree[path_name][tier]:
				var entry = TechEntry.new()
				entry.initialize(game_state, tech_info, self)
				tech_tree_container.add_child(entry)
				tech_entries[tech_info["id"]] = entry

func _on_path_filter_changed(tab_idx: int) -> void:
	var paths = ["all", "craft", "industry", "trade", "tech", "hybrid"]
	if tab_idx < paths.size():
		current_path_filter = paths[tab_idx]
		_create_tech_tree()

func refresh() -> void:
	knowledge_label.text = "Wissen: %s" % MathUtils.format_number(game_state.resources.get("knowledge", 0))
	knowledge_rate_label.text = "+%s/s" % MathUtils.format_rate(game_state.resource_rates.get("knowledge", 0))
	
	for entry in tech_entries.values():
		entry.update_display()

func update_tech(tech_id: String) -> void:
	if tech_entries.has(tech_id):
		tech_entries[tech_id].update_display()

func on_tab_selected() -> void:
	refresh()