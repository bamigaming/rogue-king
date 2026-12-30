extends Node
## Autoload singleton holding the current run (port of the React app's run
## context). Scenes read and replace the run through here; nothing else keeps
## run state, so scene switches never lose progress.

signal run_changed

var run: RunState = null

func _ready() -> void:
	# Resume a saved run on startup, if there is one.
	run = Storage.load_run()

func new_run(seed_value: int = Config.DEFAULT_SEED) -> void:
	run = Run.create_run(seed_value, Settings.admin_rules)
	Storage.save_run(run)
	run_changed.emit()

func set_run(next_run: RunState) -> void:
	run = next_run
	Storage.save_run(run)
	run_changed.emit()

func clear() -> void:
	run = null
	Storage.clear_run()
	run_changed.emit()

## The scene file that matches the current run phase (or the menu).
func route_scene() -> String:
	if run == null:
		return "res://src/ui/scenes/menu.tscn"
	match run.phase:
		Types.RunPhase.MAP:
			return "res://src/ui/scenes/map.tscn"
		Types.RunPhase.BATTLE:
			return "res://src/ui/scenes/battle.tscn"
		Types.RunPhase.REWARD:
			return "res://src/ui/scenes/reward.tscn"
		Types.RunPhase.REST:
			return "res://src/ui/scenes/rest.tscn"
		Types.RunPhase.TREASURE:
			return "res://src/ui/scenes/treasure.tscn"
		Types.RunPhase.VICTORY, Types.RunPhase.DEFEAT:
			return "res://src/ui/scenes/end.tscn"
	return "res://src/ui/scenes/menu.tscn"

func navigate() -> void:
	# Deferred: scene changes are illegal while the tree is busy adding children
	# (e.g. when a scene's _ready triggers the navigation).
	get_tree().change_scene_to_file.call_deferred(route_scene())

## Leaves for the title screen without touching the run, so Continue keeps
## working. Used by the in-game Menu buttons.
func go_to_menu() -> void:
	get_tree().change_scene_to_file.call_deferred("res://src/ui/scenes/menu.tscn")
