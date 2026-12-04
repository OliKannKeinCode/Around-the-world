extends RefCounted
class_name EventManager

var game_state: GameState
var definitions: Dictionary = {}  # id -> EventDefinition
var active_events: Array[Dictionary] = []  # Currently showing events
var last_triggered: Dictionary = {}  # event_id -> game_time
var event_history: Array[Dictionary] = []
var event_cooldowns: Dictionary = {}  # event_id -> remaining cooldown

func load_definitions() -> void:
	var resource = ResourceLoader.load("res://data/events.tres")
	if resource:
		for def in resource.definitions:
			definitions[def.id] = def
	else:
		_create_default_definitions()

func _create_default_definitions() -> void:
	# Random Events
	var weather = EventDefinition.new()
	weather.id = "weather_storm"
	weather.display_name = "Sturm"
	weather.description = "Ein heftiger Sturm zieht auf und beschädigt die Mauer."
	weather.category = "random"
	weather.weight = 10.0
	weather.cooldown = 600.0
	weather.options = [
		{"text": "Reparieren (kostet Ressourcen)", "requirements": {"stone": 100, "mortar": 50, "wood": 20}, "effects": [{"type": "resource", "target": "stone", "value": -100}, {"type": "resource", "target": "mortar", "value": -50}, {"type": "resource", "target": "wood", "value": -20}, {"type": "wall", "value": 1000}], "flavor_text": "Die Arbeiter flicken die Schäden notdürftig."},
		{"text": "Abwarten (Mauer verliert Meter)", "requirements": {}, "effects": [{"type": "wall", "value": -500}], "flavor_text": "Der Sturm reißt Lücken in die Mauer."},
		{"text": "Opfern (Arbeiter moral sinkt)", "requirements": {}, "effects": [{"type": "morale", "value": -0.2}, {"type": "wall", "value": 500}], "flavor_text": "Die Arbeiter arbeiten bis zur Erschöpfung."}
	]
	definitions["weather_storm"] = weather
	
	var bandits = EventDefinition.new()
	bandits.id = "bandits"
	bandits.display_name = "Banditenüberfall"
	bandits.description = "Banditen greifen eine Karawane an."
	bandits.category = "random"
	bandits.weight = 5.0
	bandits.cooldown = 900.0
	bandits.options = [
		{"text": "Bezahlen (Gold verlieren)", "requirements": {"gold": 500}, "effects": [{"type": "resource", "target": "gold", "value": -500}], "flavor_text": "Die Banditen ziehen mit der Beute ab."},
		{"text": "Kämpfen (Arbeiter verlieren, aber Beute machen)", "requirements": {"laborer": 5}, "effects": [{"type": "worker_count", "target": "laborer", "value": -5}, {"type": "resource", "target": "gold", "value": 1000}, {"type": "resource", "target": "stone", "value": 200}], "flavor_text": "Ein harter Kampf, aber die Beute lohnt sich."},
		{"text": "Verhandeln (Diplomatie)", "requirements": {}, "effects": [{"type": "resource", "target": "gold", "value": -200}, {"type": "resource", "target": "food", "value": -100}], "flavor_text": "Ein friedlicher Handel wird arrangiert."}
	]
	definitions["bandits"] = bandits
	
	var merchant = EventDefinition.new()
	merchant.id = "traveling_merchant"
	merchant.display_name = "Wanderhändler"
	merchant.description = "Ein Händler bietet seltene Waren an."
	merchant.category = "opportunity"
	merchant.weight = 3.0
	merchant.cooldown = 1200.0
	merchant.options = [
		{"text": "Stein kaufen (Gold -> Stein)", "requirements": {"gold": 1000}, "effects": [{"type": "resource", "target": "gold", "value": -1000}, {"type": "resource", "target": "stone", "value": 5000}], "flavor_text": "Guter Preis für Qualitätsstein."},
		{"text": "Baupläne kaufen (Gold -> Wissen)", "requirements": {"gold": 2000}, "effects": [{"type": "resource", "target": "gold", "value": -2000}, {"type": "resource", "target": "knowledge", "value": 500}], "flavor_text": "Geheime Techniken wechseln den Besitzer."},
		{"text": "Ablehnen", "requirements": {}, "effects": [], "flavor_text": "Der Händler zieht weiter."}
	]
	definitions["traveling_merchant"] = merchant
	
	var emperor = EventDefinition.new()
	emperor.id = "emperor_inspection"
	emperor.display_name = "Kaiserinspektion"
	emperor.description = "Der Kaiser inspiziert die Mauer persönlich."
	emperor.category = "crisis"
	emperor.weight = 1.0
	emperor.cooldown = 3600.0
	emperor.min_wall_percent = 25.0
	emperor.options = [
		{"text": "Prunkvoll empfangen (Gold, Ruhm)", "requirements": {"gold": 5000, "food": 1000}, "effects": [{"type": "resource", "target": "gold", "value": -5000}, {"type": "resource", "target": "food", "value": -1000}, {"type": "resource", "target": "prestige", "value": 100}, {"type": "modifier", "target": "imperial_favor", "value": 1.0, "duration": 3600}], "flavor_text": "Der Kaiser ist beeindruckt und gewährt Gunst."},
		{"text": "Bescheiden präsentieren (Wissen, Qualität)", "requirements": {"knowledge": 500}, "effects": [{"type": "resource", "target": "knowledge", "value": -500}, {"type": "quality", "value": 0.2}, {"type": "modifier", "target": "imperial_favor", "value": 0.5, "duration": 3600}], "flavor_text": "Der Kaiser lobt die handwerkliche Qualität."},
		{"text": "Verstecken (Strafe)", "requirements": {}, "effects": [{"type": "modifier", "target": "imperial_wrath", "value": 1.0, "duration": 7200}, {"type": "resource", "target": "gold", "value": -1000}], "flavor_text": "Der Kaiser ist erzürnt über die Missachtung."}
	]
	definitions["emperor_inspection"] = emperor
	
	# Region-specific events
	var avalanche = EventDefinition.new()
	avalanche.id = "avalanche"
	avalanche.display_name = "Lawine"
	avalanche.description = "Eine Lawine verschüttet einen Mauerabschnitt in den Bergen."
	avalanche.category = "region"
	avalanche.weight = 8.0
	avalanche.cooldown = 1200.0
	avalanche.conditions = {"region": "alps_mountains"}
	avalanche.options = [
		{"text": "Aushubarbeiten (Stein, Zeit)", "requirements": {"stone": 500, "laborer": 10}, "effects": [{"type": "resource", "target": "stone", "value": -500}, {"type": "worker_count", "target": "laborer", "value": -10}, {"type": "wall", "value": 2000}], "flavor_text": "Die Arbeiter graben die Mauer frei."},
		{"text": "Umleitung bauen (Holz, länger)", "requirements": {"wood": 1000}, "effects": [{"type": "resource", "target": "wood", "value": -1000}, {"type": "wall", "value": 1000}], "flavor_text": "Eine Umgehung wird errichtet."}
	]
	definitions["avalanche"] = avalanche
	
	var sandstorm = EventDefinition.new()
	sandstorm.id = "sandstorm"
	sandstorm.display_name = "Sandsturm"
	sandstorm.description = "Ein Sandsturm bedeckt die Mauer in der Wüste."
	sandstorm.category = "region"
	sandstorm.weight = 10.0
	sandstorm.cooldown = 900.0
	sandstorm.conditions = {"region": "sahara_desert"}
	sandstorm.options = [
		{"text": "Abwarten (Verlust)", "requirements": {}, "effects": [{"type": "wall", "value": -1000}], "flavor_text": "Der Sand füllt die Ritzen."},
		{"text": "Schutzmauer errichten (Stein, Holz)", "requirements": {"stone": 300, "wood": 200}, "effects": [{"type": "resource", "target": "stone", "value": -300}, {"type": "resource", "target": "wood", "value": -200}, {"type": "wall", "value": 500}], "flavor_text": "Eine Windschutzmauer bewahrt den Fortschritt."}
	]
	definitions["sandstorm"] = sandstorm
	
	# Path-specific events
	var guild_strike = EventDefinition.new()
	guild_strike.id = "guild_strike"
	guild_strike.display_name = "Zunftstreik"
	guild_strike.description = "Die Handwerkszünfte streiken für bessere Bedingungen."
	guild_strike.category = "path"
	guild_strike.weight = 5.0
	guild_strike.cooldown = 1800.0
	guild_strike.conditions = {"path": "craft"}
	guild_strike.options = [
		{"text": "Forderungen erfüllen (Gold, Moral +)", "requirements": {"gold": 2000}, "effects": [{"type": "resource", "target": "gold", "value": -2000}, {"type": "morale", "value": 0.3}], "flavor_text": "Die Zünfte sind zufrieden, die Arbeit ruht nicht."},
		{"text": "Streik brechen (Moral -, Produktion +)", "requirements": {}, "effects": [{"type": "morale", "value": -0.5}, {"type": "modifier", "target": "craft_production", "value": 1.5, "duration": 3600}], "flavor_text": "Harte Hand, aber die Mauer wächst schneller."}
	]
	definitions["guild_strike"] = guild_strike
	
	var factory_accident = EventDefinition.new()
	factory_accident.id = "factory_accident"
	factory_accident.display_name = "Fabrikunfall"
	factory_accident.description = "Ein schwerer Unfall in den Fabriken fordert Opfer."
	factory_accident.category = "path"
	factory_accident.weight = 4.0
	factory_accident.cooldown = 1800.0
	factory_accident.conditions = {"path": "industry"}
	factory_accident.options = [
		{"text": "Sicherheit investieren (Gold, Wissen, Verschmutzung -)", "requirements": {"gold": 5000, "knowledge": 200}, "effects": [{"type": "resource", "target": "gold", "value": -5000}, {"type": "resource", "target": "knowledge", "value": -200}, {"type": "modifier", "target": "pollution", "value": -2.0}], "flavor_text": "Neue Sicherheitsstandards werden eingeführt."},
		{"text": "Produktion priorisieren (Moral -, Verschmutzung +)", "requirements": {}, "effects": [{"type": "morale", "value": -0.3}, {"type": "modifier", "target": "pollution", "value": 3.0}, {"type": "modifier", "target": "factory_output", "value": 1.3, "duration": 3600}], "flavor_text": "Die Räder drehen sich weiter, der Qualm wird dichter."}
	]
	definitions["factory_accident"] = factory_accident
	
	var market_crash = EventDefinition.new()
	market_crash.id = "market_crash"
	market_crash.display_name = "Börsencrash"
	market_crash.description = "Die Preise für Handelsgüter stürzen ab."
	market_crash.category = "path"
	market_crash.weight = 4.0
	market_crash.cooldown = 1800.0
	market_crash.conditions = {"path": "trade"}
	market_crash.options = [
		{"text": "Shorten (Wissen, Gold +)", "requirements": {"knowledge": 500}, "effects": [{"type": "resource", "target": "knowledge", "value": -500}, {"type": "resource", "target": "gold", "value": 10000}], "flavor_text": "Wer den Crash vorhersieht, wird reich."},
		{"text": "Halten (Gold -, Geduld)", "requirements": {}, "effects": [{"type": "resource", "target": "gold", "value": -5000}, {"type": "modifier", "target": "trade_efficiency", "value": 1.5, "duration": 7200}], "flavor_text": "Langfristig erholt sich der Markt."},
		{"text": "Panikverkauf (Gold --)", "requirements": {}, "effects": [{"type": "resource", "target": "gold", "value": -20000}], "flavor_text": "Verluste realisieren, bevor es schlimmer wird."}
	]
	definitions["market_crash"] = market_crash
	
	var ai_bug = EventDefinition.new()
	ai_bug.id = "ai_bug"
	ai_bug.display_name = "KI-Fehler"
	ai_bug.description = "Ein Softwarefehler lässt Roboter unkontrolliert arbeiten."
	ai_bug.category = "path"
	ai_bug.weight = 3.0
	ai_bug.cooldown = 1800.0
	ai_bug.conditions = {"path": "tech"}
	ai_bug.options = [
		{"text": "Patch deployen (Wissen, kurz Pause)", "requirements": {"knowledge": 1000}, "effects": [{"type": "resource", "target": "knowledge", "value": -1000}, {"type": "modifier", "target": "automation_efficiency", "value": 0.0, "duration": 300}], "flavor_text": "Systemneustart, alles läuft wieder rund."},
		{"text": "Laufen lassen (Ressourcen +, Chaos)", "requirements": {}, "effects": [{"type": "resource", "target": "stone", "value": 5000}, {"type": "resource", "target": "wood", "value": 3000}, {"type": "modifier", "target": "chaos", "value": 1.0, "duration": 1800}], "flavor_text": "Die Roboter bauen wild drauflos - manchmal nützlich."}
	]
	definitions["ai_bug"] = ai_bug

