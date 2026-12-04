extends RefCounted
class_name AchievementManager

var game_state: GameState
var definitions: Dictionary = {}  # id -> AchievementDefinition
var unlocked: Dictionary = {}  # id -> {unlocked: bool, timestamp: float}
var progress: Dictionary = {}  # For tracking partial progress

func load_definitions() -> void:
	var resource = ResourceLoader.load("res://data/achievements.tres")
	if resource:
		for def in resource.definitions:
			definitions[def.id] = def
	else:
		_create_default_definitions()

func _create_default_definitions() -> void:
	# PROGRESS ACHIEVEMENTS
	var first_meter = AchievementDefinition.new()
	first_meter.id = "first_meter"
	first_meter.display_name = "Erster Meter"
	first_meter.description = "Baue deinen ersten Meter Mauer."
	first_meter.category = "progress"
	first_meter.condition = {"type": "wall_percentage", "value": 0.001}
	first_meter.reward = {"prestige": 1}
	first_meter.points = 5
	definitions["first_meter"] = first_meter
	
	var first_km = AchievementDefinition.new()
	first_km.id = "first_km"
	first_km.display_name = "Erster Kilometer"
	first_km.description = "Baue 1 km Mauer."
	first_km.category = "progress"
	first_km.condition = {"type": "wall_percentage", "value": 0.0025}
	first_km.reward = {"prestige": 5}
	first_km.points = 10
	definitions["first_km"] = first_km
	
	var ten_percent = AchievementDefinition.new()
	ten_percent.id = "ten_percent"
	ten_percent.display_name = "Ein Zehntel der Welt"
	ten_percent.description = "Erreiche 10% Mauerfortschritt."
	ten_percent.category = "progress"
	ten_percent.condition = {"type": "wall_percentage", "value": 10.0}
	ten_percent.reward = {"prestige": 20}
	ten_percent.points = 25
	definitions["ten_percent"] = ten_percent
	
	var fifty_percent = AchievementDefinition.new()
	fifty_percent.id = "fifty_percent"
	fifty_percent.display_name = "Halbe Welt"
	fifty_percent.description = "Erreiche 50% Mauerfortschritt."
	fifty_percent.category = "progress"
	fifty_percent.condition = {"type": "wall_percentage", "value": 50.0}
	fifty_percent.reward = {"prestige": 100}
	fifty_percent.points = 50
	definitions["fifty_percent"] = fifty_percent
	
	var first_completion = AchievementDefinition.new()
	first_completion.id = "first_completion"
	first_completion.display_name = "Mauer um die Welt"
	first_completion.description = "Vollende die Mauer einmal um den gesamten Planeten."
	first_completion.category = "progress"
	first_completion.condition = {"type": "wall_percentage", "value": 100.0}
	first_completion.reward = {"prestige": 500, "permanent_bonus": ["completion_badge"]}
	first_completion.points = 100
	definitions["first_completion"] = first_completion
	
	# STRATEGY ACHIEVEMENTS
	var craft_master = AchievementDefinition.new()
	craft_master.id = "craft_master"
	craft_master.display_name = "Meisterhandwerker"
	craft_master.description = "Schließe den Handwerks-Pfad ab."
	craft_master.category = "strategy"
	craft_master.condition = {"type": "path_completed", "path": "craft"}
	craft_master.reward = {"prestige": 100, "permanent_bonus": ["craft_mastery"]}
	craft_master.points = 50
	definitions["craft_master"] = craft_master
	
	var industry_master = AchievementDefinition.new()
	industry_master.id = "industry_master"
	industry_master.display_name = "Industriemagnat"
	industry_master.description = "Schließe den Industrie-Pfad ab."
	industry_master.category = "strategy"
	industry_master.condition = {"type": "path_completed", "path": "industry"}
	industry_master.reward = {"prestige": 100, "permanent_bonus": ["industry_mastery"]}
	industry_master.points = 50
	definitions["industry_master"] = industry_master
	
	var trade_master = AchievementDefinition.new()
	trade_master.id = "trade_master"
	trade_master.display_name = "Handelsfürst"
	trade_master.description = "Schließe den Handels-Pfad ab."
	trade_master.category = "strategy"
	trade_master.condition = {"type": "path_completed", "path": "trade"}
	trade_master.reward = {"prestige": 100, "permanent_bonus": ["trade_mastery"]}
	trade_master.points = 50
	definitions["trade_master"] = trade_master
	
	var tech_master = AchievementDefinition.new()
	tech_master.id = "tech_master"
	tech_master.display_name = "Technologiepionier"
	tech_master.description = "Schließe den Technologie-Pfad ab."
	tech_master.category = "strategy"
	tech_master.condition = {"type": "path_completed", "path": "tech"}
	tech_master.reward = {"prestige": 100, "permanent_bonus": ["tech_mastery"]}
	tech_master.points = 50
	definitions["tech_master"] = tech_master
	
	var hybrid_master = AchievementDefinition.new()
	hybrid_master.id = "hybrid_master"
	hybrid_master.display_name = "Brückenbauer"
	hybrid_master.description = "Kombiniere zwei Pfade erfolgreich."
	hybrid_master.category = "strategy"
	hybrid_master.condition = {"type": "custom", "script": "_check_hybrid_completion"}
	hybrid_master.reward = {"prestige": 150, "permanent_bonus": ["hybrid_mastery"]}
	hybrid_master.points = 75
	definitions["hybrid_master"] = hybrid_master
	
	# BUILDING ACHIEVEMENTS
	var quarry_100 = AchievementDefinition.new()
	quarry_100.id = "quarry_100"
	quarry_100.display_name = "Steinbruchkönig"
	quarry_100.description = "Besitze 100 Steinbrüche."
	quarry_100.category = "progress"
	quarry_100.condition = {"type": "building_count", "building": "quarry", "value": 100}
	quarry_100.reward = {"prestige": 50}
	quarry_100.points = 25
	definitions["quarry_100"] = quarry_100
	
	var factory_50 = AchievementDefinition.new()
	factory_50.id = "factory_50"
	factory_50.display_name = "Fabriktycoon"
	factory_50.description = "Besitze 50 Fabriken."
	factory_50.category = "progress"
	factory_50.condition = {"type": "building_count", "building": "factory", "value": 50}
	factory_50.reward = {"prestige": 100}
	factory_50.points = 30
	definitions["factory_50"] = factory_50
	
	# WORKER ACHIEVEMENTS
	var robot_army = AchievementDefinition.new()
	robot_army.id = "robot_army"
	robot_army.display_name = "Roboterarmee"
	robot_army.description = "Stelle 1000 Roboter ein."
	robot_army.category = "progress"
	robot_army.condition = {"type": "worker_count", "worker": "robot", "value": 1000}
	robot_army.reward = {"prestige": 200}
	robot_army.points = 50
	definitions["robot_army"] = robot_army
	
	var master_builders = AchievementDefinition.new()
	master_builders.id = "master_builders"
	master_builders.display_name = "Die Baumeister"
	master_builders.description = "Stelle 10 Baumeister ein."
	master_builders.category = "progress"
	master_builders.condition = {"type": "worker_count", "worker": "master_builder", "value": 10}
	master_builders.reward = {"prestige": 50}
	master_builders.points = 20
	definitions["master_builders"] = master_builders
	
	# RESOURCE ACHIEVEMENTS
	var billion_stone = AchievementDefinition.new()
	billion_stone.id = "billion_stone"
	billion_stone.display_name = "Eine Milliarde Stein"
	billion_stone.description = "Sammle insgesamt 1 Milliarde Stein."
	billion_stone.category = "progress"
	billion_stone.condition = {"type": "resource_total", "resource": "stone", "value": 1000000000}
	billion_stone.reward = {"prestige": 50}
	billion_stone.points = 25
	definitions["billion_stone"] = billion_stone
	
	var million_gold = AchievementDefinition.new()
	million_gold.id = "million_gold"
	million_gold.display_name = "Goldreserven"
	million_gold.description = "Sammle insgesamt 1 Million Gold."
	million_gold.category = "progress"
	million_gold.condition = {"type": "resource_total", "resource": "gold", "value": 1000000}
	million_gold.reward = {"prestige": 100}
	million_gold.points = 30
	definitions["million_gold"] = million_gold
	
	# DYNASTY ACHIEVEMENTS
	var second_dynasty = AchievementDefinition.new()
	second_dynasty.id = "second_dynasty"
	second_dynasty.display_name = "Zweite Dynastie"
	second_dynasty.description = "Starte deine zweite Dynastie."
	second_dynasty.category = "progress"
	second_dynasty.condition = {"type": "dynasty_count", "value": 2}
	second_dynasty.reward = {"prestige": 50}
	second_dynasty.points = 20
	definitions["second_dynasty"] = second_dynasty
	
	var tenth_dynasty = AchievementDefinition.new()
	tenth_dynasty.id = "tenth_dynasty"
	tenth_dynasty.display_name = "Zehnte Dynastie"
	tenth_dynasty.description = "Starte deine zehnte Dynastie."
	tenth_dynasty.category = "progress"
	tenth_dynasty.condition = {"type": "dynasty_count", "value": 10}
	tenth_dynasty.reward = {"prestige": 500}
	tenth_dynasty.points = 100
	definitions["tenth_dynasty"] = tenth_dynasty
	
	# PLANET ACHIEVEMENTS
	var moon_landing = AchievementDefinition.new()
	moon_landing.id = "moon_landing"
	moon_landing.display_name = "Mondlandung"
	moon_landing.description = "Erreiche den Mond."
	moon_landing.category = "progress"
	moon_landing.condition = {"type": "planet_reached", "planet": "moon"}
	moon_landing.reward = {"prestige": 200}
	moon_landing.points = 50
	definitions["moon_landing"] = moon_landing
	
	var mars_colonist = AchievementDefinition.new()
	mars_colonist.id = "mars_colonist"
	mars_colonist.display_name = "Marskolonist"
	mars_colonist.description = "Erreiche den Mars."
	mars_colonist.category = "progress"
	mars_colonist.condition = {"type": "planet_reached", "planet": "mars"}
	mars_colonist.reward = {"prestige": 500}
	mars_colonist.points = 75
	definitions["mars_colonist"] = mars_colonist
	
	# HIDDEN/FUN ACHIEVEMENTS
	var clicker = AchievementDefinition.new()
	clicker.id = "clicker"
	clicker.display_name = "Klickmeister"
	clicker.description = "Klicke 10.000 Mal auf die Mauer."
	clicker.category = "fun"
	clicker.condition = {"type": "click_count", "value": 10000}
	clicker.reward = {"prestige": 10, "cosmetic": "golden_hammer"}
	clicker.hidden = true
	clicker.points = 10
	definitions["clicker"] = clicker
	
	var idle_player = AchievementDefinition.new()
	idle_player.id = "idle_player"
	idle_player.display_name = "Echter Idle-Spieler"
	idle_player.description = "Spiele 24 Stunden ohne zu klicken."
	idle_player.category = "hidden"
	idle_player.condition = {"type": "custom", "script": "_check_idle_24h"}
	idle_player.reward = {"prestige": 100, "cosmetic": "sleeping_worker"}
	idle_player.hidden = true
	idle_player.points = 25
	definitions["idle_player"] = idle_player
	
	var quality_perfectionist = AchievementDefinition.new()
	quality_perfectionist.id = "quality_perfectionist"
	quality_perfectionist.display_name = "Perfektionist"
	quality_perfectionist.description = "Erreiche durchschnittliche Mauerqualität von 1.9+."
	quality_perfectionist.category = "strategy"
	quality_perfectionist.condition = {"type": "quality_average", "value": 1.9}
	quality_perfectionist.reward = {"prestige": 200, "permanent_bonus": ["quality_mastery"]}
	quality_perfectionist.points = 50
	definitions["quality_perfectionist"] = quality_perfectionist
	
	var negative_gold = AchievementDefinition.new()
	negative_gold.id = "negative_gold"
	negative_gold.display_name = "Schuldenberg"
	negative_gold.description = "Habe -1.000.000 Gold (durch Events/Entscheidungen)."
	negative_gold.category = "fun"
	negative_gold.condition = {"type": "custom", "script": "_check_negative_gold"}
	negative_gold.reward = {"cosmetic": "debt_certificate"}
	negative_gold.hidden = true
	negative_gold.points = 15
	definitions["negative_gold"] = negative_gold
	
	var ancient_wall = AchievementDefinition.new()
	ancient_wall.id = "ancient_wall"
	ancient_wall.display_name = "Antike Geheimnisse"
	ancient_wall.description = "Finde die versteckte Ruine in der Wüste."
	ancient_wall.category = "hidden"
	ancient_wall.condition = {"type": "event_triggered", "event": "ancient_ruins"}
	ancient_wall.reward = {"prestige": 100, "permanent_bonus": ["ancient_knowledge"]}
	ancient_wall.hidden = true
	ancient_wall.points = 30
	definitions["ancient_wall"] = ancient_wall

