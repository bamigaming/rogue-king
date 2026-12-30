extends Node
## Entry scene: routes to the right screen based on the RunStore state.

func _ready() -> void:
	RunStore.navigate()
