class_name SettingsStore
## Persistence for user settings (volume, sfx, fullscreen). Plain JSON in
## user://; a missing or corrupt file falls back to defaults quietly, mirroring
## the versioned-save policy of Storage.

const SETTINGS_PATH := "user://rogue_king_settings.json"

static func save_settings(data: Dictionary) -> bool:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SettingsStore: could not open %s for writing" % SETTINGS_PATH)
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return true

## Returns the stored settings, or {} when there is none or the file is corrupt.
static func load_settings() -> Dictionary:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return {}
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	# JSON.new().parse() reports errors through its return code instead of
	# logging an engine error, so a corrupt file fails quietly.
	var json := JSON.new()
	if json.parse(text) != OK:
		return {}
	var parsed: Variant = json.get_data()
	if parsed == null or not (parsed is Dictionary):
		return {}
	return parsed

static func clear_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(SETTINGS_PATH)