func initialize() -> void:
	unlocked.clear()
	progress.clear()
	for id in definitions:
		unlocked[id] = {"unlocked": false, "timestamp": 0.0}

func check_achievements() -> void:
	for ach_id in definitions:
		if unlocked[ach_id].unlocked:
			continue
		
		var def = definitions[ach_id]
		if def.check_condition(game_state):
			_unlock(ach_id)

func _unlock(ach_id: String) -> void:
	unlocked[ach_id] = {"unlocked": true, "timestamp": game_state.game_time}
	
	var def = definitions[ach_id]
	
	# Grant rewards
	if def.reward.has("prestige"):
		game_state.resources["prestige"] = MathUtils.safe_add(game_state.resources.get("prestige", 0), def.reward["prestige"])
		game_state.emit_signal("resource_changed", "prestige", 0, game_state.resources["prestige"])
	
	if def.reward.has("permanent_bonus"):
		for bonus in def.reward["permanent_bonus"]:
			game_state.modifiers.add_permanent_modifier(bonus, 1.0)
	
	if def.reward.has("cosmetic"):
		game_state.statistics.cosmetics_unlocked.append(def.reward["cosmetic"])
	
	game_state.emit_signal("achievement_unlocked", ach_id)
	game_state.statistics.achievements_unlocked += 1

