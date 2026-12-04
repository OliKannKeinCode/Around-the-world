extends RefCounted
class_name TechnologyManager

var game_state: GameState
var definitions: Dictionary = {}  # id -> TechnologyDefinition
var researched: Dictionary = {}  # id -> bool
var committed_path: String = ""  # craft, industry, trade, tech, hybrid
var completed_paths: Array[String] = []

func load_definitions() -> void:
	var resource = ResourceLoader.load("res://data/technologies.tres")
	if resource:
		for def in resource.definitions:
			definitions[def.id] = def
	else:
		_create_default_definitions()

func _create_default_definitions() -> void:
	# TIER 1 - Starting techs
	var masonry = TechnologyDefinition.new()
	masonry.id = "masonry"
	masonry.display_name = "Grundlagen der Steinmetzkunst"
	masonry.category = "craft"
	masonry.path = "craft"
	masonry.cost_knowledge = 50
	masonry.tier = 1
	masonry.unlocks = {"buildings": ["quarry", "lime_kiln"], "workers": ["mason"]}
	definitions["masonry"] = masonry
	
	var carpentry = TechnologyDefinition.new()
	carpentry.id = "carpentry"
	carpentry.display_name = "Zimmermannshandwerk"
	carpentry.category = "craft"
	carpentry.path = "craft"
	carpentry.cost_knowledge = 50
	carpentry.tier = 1
	carpentry.unlocks = {"buildings": ["sawmill"], "workers": ["carpenter"]}
	definitions["carpentry"] = carpentry
	
	var trade_basics = TechnologyDefinition.new()
	trade_basics.id = "trade_basics"
	trade_basics.display_name = "Handelsgrundlagen"
	trade_basics.category = "trade"
	trade_basics.path = "trade"
	trade_basics.cost_knowledge = 50
	trade_basics.tier = 1
	trade_basics.unlocks = {"buildings": ["market"], "modifiers": {"trade_efficiency": 1.2}}
	definitions["trade_basics"] = trade_basics
	
	var scientific_method = TechnologyDefinition.new()
	scientific_method.id = "scientific_method"
	scientific_method.display_name = "Wissenschaftliche Methode"
	scientific_method.category = "tech"
	scientific_method.path = "tech"
	scientific_method.cost_knowledge = 50
	scientific_method.tier = 1
	scientific_method.unlocks = {"buildings": ["research_tower"], "workers": ["scientist"]}
	definitions["scientific_method"] = scientific_method
	
	var industrial_foundations = TechnologyDefinition.new()
	industrial_foundations.id = "industrial_foundations"
	industrial_foundations.display_name = "Industrielle Grundlagen"
	industrial_foundations.category = "industry"
	industrial_foundations.path = "industry"
	industrial_foundations.cost_knowledge = 50
	industrial_foundations.tier = 1
	industrial_foundations.unlocks = {"modifiers": {"industrial_efficiency": 1.1}}
	definitions["industrial_foundations"] = industrial_foundations
	
	# TIER 2 - Path Commitment (Major Choices)
	var master_craftsmen = TechnologyDefinition.new()
	master_craftsmen.id = "master_craftsmen"
	master_craftsmen.display_name = "Meisterhandwerker"
	master_craftsmen.description = "Fokus auf Qualität und Handwerk. Schließt Massenproduktion aus."
	master_craftsmen.category = "craft"
	master_craftsmen.path = "craft"
	master_craftsmen.cost_knowledge = 200
	master_craftsmen.tier = 2
	master_craftsmen.is_path_choice = true
	master_craftsmen.path_commitment = "craft"
	master_craftsmen.prerequisites = ["masonry", "carpentry"]
	master_craftsmen.excludes = ["mass_production", "merchant_guilds", "automation_theory"]
	master_craftsmen.unlocks = {
		"workers": ["master_builder"],
		"modifiers": {"quality_bonus": 1.5, "click_power": 2.0, "tourism_income": 1.5}
	}
	definitions["master_craftsmen"] = master_craftsmen
	
	var mass_production = TechnologyDefinition.new()
	mass_production.id = "mass_production"
	mass_production.display_name = "Massenproduktion"
	mass_production.description = "Fokus auf Durchsatz und Automatisierung. Schließt Meisterhandwerker aus."
	mass_production.category = "industry"
	mass_production.path = "industry"
	mass_production.cost_knowledge = 200
	mass_production.tier = 2
	mass_production.is_path_choice = true
	mass_production.path_commitment = "industry"
	mass_production.prerequisites = ["industrial_foundations"]
	mass_production.excludes = ["master_craftsmen", "traditional_methods"]
	mass_production.unlocks = {
		"buildings": ["factory"],
		"workers": ["machine_operator"],
		"modifiers": {"production_speed": 2.0, "pollution": 1.5}
	}
	definitions["mass_production"] = mass_production
	
	var merchant_guilds = TechnologyDefinition.new()
	merchant_guilds.id = "merchant_guilds"
	merchant_guilds.display_name = "Kaufmannsgilden"
	merchant_guilds.description = "Fokus auf Handel und Gold. Schließt Selbstversorgung aus."
	merchant_guilds.category = "trade"
	merchant_guilds.path = "trade"
	merchant_guilds.cost_knowledge = 200
	merchant_guilds.tier = 2
	merchant_guilds.is_path_choice = true
	merchant_guilds.path_commitment = "trade"
	merchant_guilds.prerequisites = ["trade_basics"]
	merchant_guilds.excludes = ["self_sufficiency", "master_craftsmen"]
	merchant_guilds.unlocks = {
		"buildings": ["caravanserai"],
		"modifiers": {"gold_multiplier": 2.0, "market_access": 1.5, "caravan_capacity": 2.0}
	}
	definitions["merchant_guilds"] = merchant_guilds
	
	var automation_theory = TechnologyDefinition.new()
	automation_theory.id = "automation_theory"
	automation_theory.display_name = "Automatisierungstheorie"
	automation_theory.description = "Fokus auf Forschung und Roboter. Schließt traditionelle Methoden aus."
	automation_theory.category = "tech"
	automation_theory.path = "tech"
	automation_theory.cost_knowledge = 200
	automation_theory.tier = 2
	automation_theory.is_path_choice = true
	automation_theory.path_commitment = "tech"
	automation_theory.prerequisites = ["scientific_method"]
	automation_theory.excludes = ["traditional_methods", "mass_production"]
	automation_theory.unlocks = {
		"workers": ["robot"],
		"modifiers": {"research_speed": 2.0, "automation_efficiency": 1.5}
	}
	definitions["automation_theory"] = automation_theory
	
	# Hybrid option
	var apprentice_system = TechnologyDefinition.new()
	apprentice_system.id = "apprentice_system"
	apprentice_system.display_name = "Lehrlingssystem"
	apprentice_system.description = "Ein Kompromiss: erlaubt zwei Pfade, aber mit reduzierter Effektivität."
	apprentice_system.category = "hybrid"
	apprentice_system.path = "hybrid"
	apprentice_system.cost_knowledge = 300
	apprentice_system.tier = 2
	apprentice_system.is_path_choice = true
	apprentice_system.path_commitment = "hybrid"
	apprentice_system.prerequisites = ["masonry", "carpentry", "trade_basics", "scientific_method"]
	apprentice_system.unlocks = {
		"modifiers": {"hybrid_penalty": 0.7, "dual_path": true}
	}
	definitions["apprentice_system"] = apprentice_system
	
	# TIER 3 - Craft Path
	var artisan_workshops = TechnologyDefinition.new()
	artisan_workshops.id = "artisan_workshops"
	artisan_workshops.display_name = "Handwerksbetriebe"
	artisan_workshops.category = "craft"
	artisan_workshops.path = "craft"
	artisan_workshops.cost_knowledge = 500
	artisan_workshops.tier = 3
	artisan_workshops.prerequisites = ["master_craftsmen"]
	artisan_workshops.unlocks = {
		"buildings": ["workshop"],
		"modifiers": {"craft_production": 1.5, "quality": 1.3}
	}
	definitions["artisan_workshops"] = artisan_workshops
	
	var guild_halls = TechnologyDefinition.new()
	guild_halls.id = "guild_halls"
	guild_halls.display_name = "Zunfthallen"
	guild_halls.category = "craft"
	guild_halls.path = "craft"
	guild_halls.cost_knowledge = 1000
	guild_halls.tier = 3
	guild_halls.prerequisites = ["artisan_workshops"]
	guild_halls.unlocks = {
		"buildings": ["guild_hall"],
		"modifiers": {"master_efficiency": 2.0, "housing_quality": 2.0}
	}
	definitions["guild_halls"] = guild_halls
	
	var masterpiece_walls = TechnologyDefinition.new()
	masterpiece_walls.id = "masterpiece_walls"
	masterpiece_walls.display_name = "Meisterwerke der Mauer"
	masterpiece_walls.category = "craft"
	masterpiece_walls.path = "craft"
	masterpiece_walls.cost_knowledge = 2000
	masterpiece_walls.tier = 4
	masterpiece_walls.prerequisites = ["guild_halls"]
	masterpiece_walls.unlocks = {
		"modifiers": {"wall_quality": 2.0, "tourism_boom": 3.0, "prestige_quality_bonus": 2.0}
	}
	definitions["masterpiece_walls"] = masterpiece_walls
	
	# TIER 3 - Industry Path
	var steam_power = TechnologyDefinition.new()
	steam_power.id = "steam_power"
	steam_power.display_name = "Dampfkraft"
	steam_power.category = "industry"
	steam_power.path = "industry"
	steam_power.cost_knowledge = 500
	steam_power.tier = 3
	steam_power.prerequisites = ["mass_production"]
	steam_power.unlocks = {
		"buildings": ["power_plant"],
		"modifiers": {"factory_output": 2.0, "energy_cost": 0.5}
	}
	definitions["steam_power"] = steam_power
	
	var assembly_lines = TechnologyDefinition.new()
	assembly_lines.id = "assembly_lines"
	assembly_lines.display_name = "Fließbänder"
	assembly_lines.category = "industry"
	assembly_lines.path = "industry"
	assembly_lines.cost_knowledge = 1500
	assembly_lines.tier = 4
	assembly_lines.prerequisites = ["steam_power"]
	assembly_lines.unlocks = {
		"modifiers": {"production_speed": 3.0, "resource_efficiency": 1.5}
	}
	definitions["assembly_lines"] = assembly_lines
	
	var pollution_control = TechnologyDefinition.new()
	pollution_control.id = "pollution_control"
	pollution_control.display_name = "Umweltschutz"
	pollution_control.category = "industry"
	pollution_control.path = "industry"
	pollution_control.cost_knowledge = 3000
	pollution_control.tier = 4
	pollution_control.prerequisites = ["assembly_lines"]
	pollution_control.unlocks = {
		"modifiers": {"pollution_reduction": 0.5, "clean_industry": true}
	}
	definitions["pollution_control"] = pollution_control
	
	# TIER 3 - Trade Path
	var caravan_routes = TechnologyDefinition.new()
	caravan_routes.id = "caravan_routes"
	caravan_routes.display_name = "Karawanenrouten"
	caravan_routes.category = "trade"
	caravan_routes.path = "trade"
	caravan_routes.cost_knowledge = 500
	caravan_routes.tier = 3
	caravan_routes.prerequisites = ["merchant_guilds"]
	caravan_routes.unlocks = {
		"modifiers": {"caravan_speed": 2.0, "trade_range": 2.0}
	}
	definitions["caravan_routes"] = caravan_routes
	
	var market_manipulation = TechnologyDefinition.new()
	market_manipulation.id = "market_manipulation"
	market_manipulation.display_name = "Marktmanipulation"
	market_manipulation.category = "trade"
	market_manipulation.path = "trade"
	market_manipulation.cost_knowledge = 1500
	market_manipulation.tier = 4
	market_manipulation.prerequisites = ["caravan_routes"]
	market_manipulation.unlocks = {
		"modifiers": {"price_control": 1.5, "arbitrage": 2.0}
	}
	definitions["market_manipulation"] = market_manipulation
	
	var futures_trading = TechnologyDefinition.new()
	futures_trading.id = "futures_trading"
	futures_trading.display_name = "Termingeschäfte"
	futures_trading.category = "trade"
	futures_trading.path = "trade"
	futures_trading.cost_knowledge = 3000
	futures_trading.tier = 4
	futures_trading.prerequisites = ["market_manipulation"]
	futures_trading.unlocks = {
		"modifiers": {"future_profits": 3.0, "risk_management": 0.5}
	}
	definitions["futures_trading"] = futures_trading
	
	# TIER 3 - Tech Path
	var early_automation = TechnologyDefinition.new()
	early_automation.id = "early_automation"
	early_automation.display_name = "Frühe Automatisierung"
	early_automation.category = "tech"
	early_automation.path = "tech"
	early_automation.cost_knowledge = 500
	early_automation.tier = 3
	early_automation.prerequisites = ["automation_theory"]
	early_automation.unlocks = {
		"modifiers": {"auto_build": 1.0, "robot_efficiency": 1.5}
	}
	definitions["early_automation"] = early_automation
	
	var robotics = TechnologyDefinition.new()
	robotics.id = "robotics"
	robotics.display_name = "Robotik"
	robotics.category = "tech"
	robotics.path = "tech"
	robotics.cost_knowledge = 2000
	robotics.tier = 4
	robotics.prerequisites = ["early_automation"]
	robotics.unlocks = {
		"buildings": ["automated_habitat"],
		"workers": ["robot"],
		"modifiers": {"robot_production": 5.0}
	}
	definitions["robotics"] = robotics
	
	var ai_management = TechnologyDefinition.new()
	ai_management.id = "ai_management"
	ai_management.display_name = "KI-Verwaltung"
	ai_management.category = "tech"
	ai_management.path = "tech"
	ai_management.cost_knowledge = 5000
	ai_management.tier = 5
	ai_management.prerequisites = ["robotics"]
	ai_management.unlocks = {
		"workers": ["drone"],
		"modifiers": {"ai_optimization": 2.0, "fully_automated": true}
	}
	definitions["ai_management"] = ai_management
	
	# HYBRID NODES (Cross-path)
	var industrial_craftsmanship = TechnologyDefinition.new()
	industrial_craftsmanship.id = "industrial_craftsmanship"
	industrial_craftsmanship.display_name = "Industrielles Handwerk"
	industrial_craftsmanship.description = "Kombiniert Handwerk und Industrie. -20% Geschwindigkeit, +30% Qualität."
	industrial_craftsmanship.category = "hybrid"
	industrial_craftsmanship.path = "hybrid"
	industrial_craftsmanship.cost_knowledge = 5000
	industrial_craftsmanship.tier = 4
	industrial_craftsmanship.prerequisites = ["artisan_workshops", "steam_power"]
	industrial_craftsmanship.unlocks = {
		"modifiers": {"hybrid_craft_industry": true, "speed_penalty": 0.8, "quality_bonus": 1.3}
	}
	definitions["industrial_craftsmanship"] = industrial_craftsmanship
	
	var tech_enhanced_trade = TechnologyDefinition.new()
	tech_enhanced_trade.id = "tech_enhanced_trade"
	tech_enhanced_trade.display_name = "Technologie-gestützter Handel"
	tech_enhanced_trade.description = "Kombiniert Handel und Technologie. Benötigt Wissens-Upkeep."
	tech_enhanced_trade.category = "hybrid"
	tech_enhanced_trade.path = "hybrid"
	tech_enhanced_trade.cost_knowledge = 5000
	tech_enhanced_trade.tier = 4
	tech_enhanced_trade.prerequisites = ["market_manipulation", "early_automation"]
	tech_enhanced_trade.unlocks = {
		"modifiers": {"hybrid_trade_tech": true, "knowledge_upkeep": 10.0, "trade_tech_bonus": 1.5}
	}
	definitions["tech_enhanced_trade"] = tech_enhanced_trade
	
	var sustainable_industry = TechnologyDefinition.new()
	sustainable_industry.id = "sustainable_industry"
	sustainable_industry.display_name = "Nachhaltige Industrie"
	sustainable_industry.description = "Kombiniert Industrie und Handwerk. Reduziert Verschmutzung um 50%."
	sustainable_industry.category = "hybrid"
	sustainable_industry.path = "hybrid"
	sustainable_industry.cost_knowledge = 5000
	sustainable_industry.tier = 4
	sustainable_industry.prerequisites = ["pollution_control", "guild_halls"]
	sustainable_industry.unlocks = {
		"modifiers": {"hybrid_industry_craft": true, "pollution_reduction": 0.5, "sustainable_bonus": 1.2}
	}
	definitions["sustainable_industry"] = sustainable_industry

