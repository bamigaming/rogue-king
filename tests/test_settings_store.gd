extends GutTest
## SettingsStore persistence: round-trip plus corrupt/missing file fallback.

func _remove_settings_file() -> void:
	if FileAccess.file_exists(SettingsStore.SETTINGS_PATH):
		DirAccess.remove_absolute(SettingsStore.SETTINGS_PATH)

func test_round_trip() -> void:
	_remove_settings_file()
	var data := {"master_volume": 0.5, "sfx_enabled": false, "fullscreen": true}
	assert_true(SettingsStore.save_settings(data))
	var loaded := SettingsStore.load_settings()
	assert_eq(loaded.get("master_volume"), 0.5)
	assert_eq(loaded.get("sfx_enabled"), false)
	assert_eq(loaded.get("fullscreen"), true)
	_remove_settings_file()

func test_missing_file_returns_empty() -> void:
	_remove_settings_file()
	assert_eq(SettingsStore.load_settings(), {})

func test_corrupt_file_returns_empty() -> void:
	_remove_settings_file()
	var file := FileAccess.open(SettingsStore.SETTINGS_PATH, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	assert_eq(SettingsStore.load_settings(), {})
	_remove_settings_file()

func test_non_dictionary_json_returns_empty() -> void:
	_remove_settings_file()
	var file := FileAccess.open(SettingsStore.SETTINGS_PATH, FileAccess.WRITE)
	file.store_string("[1, 2, 3]")
	file.close()
	assert_eq(SettingsStore.load_settings(), {})
	_remove_settings_file()