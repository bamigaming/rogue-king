extends Control
## The post-battle reward: three cards or skip.

var run: RunState

func _ready() -> void:
	run = RunStore.run
	if run == null or run.phase != Types.RunPhase.REWARD:
		RunStore.navigate()
		return

	var title := Label.new()
	title.text = "Victory! Choose a card."
	title.position = Vector2(440, 120)
	title.add_theme_font_size_override("font_size", 30)
	add_child(title)

	for i in range(run.reward.size()):
		var instance_id: String = run.reward[i]
		var card := CardDefs.card_by_id(instance_id)
		var stats := CardDefs.card_stats(card, false)
		var button := Button.new()
		button.text = "%s\n%s\nCost %d" % [stats["name"], stats["description"], stats["cost"]]
		button.position = Vector2(240 + i * 280, 240)
		button.size = Vector2(250, 140)
		# Long description lines wrap instead of clipping (set() keeps this
		# safe even on engine versions without Button.autowrap_mode).
		button.set("autowrap_mode", TextServer.AUTOWRAP_WORD_SMART)
		var chosen := instance_id
		button.pressed.connect(func() -> void: _choose(chosen))
		add_child(button)

	var skip := Button.new()
	skip.text = "Skip the reward"
	skip.position = Vector2(560, 440)
	skip.size = Vector2(160, 44)
	skip.pressed.connect(func() -> void: _choose(""))
	add_child(skip)

	add_child(UIKit.make_menu_button(func() -> void: RunStore.go_to_menu()))

func _choose(instance_id: String) -> void:
	RunStore.set_run(Run.choose_reward(run, instance_id))
	RunStore.navigate()
