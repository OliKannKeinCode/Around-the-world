#!/usr/bin/env -S godot --headless --script
# Balancing Simulation for Wall Around the World
# Run with: godot --headless --script res://tools/sim.gd

extends SceneTree

class BotStrategy:
	enum Type { CRAFT, INDUSTRY, TRADE, TECH, HYBRID, RANDOM }
	var strategy_type: Type
	var name: String
	var building_priorities: Dictionary  # building_id -> priority weight
	var worker_priorities: Dictionary    # worker_id -> priority weight
	var tech_choices: Dictionary         # tech_id -> weight (for choices)
	var click_frequency: float = 0.0     # Clicks per second
	var auto_build_quality: float = 1.0
	
	func _init(p_type: Type):
		strategy_type = p_type
		name = str(p_type)
		_setup_strategy()
	
	func _setup_strategy() -> void:
		match strategy_type:
			Type.CRAFT:
				name = "Handwerk"
				building_priorities = {
					"quarry": 10, "sawmill": 8, "lime_kiln": 10, "farm": 5, "kitchen": 5,
					"barracks": 8, "guild_hall": 10, "workshop": 10, "road_network": 5,
					"market": 3, "research_tower": 3, "caravanserai": 2
				}
				worker_priorities = {
					"laborer": 5, "mason": 10, "carpenter": 10, "master_builder": 10,
					"scientist": 2, "machine_operator": 1, "robot": 1, "drone": 1
				}
				tech_choices = {
					"masonry": 10, "carpentry": 10, "master_craftsmen": 10,
					"artisan_workshops": 10, "guild_halls": 10, "masterpiece_walls": 10,
					"industrial_craftsmanship": 5
				}
				auto_build_quality = 1.8
				click_frequency = 0.5
			
			Type.INDUSTRY:
				name = "Industrie"
				building_priorities = {
					"quarry": 8, "sawmill": 6, "lime_kiln": 8, "farm": 4, "kitchen": 4,
					"barracks": 5, "dormitory": 8, "factory": 10, "power_plant": 10,
					"road_network": 8, "market": 2, "research_tower": 5, "caravanserai": 3
				}
				worker_priorities = {
					"laborer": 8, "mason": 5, "carpenter": 5, "master_builder": 2,
					"scientist": 3, "machine_operator": 10, "robot": 8, "drone": 5
				}
				tech_choices = {
					"industrial_foundations": 10, "mass_production": 10,
					"steam_power": 10, "assembly_lines": 10, "pollution_control": 8,
					"sustainable_industry": 5
				}
				auto_build_quality = 0.8
				click_frequency = 0.1
			
			Type.TRADE:
				name = "Handel"
				building_priorities = {
					"quarry": 3, "sawmill": 3, "lime_kiln": 3, "farm": 3, "kitchen": 3,
					"barracks": 3, "market": 10, "caravanserai": 10, "road_network": 8,
					"research_tower": 3, "workshop": 5
				}
				worker_priorities = {
					"laborer": 5, "mason": 2, "carpenter": 2, "master_builder": 1,
					"scientist": 3, "machine_operator": 2, "robot": 3, "drone": 2
				}
				tech_choices = {
					"trade_basics": 10, "merchant_guilds": 10,
					"caravan_routes": 10, "market_manipulation": 8, "futures_trading": 8,
					"tech_enhanced_trade": 5
				}
				auto_build_quality = 1.0
				click_frequency = 0.2
			
			Type.TECH:
				name = "Technologie"
				building_priorities = {
					"quarry": 2, "sawmill": 2, "lime_kiln": 2, "farm": 3, "kitchen": 3,
					"barracks": 2, "research_tower": 10, "automated_habitat": 10,
					"factory": 5, "power_plant": 5, "road_network": 3
				}
				worker_priorities = {
					"laborer": 2, "mason": 2, "carpenter": 2, "master_builder": 1,
					"scientist": 10, "machine_operator": 5, "robot": 10, "drone": 8
				}
				tech_choices = {
					"scientific_method": 10, "automation_theory": 10,
					"early_automation": 10, "robotics": 10, "ai_management": 10,
					"tech_enhanced_trade": 5
				}
				auto_build_quality = 1.2
				click_frequency = 0.05
			
			Type.HYBRID:
				name = "Hybrid"
				building_priorities = {
					"quarry": 6, "sawmill": 6, "lime_kiln": 6, "farm": 5, "kitchen": 5,
					"barracks": 5, "market": 6, "caravanserai": 6, "road_network": 6,
					"research_tower": 6, "workshop": 6, "factory": 5, "automated_habitat": 5
				}
				worker_priorities = {
					"laborer": 5, "mason": 5, "carpenter": 5, "master_builder": 5,
					"scientist": 5, "machine_operator": 5, "robot": 5, "drone": 5
				}
				tech_choices = {
					"masonry": 5, "carpentry": 5, "trade_basics": 5, "scientific_method": 5,
					"industrial_foundations": 5, "apprentice_system": 10,
					"industrial_craftsmanship": 8, "tech_enhanced_trade": 8, "sustainable_industry": 8
				}
				auto_build_quality = 1.3
				click_frequency = 0.15
			
			Type.RANDOM:
				name = "Zufall"
				building_priorities = {}
				worker_priorities = {}
				tech_choices = {}
				auto_build_quality = 1.0
				click_frequency = 0.0

