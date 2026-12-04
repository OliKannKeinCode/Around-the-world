extends RefCounted
class_name SaveSystem

static var SAVE_VERSION: int = 1
static var SAVE_SLOTS: int = 5
static var AUTOSAVE_SLOT: int = 0

signal save_completed(slot: int, success: bool)
signal load_completed(slot: int, success: bool)
signal export_ready(data: String)
signal import_result(success: bool, message: String)

var game_state_ref = null  # Set by GameState._ready()

func _init():
	pass

func save_game(slot: int = -1, is_autosave: bool = false) -> bool:
	if game_state_ref == null:
		push_error("SaveSystem: game_state_ref not set")
		return false
	
	var target_slot = slot if slot >= 0 else AUTOSAVE_SLOT
	
	var save_data = _create_save_data()
	save_data.slot = target_slot
	save_data.is_autosave = is_autosave
	save_data.timestamp = Time.get_unix_time_from_system()
	save_data.playtime = game_state_ref.game_time
	save_data.dynasty = game_state_ref.prestige.dynasty_count
	save_data.planet = game_state_ref.prestige.current_planet
	save_data.rng_state = game_state_ref.rng.get_state()
	save_data.version = SAVE_VERSION
	
	var json_string = JSON.stringify(save_data, "\t")
	
	# Validate before writing
	if not _validate_save_data(save_data):
		push_error("SaveSystem: Save data validation failed")
		return false
	
	# Write to file
	var file_path = _get_save_path(target_slot)
	var backup_path = file_path + ".bak"
	
	# Backup existing save
	if FileAccess.file_exists(file_path):
		var backup_file = FileAccess.open(backup_path, FileAccess.WRITE)
		if backup_file:
			var current_data = FileAccess.get_file_as_string(file_path)
			backup_file.store_string(current_data)
			backup_file.close()
	
	# Write new save
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if not file:
		push_error("SaveSystem: Could not open save file for writing: %s" % file_path)
		return false
	
	file.store_string(json_string)
	file.close()
	
	emit_signal("save_completed", target_slot, true)
	return true

func load_game(slot: int = 0) -> bool:
	var file_path = _get_save_path(slot)
	if not FileAccess.file_exists(file_path):
		push_error("SaveSystem: Save file not found: %s" % file_path)
		emit_signal("load_completed", slot, false)
		return false
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file:
		push_error("SaveSystem: Could not open save file: %s" % file_path)
		emit_signal("load_completed", slot, false)
		return false
	
	var json_string = file.get_as_text()
	file.close()
	
	var parse_result = JSON.parse_string(json_string)
	if not parse_result:
		push_error("SaveSystem: JSON parse failed")
		emit_signal("load_completed", slot, false)
		return false
	
	var save_data = parse_result
	
	# Migrate if needed
	if save_data.version != SAVE_VERSION:
		save_data = _migrate_save_data(save_data)
		if not save_data:
			push_error("SaveSystem: Migration failed")
			emit_signal("load_completed", slot, false)
			return false
	
	# Validate
	if not _validate_save_data(save_data):
		push_error("SaveSystem: Loaded save data validation failed")
		# Try backup
		return _try_load_backup(slot)
	
	# Apply to game state
	var success = _apply_save_data(save_data)
	emit_signal("load_completed", slot, success)
	return success

func _try_load_backup(slot: int) -> bool:
	var backup_path = _get_save_path(slot) + ".bak"
	if not FileAccess.file_exists(backup_path):
		return false
	
	var file = FileAccess.open(backup_path, FileAccess.READ)
	if not file: return false
	
	var json_string = file.get_as_text()
	file.close()
	
	var parse_result = JSON.parse_string(json_string)
	if not parse_result: return false
	
	var save_data = parse_result
	if not _validate_save_data(save_data): return false
	
	var success = _apply_save_data(save_data)
	emit_signal("load_completed", slot, success)
	return success

func export_save(slot: int = 0) -> String:
	var file_path = _get_save_path(slot)
	if not FileAccess.file_exists(file_path):
		return ""
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	var json_string = file.get_as_text()
	file.close()
	
	# Encode as base64 for sharing
	return Base64.encode(json_string.to_utf8_buffer())

func import_save(base64_string: String, slot: int = -1) -> bool:
	var decoded = Base64.decode(base64_string)
	if decoded.size() == 0:
		emit_signal("import_result", false, "Invalid base64 data")
		return false
	
	var json_string = decoded.get_string_from_utf8()
	var parse_result = JSON.parse_string(json_string)
	if not parse_result:
		emit_signal("import_result", false, "Invalid JSON data")
		return false
	
	var save_data = parse_result
	if save_data.version != SAVE_VERSION:
		save_data = _migrate_save_data(save_data)
		if not save_data:
			emit_signal("import_result", false, "Migration failed")
			return false
	
	if not _validate_save_data(save_data):
		emit_signal("import_result", false, "Save data validation failed")
		return false
	
	var target_slot = slot if slot >= 0 else AUTOSAVE_SLOT
	var success = _apply_save_data(save_data)
	
	if success:
		save_game(target_slot)
		emit_signal("import_result", true, "Import successful")
	else:
		emit_signal("import_result", false, "Failed to apply save data")
	
	return success

