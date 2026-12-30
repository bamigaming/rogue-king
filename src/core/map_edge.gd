class_name MapEdge
extends RefCounted
## One directed connection between two map nodes.

var from_id := ""
var to_id := ""

func _init(p_from := "", p_to := "") -> void:
	from_id = p_from
	to_id = p_to

func clone() -> MapEdge:
	return MapEdge.new(from_id, to_id)
