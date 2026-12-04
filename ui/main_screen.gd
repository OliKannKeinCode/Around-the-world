extends Control
class_name MainScreen

@onready var game_state = GameState
@onready var save_system = SaveSystem

# UI References
@onready var resources_panel = %ResourcesPanel
@onready var world_view = %WorldView
@onready var tab_container = %TabContainer
@onready var ticker = %Ticker
@onready var status_bar = %StatusBar
@onready var build_tab = %BuildTab
@onready var workers_tab = %WorkersTab
@onready var research_tab = %ResearchTab
@onready var map_tab = %MapTab
@onready var contracts_tab = %ContractsTab
@onready var dynasty_tab = %DynastyTab
@onready var stats_tab = %StatsTab
@onready var achievements_tab = %AchievementsTab
@onready var settings_tab = %SettingsTab

# State
var current_tab: int = 0
var buy_multiplier: int = 1
var auto_save_timer: float = 0.0
var last_click_time: float = 0.0

func _ready() -> void:
	# Connect signals
	game_state.state_changed.connect(_on_state_changed)
	game_state.resource_changed.connect(_on_resource_changed)
	game_state.building_changed.connect(_on_building_changed)
	game_state.worker_changed.connect(_on_worker_changed)
	game_state.tech_researched.connect(_on_tech_researched)
	game_state.wall_progress_changed.connect(_on_wall_progress_changed)
	game_state.region_completed.connect(_on_region_completed)
	game_state.event_triggered.connect(_on_event_triggered)
	game_state.achievement_unlocked.connect(_on_achievement_unlocked)
	game_state.dynasty_started.connect(_on_dynasty_started)
	game_state.planet_changed.connect(_on_planet_changed)
	game_state.game_speed_changed.connect(_on_game_speed_changed)
	
	save_system.save_completed.connect(_on_save_completed)
	save_system.load_completed.connect(_on_load_completed)
	
	# Initialize tabs
	_initialize_tabs()
	
	# Load settings
	_apply_settings()
	
	# Start with first tab
	tab_container.current_tab = 0
	_on_tab_changed(0)
	
	# Try to load autosave
	save_system.load_game(0)
	
	# Start tick processing
	set_process(true)
	set_process_input(true)

func _initialize_tabs() -> void:
	# Connect tab buttons
	for i in range(tab_container.get_tab_count()):
		var tab_button = tab_container.get_tab_button(i)
		if tab_button:
			tab_button.pressed.connect(_on_tab_button_pressed.bind(i))
	
	# Initialize each tab with game_state reference
	var tabs = [
		build_tab, workers_tab, research_tab, map_tab,
		contracts_tab, dynasty_tab, stats_tab, achievements_tab, settings_tab
	]
	for tab in tabs:
		if tab and tab.has_method("initialize"):
			tab.initialize(game_state)

func _apply_settings() -> void:
	var settings = game_state.settings.get_all_settings()
	
	# UI Scale
	var scale = settings.get("ui_scale", 1.0)
	self.scale = Vector2(scale, scale)
	
	# Theme
	var theme_name = settings.get("theme", "default")
	_apply_theme(theme_name)
	
	# Fullscreen
	if settings.get("fullscreen", false):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	
	# VSync
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.get("vsync", true) else DisplayServer.VSYNC_DISABLED)

func _apply_theme(theme_name: String) -> void:
	var theme_path = "res://ui/themes/%s.tres" % theme_name
	var theme = ResourceLoader.load(theme_path)
	if theme:
		self.theme = theme
		# Propagate to children
		_propagate_theme(self, theme)

func _propagate_theme(node: Node, theme: Theme) -> void:
	if node is Control:
		node.theme = theme
	for child in node.get_children():
		_propagate_theme(child, theme)

func _process(delta: float) -> void:
	# Update game state
	game_state.tick(delta)
	
	# Auto-save
	auto_save_timer += delta
	if auto_save_timer >= game_state.config.autosave_interval_seconds:
		save_system.save_game(-1, true)
		auto_save_timer = 0.0
	
	# Update UI elements that need frequent updates
	_update_frequent_ui()

func _update_frequent_ui() -> void:
	# Update resource rates display
	resources_panel.update_rates()
	
	# Update wall progress
	world_view.update_progress()
	
	# Update ticker
	ticker.update()

func _unhandled_input(event: InputEvent) -> void:
	# Global hotkeys
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				if not event.ctrl_pressed:
					buy_multiplier = 1
					_update_buy_mode_buttons()
			KEY_2:
				if not event.ctrl_pressed:
					buy_multiplier = 10
					_update_buy_mode_buttons()
			KEY_3:
				if not event.ctrl_pressed:
					buy_multiplier = 100
					_update_buy_mode_buttons()
			KEY_4:
				if not event.ctrl_pressed:
					buy_multiplier = -1  # Max
					_update_buy_mode_buttons()
			KEY_Q:
				if not event.ctrl_pressed:
					tab_container.current_tab = 0
			KEY_W:
				if not event.ctrl_pressed:
					tab_container.current_tab = 1
			KEY_E:
				if not event.ctrl_pressed:
					tab_container.current_tab = 2
			KEY_R:
				if not event.ctrl_pressed:
					tab_container.current_tab = 3
			KEY_T:
				if not event.ctrl_pressed:
					tab_container.current_tab = 4
			KEY_Y:
				if not event.ctrl_pressed:
					tab_container.current_tab = 5
			KEY_U:
				if not event.ctrl_pressed:
					tab_container.current_tab = 6
			KEY_I:
				if not event.ctrl_pressed:
					tab_container.current_tab = 7
			KEY_O:
				if not event.ctrl_pressed:
					tab_container.current_tab = 8
			KEY_P:
				if not event.ctrl_pressed:
					game_state.is_paused = not game_state.is_paused
					_update_pause_button()
			KEY_SPACE:
				if not event.ctrl_pressed:
					game_state.execute_command("build_wall", {"meters": 10.0 * max(1, buy_multiplier)})
					game_state.statistics.record_click()
					last_click_time = Time.get_ticks_msec() / 1000.0
			KEY_ESCAPE:
				get_tree().quit()

