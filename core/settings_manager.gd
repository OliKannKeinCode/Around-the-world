extends RefCounted
class_name SettingsManager

var game_state: GameState

# Settings with defaults
var settings: Dictionary = {
	# Graphics
	"fullscreen": false,
	"vsync": true,
	"ui_scale": 1.0,
	"show_particles": true,
	"show_animations": true,
	"reduce_motion": false,
	
	# Audio
	"master_volume": 0.8,
	"music_volume": 0.7,
	"sfx_volume": 0.8,
	"mute_on_focus_loss": true,
	
	# Gameplay
	"game_speed": 1.0,
	"auto_save_interval": 60.0,
	"offline_progress": true,
	"background_tick_rate": 10,
	"confirm_purchases": true,
	"show_tooltips": true,
	"tooltip_delay": 0.5,
	
	# UI
	"language": "de",
	"number_format": "compact",  # compact, scientific
	"show_resource_rates": true,
	"compact_numbers_threshold": 1000,
	"scientific_notation_threshold": 1e15,
	"theme": "default",  # default, dark, high_contrast
	
	# Accessibility
	"high_contrast": false,
	"large_text": false,
	"screen_reader_mode": false,
	"keyboard_navigation": true,
	
	# Advanced
	"export_analytics": false,
	"debug_mode": false,
	"show_fps": false
}

# Available options for dropdowns
var available_languages: Array[String] = ["de", "en"]
var available_themes: Array[String] = ["default", "dark", "high_contrast"]
var available_number_formats: Array[String] = ["compact", "scientific"]

func initialize() -> void:
	_load_settings()
	_apply_settings()

func _load_settings() -> void:
	var file = FileAccess.open("user://settings.json", FileAccess.READ)
	if file:
		var json_string = file.get_as_text()
		file.close()
		var parse_result = JSON.parse_string(json_string)
		if parse_result:
			var loaded = parse_result
			for key in loaded:
				if settings.has(key):
					settings[key] = loaded[key]
	_apply_settings()

func save_settings() -> void:
	var file = FileAccess.open("user://settings.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(settings, "\t"))
		file.close()

func get_setting(key: String, default: Variant = null) -> Variant:
	return settings.get(key, default)

func set_setting(key: String, value: Variant) -> bool:
	if not settings.has(key):
		return false
	
	# Type validation
	var current = settings[key]
	if current.get_type() != value.get_type() and not (current.get_type() == TYPE_NIL):
		# Try to convert
		try:
			value = _convert_type(value, current.get_type())
		except:
			return false
	
	settings[key] = value
	_apply_setting(key, value)
	save_settings()
	return true

func _convert_type(value: Variant, target_type: int) -> Variant:
	match target_type:
		TYPE_BOOL: return bool(value)
		TYPE_INT: return int(value)
		TYPE_FLOAT: return float(value)
		TYPE_STRING: return str(value)
	return value

func _apply_settings() -> void:
	for key in settings:
		_apply_setting(key, settings[key])

func _apply_setting(key: String, value: Variant) -> void:
	match key:
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if value else DisplayServer.WINDOW_MODE_WINDOWED)
		"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if value else DisplayServer.VSYNC_DISABLED)
		"ui_scale":
			# Applied in UI theme
			pass
		"master_volume":
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(value))
		"music_volume":
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(value))
		"sfx_volume":
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(value))
		"mute_on_focus_loss":
			# Handled in main loop
			pass
		"game_speed":
			if game_state:
				game_state.set_game_speed(value)
		"auto_save_interval":
			if game_state and game_state.config:
				game_state.config.autosave_interval_seconds = value
		"background_tick_rate":
			if game_state and game_state.config:
				game_state.config.background_tick_rate = 1.0 / value
		"language":
			TranslationServer.set_locale(value)
		"theme":
			_apply_theme(value)
		"high_contrast":
			if value:
				_apply_theme("high_contrast")
		"large_text":
			# Would adjust theme font sizes
			pass
		"show_fps":
			# Handled in main scene
			pass

func _apply_theme(theme_name: String) -> void:
	# Load theme resource
	var theme_path = "res://ui/themes/%s.tres" % theme_name
	var theme = ResourceLoader.load(theme_path)
	if theme:
		# Apply to all UI nodes - would need reference to main scene
		pass

func linear_to_db(linear: float) -> float:
	if linear <= 0: return -80.0
	return 20.0 * log10(linear)

func db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)

func reset_to_defaults() -> void:
	settings = {
		"fullscreen": false,
		"vsync": true,
		"ui_scale": 1.0,
		"show_particles": true,
		"show_animations": true,
		"reduce_motion": false,
		"master_volume": 0.8,
		"music_volume": 0.7,
		"sfx_volume": 0.8,
		"mute_on_focus_loss": true,
		"game_speed": 1.0,
		"auto_save_interval": 60.0,
		"offline_progress": true,
		"background_tick_rate": 10,
		"confirm_purchases": true,
		"show_tooltips": true,
		"tooltip_delay": 0.5,
		"language": "de",
		"number_format": "compact",
		"show_resource_rates": true,
		"compact_numbers_threshold": 1000,
		"scientific_notation_threshold": 1e15,
		"theme": "default",
		"high_contrast": false,
		"large_text": false,
		"screen_reader_mode": false,
		"keyboard_navigation": true,
		"export_analytics": false,
		"debug_mode": false,
		"show_fps": false
	}
	_apply_settings()
	save_settings()

func get_all_settings() -> Dictionary:
	return settings.duplicate()

func serialize() -> Dictionary:
	return {
		"settings": settings
	}

func deserialize(data: Dictionary) -> void:
	settings = data.get("settings", settings)
	_apply_settings()