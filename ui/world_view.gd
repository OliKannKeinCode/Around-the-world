extends VBoxContainer
class_name WorldView

@onready var view_tabs = %ViewTabs
@onready var globe_view = %GlobeView
@onready var globe_canvas = %GlobeCanvas
@onready var close_up_view = %CloseUpView
@onready var close_up_canvas = %CloseUpCanvas
@onready var progress_label = %ProgressLabel
@onready var progress_bar = %ProgressBar
@onready var region_info = %RegionInfo
@onready var quality_info = %QualityInfo
@onready var close_up_region_label = %CloseUpRegionLabel
@onready var close_up_progress_bar = %CloseUpProgressBar
@onready var manual_build_button = %ManualBuildButton

var game_state: GameState
var current_view: int = 0  # 0 = globe, 1 = close-up
var globe_size: float = 200.0

func _ready() -> void:
	game_state = GameState
	
	view_tabs.tab_changed.connect(_on_view_tab_changed)
	manual_build_button.pressed.connect(_on_manual_build)
	
	# Set initial view
	_on_view_tab_changed(0)
	
	# Connect to wall signals
	game_state.wall_progress_changed.connect(_on_wall_progress)

func _on_view_tab_changed(tab_idx: int) -> void:
	current_view = tab_idx
	globe_view.visible = (tab_idx == 0)
	close_up_view.visible = (tab_idx == 1)
	
	if tab_idx == 0:
		_update_globe()
	else:
		_update_close_up()

func _on_manual_build() -> void:
	var multiplier = 1
	if get_parent().has_method("get_buy_multiplier"):
		multiplier = get_parent().get_buy_multiplier()
	
	var meters = 10.0 * max(1, multiplier)
	game_state.execute_command("build_wall", {"meters": meters})
	game_state.statistics.record_click()

func _on_wall_progress(meters: float, percentage: float) -> void:
	update_progress(percentage)

func update_progress(percentage: float = -1.0) -> void:
	if percentage < 0:
		percentage = game_state.get_wall_percentage()
	
	progress_label.text = "Mauerfortschritt: %s" % MathUtils.format_percentage(percentage / 100.0, 2)
	
	if progress_bar and progress_bar.has_method("set_progress"):
		progress_bar.set_progress(percentage / 100.0)
	
	_update_region_info()
	_update_quality_info()
	
	if current_view == 0:
		_update_globe()
	else:
		_update_close_up()

func _update_region_info() -> void:
	var region = game_state.world_map.get_current_region()
	if region:
		var current = game_state.wall.current_region_meters
		var target = region.length_meters
		region_info.text = "Region: %s | %s / %s m" % [
			region.display_name,
			MathUtils.format_number(current),
			MathUtils.format_number(target)
		]

func _update_quality_info() -> void:
	var quality = game_state.wall.wall_quality
	var avg_quality = game_state.wall.get_average_quality()
	
	# Calculate decay rate
	var region = game_state.world_map.get_current_region()
	var decay_rate = 0.0
	if region:
		var harshness = region.get_harshness()
		decay_rate = game_state.config.base_decay_rate * harshness * (game_state.config.quality_decay_factor - quality)
		decay_rate = max(0.0, decay_rate)
	
	var decay_meters_per_sec = decay_rate * (region.length_meters if region else 0)
	
	quality_info.text = "Qualität: %s%% | Ø-Qualität: %s%% | Verfall: %s m/s" % [
		MathUtils.format_percentage((quality - 0.5) / 1.5 * 100.0, 0),
		MathUtils.format_percentage((avg_quality - 0.5) / 1.5 * 100.0, 0),
		MathUtils.format_number(decay_meters_per_sec)
	]
	
	if quality < 1.0:
		quality_info.add_theme_color_override("font_color", Color(1, 0.6, 0.4))
	elif quality > 1.0:
		quality_info.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
	else:
		quality_info.add_theme_color_override("font_color", Color(0.7, 0.9, 0.7))

func _update_globe() -> void:
	globe_canvas.queue_redraw()

func _update_close_up() -> void:
	var region = game_state.world_map.get_current_region()
	if region:
		close_up_region_label.text = "%s (Bauabschnitt)" % region.display_name
	
	var current = game_state.wall.current_region_meters
	var target = region.length_meters if region else 1
	var pct = current / target if target > 0 else 0
	
	if close_up_progress_bar and close_up_progress_bar.has_method("set_progress"):
		close_up_progress_bar.set_progress(pct)
	
	close_up_canvas.queue_redraw()

func refresh() -> void:
	update_progress()
	_update_region_info()
	_update_quality_info()
	
	if current_view == 0:
		_update_globe()
	else:
		_update_close_up()

