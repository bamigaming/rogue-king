extends Node
## Autoload: user settings. Holds the live values, applies them to the engine
## (Master audio bus, window mode) and persists them through SettingsStore.
## Scenes read the values directly and change them through the setters, which
## apply and save in one step.

signal settings_changed

const DEFAULT_MASTER_VOLUME := 0.8

var master_volume := DEFAULT_MASTER_VOLUME
var sfx_enabled := true
var fullscreen := false
## Admin/balance rules (Admin Settings screen). Defaults for new runs and,
## through set_admin_rules(), applied live to the running run and battle.
var admin_rules := RulesConfig.new()

signal admin_rules_changed

func _ready() -> void:
	load_settings()
	apply()

func load_settings() -> void:
	var data := SettingsStore.load_settings()
	master_volume = clampf(float(data.get("master_volume", DEFAULT_MASTER_VOLUME)), 0.0, 1.0)
	sfx_enabled = bool(data.get("sfx_enabled", true))
	fullscreen = bool(data.get("fullscreen", false))
	admin_rules = RulesConfig.from_dict(data.get("admin_rules", {}))

func save_settings() -> void:
	SettingsStore.save_settings({
		"master_volume": master_volume,
		"sfx_enabled": sfx_enabled,
		"fullscreen": fullscreen,
		"admin_rules": admin_rules.to_dict(),
	})
	settings_changed.emit()

## Pushes the current values into the engine (audio bus + window mode).
func apply() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_mute(bus, master_volume <= 0.001)
	var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != wanted:
		DisplayServer.window_set_mode(wanted)

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	apply()
	save_settings()

func set_sfx_enabled(value: bool) -> void:
	sfx_enabled = value
	save_settings()

func set_fullscreen(value: bool) -> void:
	fullscreen = value
	apply()
	save_settings()

## Replaces the admin rules, persists them, and pushes them into the running
## run (and its live battle) so balance tweaks apply immediately while
## playtesting. New runs start from these rules too.
func set_admin_rules(rules: RulesConfig) -> void:
	admin_rules = rules.clone()
	save_settings()
	if RunStore.run != null:
		RunStore.run.rules = admin_rules.clone()
		if RunStore.run.battle != null:
			RunStore.run.battle.rules = admin_rules.clone()
		RunStore.set_run(RunStore.run)
	admin_rules_changed.emit()