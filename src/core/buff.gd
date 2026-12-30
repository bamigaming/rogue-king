class_name Buff
extends RefCounted
## A temporary effect carried by an Entity (at most one, invariant 5).
## turns_left == -1 means "until the end of the battle".

var id: int = Types.BuffId.FIRE_MARK
var turns_left := -1

func _init(p_id: int = Types.BuffId.FIRE_MARK, p_turns_left: int = -1) -> void:
	id = p_id
	turns_left = p_turns_left

func clone() -> Buff:
	return Buff.new(id, turns_left)