func initialize() -> void:
	researched.clear()
	committed_path = ""
	completed_paths.clear()

func has_researched(tech_id: String) -> bool:
	return researched.get(tech_id, false)

def can_research(tech_id: String) -> bool:
	if not definitions.has(tech_id):
		return false
	if has_researched(tech_id):
		return false
	return definitions[tech_id].can_research(game_state)

def research(tech_id: String) -> bool:
	if not can_research(tech_id):
		return false
	
	var def = definitions[tech_id]
	
	# Spend knowledge
	if game_state.resources.get("knowledge", 0) < def.cost_knowledge:
		return false
	game_state.resources["knowledge"] -= def.cost_knowledge
	game_state.emit_signal("resource_changed", "knowledge", 
		game_state.resources["knowledge"] + def.cost_knowledge, game_state.resources["knowledge"])
	
	# Apply
	researched[tech_id] = true
	def.apply_effects(game_state)
	
	# Check path completion
	_check_path_completion(def.path)
	
	game_state.emit_signal("tech_researched", tech_id)
	game_state.statistics.techs_researched.append(tech_id)
	
	return true

def force_research(tech_id: String) -> void:
	if not definitions.has(tech_id): return
	researched[tech_id] = true
	definitions[tech_id].apply_effects(game_state)
	_check_path_completion(definitions[tech_id].path)

