extends Control
## Settings screen: master volume, sound effects toggle, fullscreen toggle.
## Every control writes straight into the Settings autoload, which applies and
## persists the value; Back returns to wherever the run currently is.

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color(0.05, 0.06, 0.09)
	background.size = Vector2(1280, 720)
	add_child(background)

	var title := Label.new()
	title.text = "Settings"
	title.position = Vector2(548, 120)
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(1, 1, 0.75))
	add_child(title)

	# Master volume.
	add_child(_make_label("Master volume", Vector2(490, 240)))
	var volume_value := _make_label("%d%%" % roundi(Settings.master_volume * 100.0), Vector2(810, 266))
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Settings.master_volume
	slider.position = Vector2(490, 270)
	slider.size = Vector2(300, 24)
	slider.value_changed.connect(func(value: float) -> void:
		Settings.set_master_volume(value)
		volume_value.text = "%d%%" % roundi(value * 100.0))
	add_child(slider)
	add_child(volume_value)

	# Sound effects toggle.
	var sfx_box := CheckBox.new()
	sfx_box.text = "Sound effects"
	sfx_box.button_pressed = Settings.sfx_enabled
	sfx_box.position = Vector2(490, 330)
	sfx_box.add_theme_font_size_override("font_size", 18)
	sfx_box.toggled.connect(func(on: bool) -> void: Settings.set_sfx_enabled(on))
	add_child(sfx_box)

	# Fullscreen toggle.
	var fullscreen_box := CheckBox.new()
	fullscreen_box.text = "Fullscreen"
	fullscreen_box.button_pressed = Settings.fullscreen
	fullscreen_box.position = Vector2(490, 380)
	fullscreen_box.add_theme_font_size_override("font_size", 18)
	fullscreen_box.toggled.connect(func(on: bool) -> void: Settings.set_fullscreen(on))
	add_child(fullscreen_box)

	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(560, 470)
	back.size = Vector2(160, 44)
	back.pressed.connect(func() -> void: RunStore.navigate())
	add_child(back)

func _make_label(text_value: String, pos: Vector2) -> Label:
	var label := Label.new()
	label.text = text_value
	label.position = pos
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.9, 0.92, 0.96))
	return label