class Simulation:
	var game_state: GameState
	var bot: BotStrategy
	var max_hours: float
	var simulation_speed: float = 1000.0  # 1000x realtime
	var tick_count: int = 0
	var start_time: float = 0.0
	var completion_time: float = 0.0
	var completed: bool = false
	var resource_history: Array[Dictionary] = []
	var bottlenecks: Dictionary = {}  # resource -> time starved
	
	func _init(p_bot: BotStrategy, p_max_hours: float = 20.0):
		bot = p_bot
		max_hours = p_max_hours
		_setup_game_state()
	
	func _setup_game_state() -> void:
		# Create minimal game state for simulation
		game_state = GameState.new()
		game_state.config = GameConfig.new()
		game_state.config.tick_rate = 1.0 / 60.0
		game_state.config.max_simulation_speed = simulation_speed
		
		# Override RNG for reproducibility
		game_state.rng = RandomNumberGenerator.new()
		game_state.rng.seed = hash(bot.name) % 2147483647
		
		# Initialize systems (they initialize themselves in GameState._init)
		# But we need to ensure data is loaded
		game_state.buildings.load_definitions()
		game_state.workers.load_definitions()
		game_state.technology.load_definitions()
		game_state.world_map.load_definitions()
		game_state.events.load_definitions()
		game_state.achievements.load_definitions()
		game_state.prestige.load_definitions()
		
		game_state.buildings.initialize()
		game_state.workers.initialize()
		game_state.technology.initialize()
		game_state.wall.initialize()
		game_state.world_map.initialize()
		game_state.events.initialize()
		game_state.prestige.initialize()
		game_state.achievements.initialize()
		game_state.modifiers.initialize()
		game_state.statistics.initialize()
		game_state.settings.initialize()
		
		# Select route (northern for all bots for comparability)
		game_state.world_map.select_route("northern_route")
		
		start_time = Time.get_ticks_msec() / 1000.0
	
	func run() -> Dictionary:
		print("Starting simulation for %s strategy..." % bot.name)
		
		var max_ticks = int(max_hours * 3600 / game_state.config.tick_rate)
		var last_progress_report = 0.0
		
		while tick_count < max_ticks and not completed:
			# Run one game tick at simulation speed
			var sim_dt = game_state.config.tick_rate * simulation_speed
			game_state.tick(sim_dt)
			tick_count += 1
			
			# Bot decision making
			_bot_tick()
			
			# Check completion
			if game_state.get_wall_percentage() >= 100.0:
				completed = true
				completion_time = game_state.game_time / 3600.0  # hours
				break
			
			# Record resource snapshot every simulated hour
			if game_state.game_time - last_progress_report >= 3600.0:
				_record_snapshot()
				last_progress_report = game_state.game_time
				
				# Progress report
				var pct = game_state.get_wall_percentage()
				print("  %s: %.1f%% after %.2fh sim (tick %d)" % [bot.name, pct, game_state.game_time / 3600.0, tick_count])
		
		if not completed:
			completion_time = max_hours
			print("  %s: DID NOT COMPLETE within %.1fh (%.1f%%)" % [bot.name, max_hours, game_state.get_wall_percentage()])
		
		var real_time = Time.get_ticks_msec() / 1000.0 - start_time
		print("  %s: Completed in %.2f sim hours (%.2f real seconds, %d ticks)" % [bot.name, completion_time, real_time, tick_count])
		
		return _get_results()
	
	func _bot_tick() -> void:
		# 1. Buy buildings based on priorities
		_buy_buildings()
		
		# 2. Hire workers based on priorities
		_hire_workers()
		
		# 3. Research technologies
		_research_tech()
		
		# 4. Click wall (manual build)
		_click_wall()
		
		# 5. Manage auto-build quality
		_manage_auto_build()
		
		# 6. Handle events (simplified - auto-choose best option)
		_handle_events()
	
	func _buy_buildings() -> void:
		var affordable = []
		for building_id in game_state.buildings.unlocked_buildings:
			var def = game_state.buildings.definitions[building_id]
			var current_level = game_state.buildings.get_level(building_id)
			
			if def.max_level > 0 and current_level >= def.max_level:
				continue
			
			# Check if we can afford at least 1
			var can_afford = true
			for res_id in def.base_cost:
				var cost = def.get_cost_for_level(current_level, res_id)
				if game_state.resources.get(res_id, 0) < cost:
					can_afford = false
					break
			
			if can_afford:
				var priority = bot.building_priorities.get(building_id, 1)
				affordable.append({"id": building_id, "priority": priority, "level": current_level})
			else:
				# Track bottleneck
				for res_id in def.base_cost:
					var cost = def.get_cost_for_level(current_level, res_id)
					if game_state.resources.get(res_id, 0) < cost:
						bottlenecks[res_id] = bottlenecks.get(res_id, 0.0) + game_state.config.tick_rate
			
		# Buy highest priority affordable
		if affordable.size() > 0:
			affordable.sort_custom(self, "_compare_priority_desc")
			var best = affordable[0]
			
			# Determine amount based on strategy
			var amount = 1
			if bot.strategy_type == BotStrategy.Type.INDUSTRY:
				amount = 5  # Industry buys in bulk
			elif bot.strategy_type == BotStrategy.Type.RANDOM:
				amount = game_state.rng.randi() % 3 + 1
			
			game_state.execute_command("buy_building", {"id": best["id"], "amount": amount})
	
	func _compare_priority_desc(a: Dictionary, b: Dictionary) -> int:
		return -1 if a["priority"] > b["priority"] else 1
	
	func _hire_workers() -> void:
		var total_workers = 0
		for count in game_state.workers.worker_counts.values():
			total_workers += count
		
		# Hire if we have housing and food
		var housing_free = game_state.workers.get_housing_capacity() - game_state.workers.get_housing_used()
		var food_rate = game_state.resource_rates.get("food", 0)
		var food_per_worker = food_rate / max(1, total_workers + 1)
		
		if housing_free > 0 and food_per_worker > 0.05:
			var affordable = []
			for worker_id in game_state.workers.unlocked_workers:
				var def = game_state.workers.definitions[worker_id]
				var current = game_state.workers.get_count(worker_id)
				
				if def.max_count > 0 and current >= def.max_count:
					continue
				
				var can_afford = true
				for res_id in def.base_cost:
					var cost = def.get_total_cost(current, 1, res_id)
					if game_state.resources.get(res_id, 0) < cost:
						can_afford = false
						break
				
				if can_afford:
					var priority = bot.worker_priorities.get(worker_id, 1)
					affordable.append({"id": worker_id, "priority": priority})
			
			if affordable.size() > 0:
				affordable.sort_custom(self, "_compare_priority_desc")
				var best = affordable[0]
				var amount = 1
				if bot.strategy_type == BotStrategy.Type.INDUSTRY:
					amount = min(5, housing_free)
				game_state.execute_command("hire_worker", {"id": best["id"], "amount": amount})
	
	func _research_tech() -> void:
		var available = game_state.technology.get_available_techs()
		if available.is_empty():
			return
		
		# Weight by bot preferences
		var best_tech = ""
		var best_weight = -1.0
		
		for tech_id in available:
			var weight = bot.tech_choices.get(tech_id, 1.0)
			# Add small random factor for random bot
			if bot.strategy_type == BotStrategy.Type.RANDOM:
				weight *= game_state.rng.randf_range(0.5, 1.5)
			
			if weight > best_weight:
				best_weight = weight
				best_tech = tech_id
		
		if best_tech != "":
			game_state.execute_command("research_tech", {"id": best_tech})
	
	func _click_wall() -> void:
		if bot.click_frequency <= 0:
			return
		
		# Probabilistic click
		var click_chance = bot.click_frequency * game_state.config.tick_rate
		if game_state.rng.randf() < click_chance:
			game_state.execute_command("build_wall", {"meters": 10.0})
			game_state.statistics.record_click()
	
	func _manage_auto_build() -> void:
		var current_auto = game_state.wall.auto_build_enabled
		var current_quality = game_state.wall.auto_build_target_quality
		
		# Enable auto-build if we have good production
		var build_rate = game_state.wall._calculate_auto_build_rate()
		if build_rate > 1.0 and not current_auto:
			game_state.wall.set_auto_build(true, bot.auto_build_quality)
		elif build_rate < 0.1 and current_auto:
			game_state.wall.set_auto_build(false)
	
	func _handle_events() -> void:
		# Simple: auto-choose first available option for active events
		for event in game_state.events.active_events:
			if event.options.size() > 0:
				# Pick option with best resource outcome (simplified)
				var best_idx = 0
				var best_score = -INF
				for i in range(event.options.size()):
					var opt = event.options[i]
					var score = 0.0
					for eff in opt.effects:
						if eff.type == "resource":
							score += eff.value
					if score > best_score:
						best_score = score
						best_idx = i
				game_state.events.choose_option(event.id, best_idx)
	
	func _record_snapshot() -> void:
		resource_history.append({
			"time": game_state.game_time,
			"resources": game_state.resources.duplicate(),
			"rates": game_state.resource_rates.duplicate(),
			"wall_pct": game_state.get_wall_percentage(),
			"workers": game_state.workers.worker_counts.duplicate(),
			"buildings": {}
		})
		for b_id in game_state.buildings.owned_buildings:
			resource_history[-1]["buildings"][b_id] = game_state.buildings.owned_buildings[b_id].level
	
	func _get_results() -> Dictionary:
		return {
			"strategy": bot.name,
			"completed": completed,
			"completion_time_hours": completion_time,
			"final_wall_pct": game_state.get_wall_percentage(),
			"final_resources": game_state.resources.duplicate(),
			"final_rates": game_state.resource_rates.duplicate(),
			"total_ticks": tick_count,
			"resource_history": resource_history,
			"bottlenecks": bottlenecks,
			"dynasty_count": game_state.prestige.dynasty_count,
			"prestige_earned": game_state.prestige.total_prestige_earned,
			"techs_researched": game_state.technology.researched.duplicate(),
			"path_completed": game_state.technology.completed_paths.duplicate()
		}

