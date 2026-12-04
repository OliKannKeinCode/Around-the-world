extends ScrollContainer
class_name SettingsTab

@onready var fullscreen_check = %FullscreenCheck
@onready var vsync_check = %VSyncCheck
@onready var ui_scale_slider = %UIScaleSlider
@onready var ui_scale_label = %UIScaleLabel
@onready var particles_check = %ParticlesCheck
@onready var animations_check = %AnimationsCheck
@onready var master_volume_slider = %MasterVolumeSlider
@onready var master_volume_label = %MasterVolumeLabel
@onready var music_volume_slider = %MusicVolumeSlider
@onready var music_volume_label = %MusicVolumeLabel
@onready var sfx_volume_slider = %SFXVolumeSlider
@onready var sfx_volume_label = %SFXVolumeLabel
@onready var auto_save_slider = %AutoSaveSlider
@onready var auto_save_label = %AutoSaveLabel
@onready var offline_progress_check = %OfflineProgressCheck
@onready var background_fps_slider = %BackgroundFPSSlider
@onready var background_fps_label = %BackgroundFPSLabel
@onready var language_option = %LanguageOption
@onready var theme_option = %ThemeOption
@onready var reset_button = %ResetButton

var game_state: GameState

func _ready() -> void:
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	vsync_check.toggled.connect(_on_vsync_toggled)
	ui_scale_slider.value_changed.connect(_on_ui_scale_changed)
	particles_check.toggled.connect(_on_particles_toggled)
	animations_check.toggled.connect(_on_animations_toggled)
	master_volume_slider.value_changed.connect(_on_master_volume_changed)
	music_volume_slider.value_changed.connect(_on_music_volume_changed)
	sfx_volume_slider.value_changed.connect(_on_sfx_volume_changed)
	auto_save_slider.value_changed.connect(_on_auto_save_changed)
	offline_progress_check.toggled.connect(_on_offline_progress_toggled)
	background_fps_slider.value_changed.connect(_on_background_fps_changed)
	language_option.item_selected.connect(_on_language_changed)
	theme_option.item_selected.connect(_on_theme_changed)
	reset_button.pressed.connect(_on_reset_pressed)

func initialize(gs: GameState) -> void:
	game_state = gs
	_load_current_settings()

func _load_current_settings() -> void:
	var settings = game_state.settings.get_all_settings()
	
	fullscreen_check.button_pressed = settings.get("fullscreen", false)
	vsync_check.button_pressed = settings.get("vsync", true)
	ui_scale_slider.value = settings.get("ui_scale", 1.0)
	_on_ui_scale_changed(ui_scale_slider.value)
	particles_check.button_pressed = settings.get("show_particles", true)
	animations_check.button_pressed = settings.get("show_animations", true)
	master_volume_slider.value = settings.get("master_volume", 0.8)
	_on_master_volume_changed(master_volume_slider.value)
	music_volume_slider.value = settings.get("music_volume", 0.7)
	_on_music_volume_changed(music_volume_slider.value)
	sfx_volume_slider.value = settings.get("sfx_volume", 0.8)
	_on_sfx_volume_changed(sfx_volume_slider.value)
	auto_save_slider.value = settings.get("auto_save_interval", 60.0)
	_on_auto_save_changed(auto_save_slider.value)
	offline_progress_check.button_pressed = settings.get("offline_progress", true)
	background_fps_slider.value = settings.get("background_tick_rate", 10.0)
	_on_background_fps_changed(background_fps_slider.value)
	
	var lang = settings.get("language", "de")
	language_option.selected = 0 if lang == "de" else 1
	
	var theme = settings.get("theme", "default")
	theme_option.selected = {"default": 0, "dark": 1, "high_contrast": 2}.get(theme, 0)

func _on_fullscreen_toggled(pressed: bool) -> void:
	game_state.settings.set_setting("fullscreen", pressed)

func _on_vsync_toggled(pressed: bool) -> void:
	game_state.settings.set_setting("vsync", pressed)

func _on_ui_scale_changed(value: float) -> void:
	ui_scale_label.text = "UI-Skalierung: %d%%" % int(value * 100)
	game_state.settings.set_setting("ui_scale", value)

func _on_particles_toggled(pressed: bool) -> void:
	game_state.settings.set_setting("show_particles", pressed)

func _on_animations_toggled(pressed: bool) -> void:
	game_state.settings.set_setting("show_animations", pressed)

func _on_master_volume_changed(value: float) -> void:
	master_volume_label.text = "Hauptlautstärke: %d%%" % int(value * 100)
	game_state.settings.set_setting("master_volume", value)

func _on_music_volume_changed(value: float) -> void:
	music_volume_label.text = "Musik: %d%%" % int(value * 100)
	game_state.settings.set_setting("music_volume", value)

func _on_sfx_volume_changed(value: float) -> void:
	sfx_volume_label.text = "Soundeffekte: %d%%" % int(value * 100)
	game_state.settings.set_setting("sfx_volume", value)

func _on_auto_save_changed(value: float) -> void:
	auto_save_label.text = "Autospeichern alle: %ds" % int(value)
	game_state.settings.set_setting("auto_save_interval", value)

func _on_offline_progress_toggled(pressed: bool) -> void:
	game_state.settings.set_setting("offline_progress", pressed)

func _on_background_fps_changed(value: float) -> void:
	background_fps_label.text = "Hintergrund-FPS: %d" % int(value)
	game_state.settings.set_setting("background_tick_rate", value)

func _on_language_changed(idx: int) -> void:
	var lang = "de" if idx == 0 else "en"
	game_state.settings.set_setting("language", lang)

func _on_theme_changed(idx: int) -> void:
	var themes = ["default", "dark", "high_contrast"]
	game_state.settings.set_setting("theme", themes[idx])

func _on_reset_pressed() -> void:
	game_state.settings.reset_to_defaults()
	_load_current_settings()

func on_tab_selected() -> void:
	_load_current_settings()