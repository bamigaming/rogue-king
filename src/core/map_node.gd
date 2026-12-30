class_name MapNode
extends RefCounted
## One room on the run map (port of the MapNode interface in types.ts).

var id := ""
var row := 0
var column := 0
var type: int = Types.NodeType.NORMAL

func _init(p_id := "", p_row := 0, p_column := 0, p_type := Types.NodeType.NORMAL) -> void:
	id = p_id
	row = p_row
	column = p_column
	type = p_type

func clone() -> MapNode:
	return MapNode.new(id, row, column, type)
