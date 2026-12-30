extends Control
## The treasure room: shows the relic or card found, then back to the map.

var run: RunState

func _ready() -> void:
	run = RunStore.run
	if run == null or run.phase != Types.RunPhase.TREASURE:
		RunStore.navigate()
		return

	var title := Label.new()
	title.text = "Treasure!"
	title.position = Vector2(540, 140)
	title.add_theme_font_size_override("font_size", 34)
	add_child(title)

	var detail := Label.new()
	if run.treasure["kind"] == "relic":
		var relic := Relics.relic_by_id(run.treasure["id"])
		detail.text = "%s\n%s" % [relic["name"], relic["description"]]
	else:
		var stats := CardDefs.card_stats(CardDefs.card_by_id(run.treasure["id"]), false)
		detail.text = "Card: %s\n%s" % [stats["name"], stats["description"]]
	detail.position = Vector2(390, 240)
	detail.add_theme_font_size_override("font_size", 20)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.size = Vector2(500, 120)
	add_child(detail)

	var button := Button.new()
	button.text = "Continue"
	button.position = Vector2(560, 420)
	button.size = Vector2(160, 48)
	button.pressed.connect(func() -> void:
		RunStore.set_run(Run.leave_treasure(run))
		RunStore.navigate())
	add_child(button)

	add_child(UIKit.make_menu_button(func() -> void: RunStore.go_to_menu()))