# Main simulation runner
func _main():
	print("=== Wall Around the World - Balancing Simulation ===\n")
	
	var strategies = [
		BotStrategy.new(BotStrategy.Type.CRAFT),
		BotStrategy.new(BotStrategy.Type.INDUSTRY),
		BotStrategy.new(BotStrategy.Type.TRADE),
		BotStrategy.new(BotStrategy.Type.TECH),
		BotStrategy.new(BotStrategy.Type.HYBRID),
		BotStrategy.new(BotStrategy.Type.RANDOM)
	]
	
	var results = []
	var config = GameConfig.new()
	var target_hours = config.target_first_completion_hours
	
	for bot in strategies:
		print("\n--- Testing %s Strategy ---" % bot.name)
		var sim = Simulation.new(bot, target_hours * 2)  # Give 2x target time
		var result = sim.run()
		results.append(result)
	
	print("\n=== RESULTS SUMMARY ===")
	print("Target: %.1f hours (±%.0f%%)" % [target_hours, config.target_path_variance * 100])
	print("")
	
	var completed_results = []
	for r in results:
		if r.completed:
			completed_results.append(r)
			print("%-12s: COMPLETED in %.2f hours" % [r.strategy, r.completion_time_hours])
		else:
			print("%-12s: FAILED (%.1f%% after %.1fh)" % [r.strategy, r.final_wall_pct, r.completion_time_hours])
	
	if completed_results.size() >= 2:
		var times = []
		for r in completed_results:
			times.append(r.completion_time_hours)
		times.sort()
		
		var mean = 0.0
		for t in times: mean += t
		mean /= times.size()
		
		var variance = 0.0
		for t in times: variance += (t - mean) ** 2
		variance = sqrt(variance / times.size())
		
		print("\nStatistics for completed strategies:")
		print("  Mean: %.2f hours" % mean)
		print("  Std Dev: %.2f hours" % variance)
		print("  Min: %.2f hours" % times[0])
		print("  Max: %.2f hours" % times[-1])
		print("  Target: %.2f hours" % target_hours)
		
		var within_target = 0
		for t in times:
			if abs(t - target_hours) / target_hours <= config.target_path_variance:
				within_target += 1
		print("  Within ±%.0f%%: %d/%d" % [config.target_path_variance * 100, within_target, times.size()])
		
		# Check random buyer
		var random_result = null
		for r in results:
			if r.strategy == "Zufall":
				random_result = r
				break
		
		if random_result and completed_results.size() > 0:
			var avg_completed = mean
			var ratio = random_result.completion_time_hours / avg_completed if avg_completed > 0 else 0
			print("\nRandom buyer ratio: %.2fx slower than average strategic player" % ratio)
			if ratio >= config.target_random_buyer_multiplier:
				print("  ✓ Random buyer sufficiently slower (target: %.1fx)" % config.target_random_buyer_multiplier)
			else:
				print("  ✗ Random buyer NOT sufficiently slower (target: %.1fx)" % config.target_random_buyer_multiplier)
	
	# Save detailed results to CSV
	_save_csv(results)
	
	print("\n=== Simulation Complete ===")
	quit()

func _save_csv(results: Array[Dictionary]) -> void:
	var file = FileAccess.open("user://simulation_results.csv", FileAccess.WRITE)
	if not file:
		print("Could not open CSV for writing")
		return
	
	# Header
	file.store_line("Strategy,Completed,CompletionTimeHours,FinalWallPct,DynastyCount,PrestigeEarned,TechsResearched,PathsCompleted")
	
	for r in results:
		var line = "%s,%s,%.4f,%.2f,%d,%.2f,%d,%s" % [
			r.strategy,
			"true" if r.completed else "false",
			r.completion_time_hours,
			r.final_wall_pct,
			r.dynasty_count,
			r.prestige_earned,
			r.techs_researched.size(),
			r.path_completed.join(";")
		]
		file.store_line(line)
	
	file.close()
	print("Results saved to user://simulation_results.csv")

# Entry point
_main()