func initialize() -> void:
	active_events.clear()
	last_triggered.clear()
	event_history.clear()
	event_cooldowns.clear()

func check_events() -> void:
	# Update cooldowns
	var current_time = game_state.game_time
	for event_id in event_cooldowns:
		event_cooldowns[event_id] -= game_state.config.tick_rate
		if event_cooldowns[event_id] <= 0:
			event_cooldowns.erase(event_id)
	
	# Check for new events (low chance per tick)
	var rng = game_state.rng
	if rng.randi() / float(rng.RAND_MAX) > game_state.config.base_event_chance_per_minute * game_state.config.tick_rate:
		return
	
	# Collect eligible events
	var eligible = []
	var total_weight = 0.0
	for event_id in definitions:
		var def = definitions[event_id]
		if def.can_trigger(game_state) and not event_cooldowns.has(event_id):
			eligible.append(def)
			total_weight += def.weight
	
	if eligible.is_empty():
		return
	
	# Weighted random selection
	var roll = rng.randi() % int(total_weight)
	var accumulated = 0.0
	var selected: EventDefinition = null
	for def in eligible:
		accumulated += def.weight
		if roll < accumulated:
			selected = def
			break
	
	if selected:
		_trigger_event(selected)

func _trigger_event(def: EventDefinition) -> void:
	var event_instance = {
		"id": def.id,
		"name": def.display_name,
		"description": def.description,
		"options": def.get_available_options(game_state),
		"flavor_texts": {},
		"timestamp": game_state.game_time
	}
	
	for i in range(def.options.size()):
		var opt = def.options[i]
		event_instance.flavor_texts[str(i)] = opt.flavor_text
	
	active_events.append(event_instance)
	last_triggered[def.id] = game_state.game_time
	event_cooldowns[def.id] = def.cooldown
	
	game_state.emit_signal("event_triggered", def.id)

