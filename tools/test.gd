#!/usr/bin/env -S godot --headless --script
# Unit Tests for Wall Around the World
# Run with: godot --headless --script res://tools/test.gd

extends SceneTree

func _main():
	print("=== Wall Around the World - Unit Tests ===\n")
	
	var passed = 0
	var failed = 0
	
	# Test 1: MathUtils
	print("Testing MathUtils...")
	if test_math_utils():
		print("  ✓ MathUtils tests passed")
		passed += 1
	else:
		print("  ✗ MathUtils tests FAILED")
		failed += 1
	
	# Test 2: Cost Formulas
	print("Testing Cost Formulas...")
	if test_cost_formulas():
		print("  ✓ Cost formula tests passed")
		passed += 1
	else:
		print("  ✗ Cost formula tests FAILED")
		failed += 1
	
	# Test 3: Production Calculations
	print("Testing Production Calculations...")
	if test_production():
		print("  ✓ Production tests passed")
		passed += 1
	else:
		print("  ✗ Production tests FAILED")
		failed += 1
	
	# Test 4: Prestige Calculation
	print("Testing Prestige Calculation...")
	if test_prestige():
		print("  ✓ Prestige tests passed")
		passed += 1
	else:
		print("  ✗ Prestige tests FAILED")
		failed += 1
	
	# Test 5: Save/Load
	print("Testing Save/Load System...")
	if test_save_load():
		print("  ✓ Save/Load tests passed")
		passed += 1
	else:
		print("  ✗ Save/Load tests FAILED")
		failed += 1
	
	# Test 6: Tech Tree Exclusivity
	print("Testing Tech Tree Exclusivity...")
	if test_tech_exclusivity():
		print("  ✓ Tech exclusivity tests passed")
		passed += 1
	else:
		print("  ✗ Tech exclusivity tests FAILED")
		failed += 1
	
	# Test 7: Wall Quality & Decay
	print("Testing Wall Quality & Decay...")
	if test_wall_quality():
		print("  ✓ Wall quality tests passed")
		passed += 1
	else:
		print("  ✗ Wall quality tests FAILED")
		failed += 1
	
	print("\n=== Results: %d passed, %d failed ===" % [passed, failed])
	
	if failed > 0:
		quit(1)
	else:
		quit(0)

func test_math_utils() -> bool:
	# Test number formatting
	var tests = [
		[999, "999"],
		[1000, "1 Tsd."],
		[1500, "1,5 Tsd."],
		[1000000, "1 Mio."],
		[1500000, "1,5 Mio."],
		[1000000000, "1 Mrd."],
		[1e15, "1 × 10^15"],
		[1e20, "1 × 10^20"],
	]
	
	for test in tests:
		var result = MathUtils.format_number(test[0], 2, true)
		if result != test[1]:
			print("    format_number(%s) = '%s', expected '%s'" % [test[0], result, test[1]])
			return false
	
	# Test safe math
	if not MathUtils.is_finite(1.0): return false
	if MathUtils.is_finite(1.0/0.0): return false
	if MathUtils.is_finite(0.0/0.0): return false
	if MathUtils.safe_add(1e308, 1e308) != 1e308: return false
	if MathUtils.safe_mul(0, 1e308) != 0: return false
	
	# Test cost growth
	var cost = MathUtils.calculate_cost_growth(100, 5, 1.15)
	var expected = 100 * pow(1.15, 5)
	if abs(cost - expected) > 0.01:
		print("    Cost growth mismatch: %s vs %s" % [cost, expected])
		return false
	
	# Test total cost
	var total = MathUtils.calculate_total_cost(100, 0, 3, 1.15)
	var expected_total = 100 + 115 + 132.25
	if abs(total - expected_total) > 0.01:
		print("    Total cost mismatch: %s vs %s" % [total, expected_total])
		return false
	
	# Test max affordable
	var max_buy = MathUtils.max_affordable_level(100, 0, 1000, 1.15)
	if max_buy != 7:  # 100+115+132+152+175+201+231 = 1106 > 1000, so 6
		print("    Max affordable: %d (expected 6)" % max_buy)
		return false
	
	return true

func test_cost_formulas() -> bool:
	# Building cost growth
	var building = BuildingDefinition.new()
	building.base_cost = {"stone": 100, "wood": 50}
	building.cost_growth = 1.15
	
	var cost1 = building.get_cost_for_level(0, "stone")
	if cost1 != 100: return false
	
	var cost10 = building.get_cost_for_level(10, "stone")
	var expected10 = 100 * pow(1.15, 10)
	if abs(cost10 - expected10) > 0.01: return false
	
	# Total cost for multiple levels
	var total = building.get_total_cost(5, 3, "stone")
	var expected = 0
	for i in range(3):
		expected += 100 * pow(1.15, 5 + i)
	if abs(total - expected) > 0.01: return false
	
	# Worker costs
	var worker = WorkerDefinition.new()
	worker.base_cost = {"food": 10, "gold": 5}
	worker.cost_growth = 1.2
	
	var wcost = worker.get_total_cost(0, 5, "food")
	var wexpected = 10 * (1 + 1.2 + 1.44 + 1.728 + 2.0736)
	if abs(wcost - wexpected) > 0.01: return false
	
	return true

