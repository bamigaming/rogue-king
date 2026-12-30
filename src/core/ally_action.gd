class_name AllyAction
extends RefCounted
## What a Summoned ally does during Phase 3.

var entity_id: String
var from_square := Vector2i.ZERO
var target_square := Vector2i.ZERO
var damage := 1

func _init(p_entity_id: String = "", p_from: Vector2i = Vector2i.ZERO, p_target: Vector2i = Vector2i.ZERO, p_damage := 1) -> void:
	entity_id = p_entity_id
	from_square = p_from
	target_square = p_target
	damage = p_damage

func clone() -> AllyAction:
	return AllyAction.new(entity_id, from_square, target_square, damage)