func get_save_info(slot: int) -> Dictionary:
	var file_path = _get_save_path(slot)
	if not FileAccess.file_exists(file_path):
		return {"exists": false}
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	var json_string = file.get_as_text()
	file.close()
	
	var parse_result = JSON.parse_string(json_string)
	if not parse_result:
		return {"exists": true, "corrupted": true}
	
	var data = parse_result
	return {
		"exists": true,
		"version": data.version,
		"timestamp": data.timestamp,
		"playtime": data.playtime,
		"dynasty": data.dynasty,
		"planet": data.planet,
		"wall_percentage": data.game_state.wall.percentage if data.game_state.has("wall") else 0,
		"is_autosave": data.is_autosave
	}

func delete_save(slot: int) -> bool:
	var file_path = _get_save_path(slot)
	var backup_path = file_path + ".bak"
	var deleted = false
	
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(file_path)
		deleted = true
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_path)
	
	return deleted

func _create_save_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"game_state": game_state_ref.serialize(),
		"statistics": game_state_ref.statistics.serialize(),
		"technology": game_state_ref.technology.serialize(),
		"buildings": game_state_ref.buildings.serialize(),
		"workers": game_state_ref.workers.serialize(),
		"resources": game_state_ref.resources,
		"wall": game_state_ref.wall.serialize(),
		"world_map": game_state_ref.world_map.serialize(),
		"events": game_state_ref.events.serialize(),
		"prestige": game_state_ref.prestige.serialize(),
		"achievements": game_state_ref.achievements.serialize(),
		"modifiers": game_state_ref.modifiers.serialize(),
		"settings": game_state_ref.settings.serialize()
	}

func _apply_save_data(data: Dictionary) -> bool:
	if game_state_ref == null:
		return false
	
	try:
		game_state_ref.deserialize(data)
		return true
	except:
		push_error("SaveSystem: Deserialization failed: " + get_stack_trace())
		return false

func _validate_save_data(data: Dictionary) -> bool:
	# Check required fields
	var required = ["version", "game_state", "resources", "wall", "prestige"]
	for field in required:
		if not data.has(field):
			push_error("SaveSystem: Missing required field: %s" % field)
			return false
	
	# Check version
	if data.version > SAVE_VERSION:
		push_error("SaveSystem: Save version newer than game version")
		return false
	
	# Validate resources (no NaN/Infinity, no negative unless allowed)
	for res_id in data.resources:
		var value = data.resources[res_id]
		if not MathUtils.is_finite(value):
			push_error("SaveSystem: Invalid resource value: %s = %s" % [res_id, value])
			return false
	
	# Validate wall progress
	if data.wall.has("meters_built"):
		var meters = data.wall.meters_built
		if not MathUtils.is_finite(meters) or meters < 0:
			push_error("SaveSystem: Invalid wall meters")
			return false
	
	# Validate playtime
	if data.has("playtime"):
		var time = data.playtime
		if not MathUtils.is_finite(time) or time < 0:
			push_error("SaveSystem: Invalid playtime")
			return false
	
	return true

func _migrate_save_data(data: Dictionary) -> Dictionary:
	var from_version = data.version
	var to_version = SAVE_VERSION
	
	print("SaveSystem: Migrating save from v%s to v%s" % [from_version, to_version])
	
	# Apply migrations sequentially
	for v in range(from_version + 1, to_version + 1):
		data = _apply_migration(data, v)
		if not data:
			return null
		data.version = v
	
	return data

func _apply_migration(data: Dictionary, target_version: int) -> Dictionary:
	match target_version:
		1:
			# Initial version, no migration needed
			return data
		# Add future migrations here
		# 2: return _migrate_v1_to_v2(data)
	
	push_error("SaveSystem: No migration path to version %s" % target_version)
	return null

func _get_save_path(slot: int) -> String:
	var save_dir = "user://saves/"
	if not DirAccess.dir_exists_absolute(save_dir):
		DirAccess.make_dir_recursive_absolute(save_dir)
	return save_dir + "save_slot_%d.json" % slot

func get_autosave_interval() -> float:
	if game_state_ref and game_state_ref.config:
		return game_state_ref.config.autosave_interval_seconds
	return 60.0