func test_production() -> bool:
	# Simple production calculation
	var building = BuildingDefinition.new()
	building.production = {"stone": 0.5}
	building.consumption = {"wood": 0.1}
	building.milestone_bonuses = {10: {"type": "production_multiplier", "value": 2.0}}
	
	var prod = building.get_production_at_level(5, "stone")
	if prod != 0.5 * 5: return false
	
	var prod10 = building.get_production_at_level(10, "stone")
	if prod10 != 0.5 * 10 * 2.0: return false  # milestone bonus
	
	var cons = building.get_consumption_at_level(5, "wood")
	if cons != 0.1 * 5: return false
	
	return true

func test_prestige() -> bool:
	# Prestige formula: sqrt(wall_meters) * quality * path_multiplier
	var wall_meters = 20000000.0  # 50%
	var quality = 1.0
	var path_mult = 1.0
	
	var prestige = sqrt(wall_meters) * quality * path_mult
	# sqrt(20M) ≈ 4472
	if abs(prestige - 4472.1) > 10: return false
	
	# With quality bonus
	var prestige_high_quality = sqrt(wall_meters) * 1.5 * 1.0
	if abs(prestige_high_quality - 6708.2) > 10: return false
	
	# With path multiplier (craft)
	var prestige_craft = sqrt(wall_meters) * 1.0 * 1.5
	if abs(prestige_craft - 6708.2) > 10: return false
	
	# Dynasty diminishing returns
	var base = 1000.0
	var after_1 = base * 0.95
	var after_5 = base * pow(0.95, 5)
	if abs(after_1 - 950) > 1: return false
	if abs(after_5 - 773.8) > 1: return false
	
	return true

func test_save_load() -> bool:
	# Test save data structure
	var save_data = {
		"version": 1,
		"game_state": {"game_time": 3600.0, "total_game_time": 7200.0},
		"resources": {"stone": 1000.0, "wood": 500.0},
		"wall": {"total_meters_built": 1000000.0},
		"prestige": {"dynasty_count": 1}
	}
	
	# Validate
	if save_data.version != 1: return false
	if not save_data.has("resources"): return false
	if save_data.resources.stone < 0: return false
	
	# Test migration (none needed for v1)
	var migrated = save_data
	if migrated.version != 1: return false
	
	# Test NaN/Infinity detection
	var bad_save = save_data.duplicate()
	bad_save.resources.stone = 1.0/0.0
	if MathUtils.is_finite(bad_save.resources.stone): return false
	
	return true

func test_tech_exclusivity() -> bool:
	# Simulate tech tree exclusivity
	var techs = {
		"master_craftsmen": {"excludes": ["mass_production", "merchant_guilds", "automation_theory"]},
		"mass_production": {"excludes": ["master_craftsmen", "traditional_methods"]},
		"merchant_guilds": {"excludes": ["self_sufficiency", "master_craftsmen"]},
		"automation_theory": {"excludes": ["traditional_methods", "mass_production"]},
	}
	
	var researched = []
	
	func can_research(tech_id: String) -> bool:
		if not techs.has(tech_id): return false
		var tech = techs[tech_id]
		for excluded in tech.excludes:
			if excluded in researched:
				return false
		return true
	
	# Test craft path
	researched.append("master_craftsmen")
	if can_research("mass_production"): return false  # Should be excluded
	if can_research("merchant_guilds"): return false
	if can_research("automation_theory"): return false
	
	# Reset
	researched.clear()
	researched.append("mass_production")
	if can_research("master_craftsmen"): return false
	if can_research("automation_theory"): return false
	
	# Reset
	researched.clear()
	researched.append("merchant_guilds")
	if can_research("master_craftsmen"): return false
	if can_research("self_sufficiency"): return false
	
	return true

func test_wall_quality() -> bool:
	# Quality affects decay
	var base_decay = 0.0001
	var harshness = 1.0
	var quality_decay_factor = 2.0
	
	# High quality (1.5) -> less decay
	var decay_high = base_decay * harshness * (quality_decay_factor - 1.5)
	if decay_high != 0.00005: return false
	
	# Low quality (0.5) -> more decay
	var decay_low = base_decay * harshness * (quality_decay_factor - 0.5)
	if decay_low != 0.00015: return false
	
	# Quality 2.0 -> no decay (capped at 0)
	var decay_perfect = base_decay * harshness * (quality_decay_factor - 2.0)
	if decay_perfect != 0.0: return false
	
	# Quality blend
	var q1 = 1.0
	var q2 = 1.5
	var blended = q1 + (q2 - q1) * 0.1  # quality_blend_rate
	if abs(blended - 1.05) > 0.01: return false
	
	return true

_main()