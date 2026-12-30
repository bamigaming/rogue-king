class_name MoveOption
extends RefCounted
## One square a piece may attack or walk to, with the path walked through.

var target := Vector2i.ZERO
## Squares walked through: the origin is excluded, the target is included.
var path: Array[Vector2i]

func _init(p_target: Vector2i, p_path: Array[Vector2i]) -> void:
	target = p_target
	path = p_path.duplicate()