def commit_to_path(path: String) -> void:
	if committed_path == "":
		committed_path = path
	elif committed_path != path:
		# Check if hybrid allows this
		if not _can_combine_paths(committed_path, path):
			return
		committed_path = "hybrid"

func _can_combine_paths(path1: String, path2: String) -> bool:
	# Check for hybrid techs that allow combination
	var hybrid_techs = ["industrial_craftsmanship", "tech_enhanced_trade", "sustainable_industry"]
	for tech_id in hybrid_techs:
		if has_researched(tech_id):
			var def = definitions[tech_id]
			var compat = def.unlocks.get("modifiers", {})
			if compat.has("dual_path") or compat.has("hybrid_craft_industry") or compat.has("hybrid_trade_tech") or compat.has("hybrid_industry_craft"):
				return true
	return false

func _check_path_completion(path: String) -> void:
	var path_techs = []
	for tech_id in definitions:
		var def = definitions[tech_id]
		if def.path == path and def.tier >= 2:
			path_techs.append(tech_id)
	
	var all_researched = true
	for tech_id in path_techs:
		if not has_researched(tech_id):
			all_researched = false
			break
	
	if all_researched and not completed_paths.has(path):
		completed_paths.append(path)
		game_state.statistics.paths_completed.append(path)

def get_available_techs() -> Array[String]:
	var available = []
	for tech_id in definitions:
		if not has_researched(tech_id) and can_research(tech_id):
			available.append(tech_id)
	return available

def get_tech_tree() -> Dictionary:
	# Returns structured tree for UI
	var tree = {}
	for tech_id in definitions:
		var def = definitions[tech_id]
		if not tree.has(def.path):
			tree[def.path] = {}
		if not tree[def.path].has(def.tier):
			tree[def.path][def.tier] = []
		tree[def.path][def.tier].append({
			"id": tech_id,
			"name": def.display_name,
			"cost": def.cost_knowledge,
			"researched": has_researched(tech_id),
			"available": can_research(tech_id),
			"excludes": def.excludes,
			"is_path_choice": def.is_path_choice
		})
	return tree

def serialize() -> Dictionary:
	return {
		"researched": researched,
		"committed_path": committed_path,
		"completed_paths": completed_paths
	}

func deserialize(data: Dictionary) -> void:
	researched = data.get("researched", {})
	committed_path = data.get("committed_path", "")
	completed_paths = data.get("completed_paths", [])
	
	# Re-apply effects for all researched techs
	for tech_id in researched:
		if definitions.has(tech_id):
			definitions[tech_id].apply_effects(game_state)