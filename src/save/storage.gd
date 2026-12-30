class_name Storage
## Persistence for the current run (Section 8). The run is plain data, so a
## JSON round-trip through Serialize is enough. Saves live in user:// and are
## versioned: older shapes are discarded instead of migrated.

const SAVE_PATH := "user://rogue_king_save.json"
const SAVE_VERSION := 1

static func save_run(run: RunState) -> bool:
	var payload := {"version": SAVE_VERSION, "run": Serialize.run_state_out(run)}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Storage: could not open %s for writing" % SAVE_PATH)
		return false
	file.store_string(JSON.stringify(payload))
	file.close()
	return true

## Returns the saved run, or null when there is none or the version differs.
static func load_run() -> RunState:
	if not FileAccess.file_exists(SAVE_PATH):
		return null
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()
	# JSON.new().parse() reports errors through its return code instead of
	# logging an engine error, so a corrupt save fails quietly.
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	var parsed: Variant = json.get_data()
	if parsed == null or not (parsed is Dictionary):
		return null
	if int(parsed.get("version", -1)) != SAVE_VERSION:
		return null
	var run_data: Variant = parsed.get("run")
	if run_data == null:
		return null
	return Serialize.run_state_in(run_data)

static func clear_run() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)

static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)