func _on_tab_changed(tab_index: int) -> void:
	current_tab = tab_index
	var tab_names = ["build", "workers", "research", "map", "contracts", "dynasty", "stats", "achievements", "settings"]
	if tab_index < tab_names.size():
		var tab_name = tab_names[tab_index]
		var tab_node = get_node_or_null("TabContainer/%s" % tab_name.capitalize() + "Tab")
		if tab_node and tab_node.has_method("on_tab_selected"):
			tab_node.on_tab_selected()

func _on_tab_button_pressed(tab_index: int) -> void:
	_on_tab_changed(tab_index)

func _update_buy_mode_buttons() -> void:
	# Update buy mode buttons in build tab
	if build_tab and build_tab.has_method("update_buy_mode"):
		build_tab.update_buy_mode(buy_multiplier)

func _update_pause_button() -> void:
	if status_bar and status_bar.has_method("update_pause"):
		status_bar.update_pause(game_state.is_paused)

# Signal handlers
func _on_state_changed() -> void:
	# Full UI refresh
	resources_panel.refresh()
	world_view.refresh()
	build_tab.refresh()
	workers_tab.refresh()
	research_tab.refresh()
	map_tab.refresh()
	contracts_tab.refresh()
	dynasty_tab.refresh()
	stats_tab.refresh()
	achievements_tab.refresh()

func _on_resource_changed(resource_id: String, old_value: float, new_value: float) -> void:
	resources_panel.update_resource(resource_id, new_value)
	world_view.update_resource_display(resource_id, new_value)

func _on_building_changed(building_id: String, level: int) -> void:
	build_tab.update_building(building_id, level)
	workers_tab.update_housing_display()
	map_tab.update_region_info()

func _on_worker_changed(worker_id: String, count: int) -> void:
	workers_tab.update_worker(worker_id, count)
	build_tab.update_worker_slots_display()
	resources_panel.update_worker_food_display()

func _on_tech_researched(tech_id: String) -> void:
	research_tab.update_tech(tech_id)
	build_tab.refresh()  # May unlock new buildings
	workers_tab.refresh()  # May unlock new workers
	map_tab.refresh()  # May unlock new routes

func _on_wall_progress_changed(meters: float, percentage: float) -> void:
	world_view.update_progress(percentage)
	status_bar.update_progress(percentage)
	ticker.add_message("Mauer: %s%% (%s m)" % [MathUtils.format_percentage(percentage / 100.0, 1), MathUtils.format_number(meters)])

func _on_region_completed(region_id: String) -> void:
	var region = game_state.world_map.get_region(region_id)
	if region:
		ticker.add_message("Region abgeschlossen: %s!" % region.display_name, "success")
		map_tab.on_region_completed(region_id)

func _on_event_triggered(event_id: String) -> void:
	var def = game_state.events.definitions.get(event_id)
	if def:
		ticker.add_message("Ereignis: %s" % def.display_name, "event")
		contracts_tab.refresh_events()

func _on_achievement_unlocked(achievement_id: String) -> void:
	var def = game_state.achievements.definitions.get(achievement_id)
	if def:
		ticker.add_message("Erfolg freigeschaltet: %s" % def.display_name, "achievement")
		achievements_tab.refresh()

func _on_dynasty_started(dynasty_number: int) -> void:
	ticker.add_message("Neue Dynastie begonnen: #%d" % dynasty_number, "dynasty")
	dynasty_tab.refresh()
	_on_state_changed()

func _on_planet_changed(planet_id: String) -> void:
	var planet = game_state.prestige.planet_definitions.get(planet_id)
	if planet:
		ticker.add_message("Neuer Planet erreicht: %s" % planet.display_name, "planet")
	_on_state_changed()

func _on_game_speed_changed(speed: float) -> void:
	status_bar.update_speed(speed)

func _on_save_completed(slot: int, success: bool) -> void:
	if success:
		status_bar.show_message("Spiel gespeichert (Slot %d)" % slot, 2.0)
	else:
		status_bar.show_message("Speichern fehlgeschlagen!", 3.0, "error")

func _on_load_completed(slot: int, success: bool) -> void:
	if success:
		status_bar.show_message("Spiel geladen (Slot %d)" % slot, 2.0)
		_on_state_changed()
	else:
		status_bar.show_message("Laden fehlgeschlagen!", 3.0, "error")

# Public API for tabs
func get_buy_multiplier() -> int:
	return buy_multiplier

func execute_command(command: String, params: Dictionary) -> bool:
	return game_state.execute_command(command, params)

func get_game_state() -> GameState:
	return game_state