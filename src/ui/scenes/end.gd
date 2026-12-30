extends Control
## The run summary: victory or defeat, with the run's final numbers.

var run: RunState

func _ready() -> void:
	run = RunStore.run
	if run == null:
		RunStore.navigate()
		return

	var victory := run.phase == Types.RunPhase.VICTORY
	var title := Label.new()
	title.text = "VICTORY" if victory else "DEFEAT"
	title.position = Vector2(470, 160)
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.3) if victory else Color(1, 0.35, 0.3))
	add_child(title)

	var detail := Label.new()
	if victory:
		detail.text = "The White King falls. The board is yours."
	else:
		detail.text = "The Black King was slain by %s." % run.defeat_cause
	detail.position = Vector2(400, 250)
	detail.add_theme_font_size_override("font_size", 20)
	detail.size = Vector2(480, 60)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(detail)

	var stats := Label.new()
	stats.text = "Battles won: %d\nTurns played: %d\nDeck size: %d\nRelics: %d" % [
		run.battles_won, run.turns_played, run.deck.size(), run.relics.size(),
	]
	stats.position = Vector2(540, 330)
	stats.add_theme_font_size_override("font_size", 16)
	add_child(stats)

	var button := Button.new()
	button.text = "Back to the menu"
	button.position = Vector2(540, 480)
	button.size = Vector2(200, 48)
	button.pressed.connect(func() -> void:
		RunStore.clear()
		RunStore.navigate())
	add_child(button)