func is_unlocked(ach_id: String) -> bool:
	return unlocked.get(ach_id, {"unlocked": false}).unlocked

func get_progress(ach_id: String) -> float:
	var def = definitions.get(ach_id)
	if not def: return 0.0
	if unlocked.get(ach_id, {"unlocked": false}).unlocked:
		return 1.0
	
	# Calculate progress for known types
	var cond = def.condition
	var cond_type = cond.get("type", "")
	
	match cond_type:
		"wall_percentage":
			return min(1.0, game_state.get_wall_percentage() / cond.get("value", 1))
		"resource_total":
			var total = game_state.statistics.total_resources_gained.get(cond.get("resource"), 0)
			return min(1.0, total / cond.get("value", 1))
		"building_count":
			var count = game_state.buildings.get_total_count(cond.get("building"))
			return min(1.0, count / cond.get("value", 1))
		"worker_count":
			var count = game_state.workers.get_total_count(cond.get("worker"))
			return min(1.0, count / cond.get("value", 1))
		"dynasty_count":
			return min(1.0, game_state.prestige.dynasty_count / cond.get("value", 1))
		"click_count":
			return min(1.0, game_state.statistics.total_clicks / cond.get("value", 1))
		"playtime":
			return min(1.0, game_state.game_time / cond.get("value", 1))
		"quality_average":
			return min(1.0, game_state.wall.get_average_quality() / cond.get("value", 1))
	
	return 0.0

