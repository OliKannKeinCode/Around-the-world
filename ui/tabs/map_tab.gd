extends ScrollContainer
class_name MapTab

@onready var route_label = %RouteLabel
@onready var route_progress_label = %RouteProgressLabel
@onready var region_progress_bar = %RegionProgressBar
@onready var current_region_info = %CurrentRegionInfo
@onready var routes_list = %RoutesList

var game_state: GameState
var route_entries: Dictionary = {}

func _ready() -> void:
	pass

func initialize(gs: GameState) -> void:
	game_state = gs
	_create_route_entries()

func _create_route_entries() -> void:
	for child in routes_list.get_children():
		child.queue_free()
	route_entries.clear()
	
	for route_id in game_state.world_map.unlocked_routes:
		var route = game_state.world_map.get_route(route_id)
		if route:
			var entry = RouteEntry.new()
			entry.initialize(game_state, route, self)
			routes_list.add_child(entry)
			route_entries[route_id] = entry

func refresh() -> void:
	var route = game_state.world_map.routes.get(game_state.world_map.current_route_id)
	if route:
		route_label.text = "Aktuelle Route: %s" % route.display_name
		
		var progress = game_state.world_map.get_route_progress()
		route_progress_label.text = "Routenfortschritt: %s" % MathUtils.format_percentage(progress, 2)
		region_progress_bar.value = progress
	
	update_region_info()

func update_region_info() -> void:
	var region = game_state.world_map.get_current_region()
	if region:
		var current = game_state.wall.current_region_meters
		var target = region.length_meters
		current_region_info.text = "Region: %s | %s / %s m (%s%%)" % [
			region.display_name,
			MathUtils.format_number(current),
			MathUtils.format_number(target),
			MathUtils.format_percentage((current / target * 100.0) if target > 0 else 0, 1)
		]

func on_region_completed(region_id: String) -> void:
	refresh()

func on_tab_selected() -> void:
	refresh()