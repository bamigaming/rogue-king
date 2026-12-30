extends GutTest
## Map generation property tests (port of tests/mapgen behaviour): 200 seeds
## must all produce a legal map.

const SEED_COUNT := 200

func test_builds_nine_rows_with_the_boss_centred() -> void:
	var map := MapGen.build_map(12345)
	assert_eq(map.rows.size(), Config.MAP_FLOORS + 1, "8 floors plus the boss row")
	for row in range(Config.MAP_FLOORS):
		assert_eq(map.rows[row].size(), Config.MAP_LANES)
	var boss_row: Array[MapNode] = map.rows[Config.MAP_FLOORS]
	assert_eq(boss_row.size(), 1)
	assert_eq(boss_row[0].type, Types.NodeType.BOSS)
	assert_eq(boss_row[0].column, 1, "the boss sits on the centre lane")

func test_floor_1_is_all_normal_and_floor_8_is_all_rest() -> void:
	var map := MapGen.build_map(12345)
	for node in map.rows[0]:
		assert_eq(node.type, Types.NodeType.NORMAL)
	for node in map.rows[Config.MAP_FLOORS - 1]:
		assert_eq(node.type, Types.NodeType.REST)

func test_floor_4_keeps_a_treasure() -> void:
	for seed_offset in range(20):
		var map := MapGen.build_map(1000 + seed_offset)
		var has_treasure := false
		for node in map.rows[3]:
			if node.type == Types.NodeType.TREASURE:
				has_treasure = true
		assert_true(has_treasure, "floor 4 of seed %d offers a treasure" % (1000 + seed_offset))

func test_two_hundred_seeds_produce_legal_maps() -> void:
	for i in range(SEED_COUNT):
		var map := MapGen.build_map(20261111 + i * 7919)
		_assert_legal_map(map, 20261111 + i * 7919)

func _assert_legal_map(map: RunMap, seed_value: int) -> void:
	# Every node id is unique and every edge connects existing nodes.
	var ids := {}
	for row in map.rows:
		for node in row:
			assert_false(ids.has(node.id), "duplicate node id %s (seed %d)" % [node.id, seed_value])
			ids[node.id] = true
	for edge in map.edges:
		assert_true(ids.has(edge.from_id), "edge from missing node (seed %d)" % seed_value)
		assert_true(ids.has(edge.to_id), "edge to missing node (seed %d)" % seed_value)

	# Edges only connect consecutive rows.
	for edge in map.edges:
		var from_node := map.node_by_id(edge.from_id)
		var to_node := map.node_by_id(edge.to_id)
		assert_eq(to_node.row, from_node.row + 1, "edges never skip a floor (seed %d)" % seed_value)
		assert_true(absi(to_node.column - from_node.column) <= 1, "edges stay in the same or adjacent lane (seed %d)" % seed_value)

	# No crossings: if a < c then every target of a <= every target of c.
	for row in range(Config.MAP_FLOORS):
		var row_edges := {}
		for edge in map.edges:
			if map.node_by_id(edge.from_id).row == row:
				var from_column := map.node_by_id(edge.from_id).column
				if not row_edges.has(from_column):
					row_edges[from_column] = []
				row_edges[from_column].append(map.node_by_id(edge.to_id).column)
		for a in row_edges:
			for c in row_edges:
				if a < c:
					assert_true(_array_max(row_edges[a]) <= _array_min(row_edges[c]), "edges cross on row %d (seed %d)" % [row, seed_value])

	# Every node is on at least one path from floor 1 to the boss: walk forward.
	var reachable := {}
	for node in map.rows[0]:
		reachable[node.id] = true
	for row in range(Config.MAP_FLOORS):
		var next_reachable := {}
		for edge in map.edges:
			var from_node := map.node_by_id(edge.from_id)
			if from_node.row == row and reachable.has(edge.from_id):
				next_reachable[edge.to_id] = true
		for id in next_reachable:
			reachable[id] = true
	var boss: MapNode = map.rows[Config.MAP_FLOORS][0]
	assert_true(reachable.has(boss.id), "the boss is reachable (seed %d)" % seed_value)
	for row in map.rows:
		for node in row:
			assert_true(reachable.has(node.id), "node %s is reachable (seed %d)" % [node.id, seed_value])

	# No two Rest Sites or two Elites connected back to back.
	for edge in map.edges:
		var from_type := map.node_by_id(edge.from_id).type
		var to_type := map.node_by_id(edge.to_id).type
		if from_type == to_type and (from_type == Types.NodeType.REST or from_type == Types.NodeType.ELITE):
			fail_test("back-to-back %s nodes on seed %d" % ["rest" if from_type == Types.NodeType.REST else "elite", seed_value])

func test_same_seed_builds_the_same_map() -> void:
	var first := MapGen.build_map(777)
	var second := MapGen.build_map(777)
	assert_eq(first.rows.size(), second.rows.size())
	for row in range(first.rows.size()):
		for lane in range(first.rows[row].size()):
			assert_eq(first.rows[row][lane].type, second.rows[row][lane].type)
	assert_eq(first.edges.size(), second.edges.size())

func _array_max(values: Array) -> int:
	var best: int = values[0]
	for v in values:
		best = maxi(best, v)
	return best

func _array_min(values: Array) -> int:
	var best: int = values[0]
	for v in values:
		best = mini(best, v)
	return best

