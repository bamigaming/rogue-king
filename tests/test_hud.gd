extends GutTest
## Regression: the HUD script must load (parse OK) and the stats panel must be
## populated. Guards against the set_state/set_hint split that left the HUD
## script unparseable, which blanked the whole right-hand panel.

func test_hud_script_parses() -> void:
	var script = load("res://src/ui/hud_view.gd")
	assert_true(script != null, "hud_view.gd must parse")
	assert_true(script.can_instantiate(), "hud_view.gd must be instantiable")


func test_battle_scene_populates_the_stats_panel() -> void:
	var saved_run = RunStore.run
	RunStore.run = null  # force the standalone battle path (fresh, deterministic)
	var battle = load("res://src/ui/scenes/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame

	var hud = battle.get_node("HUD")
	assert_true(hud.get_script() != null, "the HUD node must keep its script")
	assert_true(hud._labels["authority"].text.begins_with("Authority:"),
		"the Authority label must be filled")
	assert_true(hud._labels["turn"].text.begins_with("Turn"),
		"the turn label must be filled")
	assert_true(hud._log_label.text.length() > 0, "the battle log must not be empty")
	assert_false(hud._end_button.disabled, "End Turn must be enabled in the chaos phase")

	battle.queue_free()
	RunStore.run = saved_run