func choose_option(event_id: String, option_index: int) -> bool:
	# Find active event
	var event_idx = -1
	for i in range(active_events.size()):
		if active_events[i].id == event_id:
			event_idx = i
			break
	
	if event_idx == -1:
		return false
	
	var event = active_events[event_idx]
	var options = event.options
	
	if option_index < 0 or option_index >= options.size():
		return false
	
	var option = options[option_index]
	
	# Apply effects
	for effect_data in option.effects:
		_apply_effect(effect_data)
	
	# Record in history
	event_history.append({
		"event_id": event_id,
		"option_index": option_index,
		"timestamp": game_state.game_time,
		"flavor_text": event.flavor_texts.get(str(option_index), "")
	})
	
	# Remove event
	active_events.remove_at(event_idx)
	
	return true

func _apply_effect(effect_data: Dictionary) -> void:
	var type = effect_data.get("type", "")
	var target = effect_data.get("target", "")
	var value = effect_data.get("value", 0.0)
	var duration = effect_data.get("duration", 0.0)
	var chance = effect_data.get("chance", 1.0)
	
	var rng = game_state.rng
	if rng.randi() / float(rng.RAND_MAX) > chance:
		return
	
	match type:
		"resource":
			game_state.resources[target] = MathUtils.safe_add(game_state.resources.get(target, 0), value)
			game_state.emit_signal("resource_changed", target, game_state.resources[target] - value, game_state.resources[target])
		"worker_count":
			if value > 0:
				game_state.workers.hire_worker(target, int(value))
			else:
				game_state.workers.fire_worker(target, int(-value))
		"tech":
			game_state.technology.force_research(target)
		"modifier":
			game_state.modifiers.add_temporary_modifier(target, value, duration)
		"wall":
			if value > 0:
				game_state.wall.build_manual(value)
			else:
				game_state.wall.total_meters_built = max(0.0, game_state.wall.total_meters_built + value)
		"quality":
			game_state.wall.wall_quality = clamp(game_state.wall.wall_quality + value, game_state.config.min_quality, game_state.config.max_quality)
		"morale":
			game_state.workers.morale = clamp(game_state.workers.morale + value, 0.1, 2.0)

func dismiss_event(event_id: String) -> void:
	for i in range(active_events.size()):
		if active_events[i].id == event_id:
			active_events.remove_at(i)
			break

func get_active_events() -> Array[Dictionary]:
	return active_events.duplicate()

func serialize() -> Dictionary:
	return {
		"last_triggered": last_triggered,
		"event_history": event_history,
		"event_cooldowns": event_cooldowns
	}

func deserialize(data: Dictionary) -> void:
	last_triggered = data.get("last_triggered", {})
	event_history = data.get("event_history", [])
	event_cooldowns = data.get("event_cooldowns", {})
	active_events.clear()