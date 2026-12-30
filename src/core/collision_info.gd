class_name CollisionInfo
extends RefCounted
## A charge interrupted by a Blocker before its final square (Follow-up 2, Task 1).

var blocker_id: String
## The square the slider stopped on (its own square when blocked on the first step).
var stop := Vector2i.ZERO

func _init(p_blocker_id: String = "", p_stop: Vector2i = Vector2i.ZERO) -> void:
	blocker_id = p_blocker_id
	stop = p_stop

func clone() -> CollisionInfo:
	return CollisionInfo.new(blocker_id, stop)
