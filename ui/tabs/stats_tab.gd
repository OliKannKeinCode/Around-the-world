extends ScrollContainer
class_name StatsTab

@onready var session_playtime = %SessionPlaytime
@onready var session_wall_built = %SessionWallBuilt
@onready var session_clicks = %SessionClicks
@onready var lifetime_playtime = %LifetimePlaytime
@onready var lifetime_wall_built = %LifetimeWallBuilt
@onready var lifetime_dynasties = %LifetimeDynasties
@onready var lifetime_prestige = %LifetimePrestige
@onready var lifetime_achievements = %LifetimeAchievements

var game_state: GameState

func _ready() -> void:
	pass

func initialize(gs: GameState) -> void:
	game_state = gs

func refresh() -> void:
	var session = game_state.statistics.get_session_summary()
	var lifetime = game_state.statistics.get_lifetime_summary()
	
	session_playtime.text = "Spielzeit: %s" % MathUtils.format_time(session["playtime"])
	session_wall_built.text = "Mauer gebaut: %s m" % MathUtils.format_number(session["wall_built"])
	session_clicks.text = "Klicks: %d" % session["clicks"]
	
	lifetime_playtime.text = "Gesamtspielzeit: %s" % MathUtils.format_time(lifetime["total_playtime"])
	lifetime_wall_built.text = "Gesamtmauer: %s m" % MathUtils.format_number(lifetime["total_wall_built"])
	lifetime_dynasties.text = "Dynastien: %d" % lifetime["dynasties"]
	lifetime_prestige.text = "Gesamtruhm: %s" % MathUtils.format_number(lifetime["total_prestige"])
	lifetime_achievements.text = "Erfolge: %d" % lifetime["achievements"]

func on_tab_selected() -> void:
	refresh()