func get_all_achievements() -> Array[Dictionary]:
	var result = []
	for ach_id in definitions:
		var def = definitions[ach_id]
		var unlock_data = unlocked.get(ach_id, {"unlocked": false, "timestamp": 0})
		result.append({
			"id": ach_id,
			"name": def.display_name,
			"description": def.description,
			"category": def.category,
			"points": def.points,
			"hidden": def.hidden,
			"unlocked": unlock_data.unlocked,
			"timestamp": unlock_data.timestamp,
			"progress": get_progress(ach_id),
			"reward_desc": def.get_reward_description()
		})
	return result

func _check_hybrid_completion(game_state) -> bool:
	# Check if player has two path commitment techs via hybrid
	var hybrid_techs = ["industrial_craftsmanship", "tech_enhanced_trade", "sustainable_industry"]
	for tech in hybrid_techs:
		if game_state.technology.has_researched(tech):
			return true
	return false

func _check_idle_24h(game_state) -> bool:
	return game_state.statistics.time_without_clicks >= 86400

func _check_negative_gold(game_state) -> bool:
	return game_state.statistics.min_gold_reached <= -1000000

func serialize() -> Dictionary:
	return {
		"unlocked": unlocked
	}

func deserialize(data: Dictionary) -> void:
	unlocked = data.get("unlocked", {})
	for id in definitions:
		if not unlocked.has(id):
			unlocked[id] = {"unlocked": false, "timestamp": 0.0}