# Custom drawing
func _draw_globe() -> void:
	if current_view != 0: return
	
	var center = globe_canvas.size / 2
	var radius = min(center.x, center.y) * 0.8
	
	# Draw globe background
	draw_circle(center, radius, Color(0.1, 0.2, 0.4, 0.8))
	draw_circle(center, radius, Color(0.3, 0.4, 0.6, 1), false, 2)
	
	# Draw continents (simplified)
	_draw_continents(center, radius)
	
	# Draw wall progress as ring
	var progress = game_state.get_wall_percentage() / 100.0
	var wall_radius = radius + 10
	
	# Background ring
	draw_arc(center, wall_radius, 0, 360, Color(0.2, 0.2, 0.3, 0.5), 8)
	
	# Progress ring
	if progress > 0:
		var color = Color(0.3, 0.8, 0.3, 1)
		var quality = game_state.wall.get_average_quality()
		if quality > 1.2:
			color = Color(1, 0.8, 0.2, 1)  # Gold for high quality
		elif quality < 0.8:
			color = Color(1, 0.4, 0.4, 1)  # Red for low quality
		
		draw_arc(center, wall_radius, -90, progress * 360, color, 8)
	
	# Progress text
	var font = get_theme_font("font", "Label")
	draw_string(font, center - Vector2(40, 0), "%s%%" % MathUtils.format_percentage(progress, 1), Color(1, 1, 1), 80)

func _draw_continents(center: Vector2, radius: float) -> void:
	# Simplified continent shapes
	var continents = [
		# Europe
		[center + Vector2(-radius * 0.3, -radius * 0.4), center + Vector2(-radius * 0.1, -radius * 0.3), center + Vector2(-radius * 0.2, -radius * 0.2)],
		# Asia
		[center + Vector2(radius * 0.1, -radius * 0.5), center + Vector2(radius * 0.5, -radius * 0.3), center + Vector2(radius * 0.4, radius * 0.1)],
		# Africa
		[center + Vector2(-radius * 0.1, radius * 0.1), center + Vector2(radius * 0.2, radius * 0.4), center + Vector2(-radius * 0.2, radius * 0.5)],
		# Americas
		[center + Vector2(-radius * 0.7, -radius * 0.3), center + Vector2(-radius * 0.5, radius * 0.5)],
	]
	
	for continent in continents:
		if continent.size() >= 3:
			draw_polygon(continent, [Color(0.2, 0.5, 0.2, 0.6)])
		elif continent.size() == 2:
			draw_line(continent[0], continent[1], Color(0.2, 0.5, 0.2, 0.6), 3)

func _draw_close_up() -> void:
	if current_view != 1: return
	
	var region = game_state.world_map.get_current_region()
	if not region: return
	
	var rect = close_up_canvas.get_rect()
	var wall_width = rect.size.x * 0.8
	var wall_height = 60
	var wall_x = (rect.size.x - wall_width) / 2
	var wall_y = (rect.size.y - wall_height) / 2
	
	# Background
	draw_rect(Rect2(wall_x, wall_y, wall_width, wall_height), Color(0.3, 0.25, 0.2, 1))
	
	# Built portion
	var progress = game_state.wall.current_region_meters / region.length_meters if region.length_meters > 0 else 0
	var built_width = wall_width * progress
	
	var quality = game_state.wall.wall_quality
	var color = Color(0.5, 0.4, 0.3, 1)
	if quality > 1.2:
		color = Color(0.7, 0.6, 0.3, 1)
	elif quality < 0.8:
		color = Color(0.4, 0.3, 0.2, 1)
	
	draw_rect(Rect2(wall_x, wall_y, built_width, wall_height), color)
	
	# Wall border
	draw_rect(Rect2(wall_x, wall_y, wall_width, wall_height), Color(0.2, 0.15, 0.1, 1), false, 2)
	
	# Workers (animated dots)
	var worker_count = 0
	for count in game_state.workers.worker_counts.values():
		worker_count += count
	
	var visible_workers = min(worker_count, 20)
	var time = Time.get_ticks_msec() / 1000.0
	
	for i in range(visible_workers):
		var x = wall_x + 20 + (i % 10) * 30 + sin(time * 2 + i) * 5
		var y = wall_y - 30 + (i / 10) * 25 + cos(time * 1.5 + i) * 3
		draw_circle(Vector2(x, y), 4, Color(0.8, 0.7, 0.5, 0.8))
	
	# Progress text
	var font = get_theme_font("font", "Label")
	var text = "%s / %s m (%s%%)" % [
		MathUtils.format_number(game_state.wall.current_region_meters),
		MathUtils.format_number(region.length_meters),
		MathUtils.format_percentage(progress * 100, 1)
	]
	draw_string(font, Vector2(wall_x, wall_y + wall_height + 10), text, Color(1, 1, 1))

# Override _draw
func _draw() -> void:
	if current_view == 0:
		_draw_globe()
	else:
		_draw_close_up()

func _process(delta: float) -> void:
	# Redraw for animations
	if current_view == 1:
		close_up_canvas.queue_redraw()
	else:
		globe_canvas.queue_redraw()