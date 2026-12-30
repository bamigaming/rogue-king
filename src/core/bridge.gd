class_name Bridge
extends RefCounted
## A temporary Construct bridge over the Abyss (Section 6).

var square := Vector2i.ZERO
var turns_left := Config.CONSTRUCT_TURNS

func _init(p_square: Vector2i = Vector2i.ZERO, p_turns_left: int = Config.CONSTRUCT_TURNS) -> void:
	square = p_square
	turns_left = p_turns_left

func clone() -> Bridge:
	return Bridge.new(square, turns_left)
