extends Control
## The title screen: start a new run (and, later, continue a saved one).

func _ready() -> void:
	var title := Label.new()
	title.text = "ROGUE KING"
	title.position = Vector2(440, 200)
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(1, 1, 0.75))
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "A chess roguelike. You command the Black King."
	subtitle.position = Vector2(430, 280)
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.8, 0.84, 0.9))
	add_child(subtitle)

	# Continue only appears when a saved run exists.
	if RunStore.run != null:
		var continue_button := Button.new()
		continue_button.text = "Continue run (Floor %d)" % (_current_floor() + 1)
		continue_button.position = Vector2(560, 370)
		continue_button.size = Vector2(160, 44)
		continue_button.pressed.connect(func() -> void: RunStore.navigate())
		add_child(continue_button)

	var new_button := Button.new()
	new_button.text = "New Run"
	new_button.position = Vector2(560, 430)
	new_button.size = Vector2(160, 48)
	new_button.pressed.connect(_on_new_run)
	add_child(new_button)

	var settings_button := Button.new()
	settings_button.text = "Settings"
	settings_button.position = Vector2(560, 490)
	settings_button.size = Vector2(160, 40)
	settings_button.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://src/ui/scenes/settings.tscn"))
	add_child(settings_button)

	var admin_button := Button.new()
	admin_button.text = "Admin Settings"
	admin_button.position = Vector2(560, 540)
	admin_button.size = Vector2(160, 40)
	admin_button.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://src/ui/scenes/admin_settings.tscn"))
	add_child(admin_button)

	var quit_button := Button.new()
	quit_button.text = "Quit"
	quit_button.position = Vector2(560, 590)
	quit_button.size = Vector2(160, 40)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	add_child(quit_button)

func _current_floor() -> int:
	if RunStore.run == null or RunStore.run.current_node_id == "":
		return 0
	var node := RunStore.run.map.node_by_id(RunStore.run.current_node_id)
	return node.row if node != null else 0

func _on_new_run() -> void:
	RunStore.new_run(Config.DEFAULT_SEED)
	RunStore.navigate()
