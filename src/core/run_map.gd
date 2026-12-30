class_name RunMap
extends RefCounted
## The run map: 8 floors of 3 lanes plus the boss row, and the edges between
## them. Rows hold Array[MapNode]; the boss row has exactly one node.

var rows: Array = []
var edges: Array[MapEdge] = []

func clone() -> RunMap:
	var copy := RunMap.new()
	for row in rows:
		var row_copy: Array[MapNode] = []
		for node in row:
			row_copy.append(node.clone())
		copy.rows.append(row_copy)
	for edge in edges:
		copy.edges.append(edge.clone())
	return copy

func node_by_id(id: String) -> MapNode:
	for row in rows:
		for node in row:
			if node.id == id:
				return node
	return null
