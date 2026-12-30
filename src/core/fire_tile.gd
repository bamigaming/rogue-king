class_name FireTile
extends RefCounted
## A square left burning by a Fire Mark trail (Section 7).

var square := Vector2i.ZERO
var turns_left := Config.FIRE_MARK_TURNS

func _init(p_square: Vector2i = Vector2i.ZERO, p_turns_left: int = Config.FIRE_MARK_TURNS) -> void:
	square = p_square
	turns_left = p_turns_left

func clone() -> FireTile:
	return FireTile.new(square, turns_left)
