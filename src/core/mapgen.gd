class_name MapGen
## The run map (Task C): 3 lanes, 8 playable floors plus the boss, generated
## from the run seed. Edges never cross, never skip a floor, and every node is
## on at least one path from Floor 1 to the boss.

## Contiguous non-empty subsets of at most 2 lanes (1-2 outgoing edges).
static func _contiguous_subsets(items: Array[int]) -> Array:
	var out: Array = []
	for start in range(items.size()):
		for end in range(start, items.size()):
			var subset: Array[int] = []
			for i in range(start, end + 1):
				subset.append(items[i])
			if subset.size() <= 2:
				out.append(subset)
	return out

## Every legal way to connect `lane_count` source lanes to a row of
## `target_lanes` existing lanes: same-or-adjacent lane, 1-2 edges per source,
## no crossings (if a < c then every target of a <= every target of c) and
## every target lane receives at least one edge.
static func _edge_options(lane_count: int, target_lanes: Array[int]) -> Array:
	var per_source: Array = []
	for lane in range(lane_count):
		var adjacent: Array[int] = []
		for t in target_lanes:
			if absi(t - lane) <= 1:
				adjacent.append(t)
		per_source.append(_contiguous_subsets(adjacent))

	var combos: Array = []
	_recurse_edges(0, lane_count, per_source, target_lanes, [], combos)
	return combos

static func _recurse_edges(index: int, lane_count: int, per_source: Array, target_lanes: Array[int], current: Array, combos: Array) -> void:
	if index == lane_count:
		for i in range(lane_count - 1):
			var left: Array = current[i]
			var right: Array = current[i + 1]
			if left.is_empty() or right.is_empty():
				return
			if _array_max(left) > _array_min(right):
				return  # edges would cross
		var covered := {}
		for subset in current:
			for lane in subset:
				covered[lane] = true
		for lane in target_lanes:
			if not covered.has(lane):
				return  # an orphan node on the next floor
		combos.append(current.duplicate(true))
		return
	var options: Array = per_source[index]
	if options == null or options.is_empty():
		return
	for subset in options:
		var next_current := current.duplicate()
		next_current.append(subset)
		_recurse_edges(index + 1, lane_count, per_source, target_lanes, next_current, combos)

static func _array_max(values: Array) -> int:
	var best: int = values[0]
	for v in values:
		best = maxi(best, v)
	return best

static func _array_min(values: Array) -> int:
	var best: int = values[0]
	for v in values:
		best = mini(best, v)
	return best

## Weighted room types allowed on a floor (no Elite on floors 1-2).
static func _type_pool(floor: int) -> Array[int]:
	var pool: Array[int] = [
		Types.NodeType.NORMAL, Types.NodeType.NORMAL, Types.NodeType.NORMAL,
		Types.NodeType.REST, Types.NodeType.TREASURE,
	]
	if floor > 2:
		pool.append(Types.NodeType.ELITE)
	return pool

## Assigns room types with the placement constraints, repairing violations.
## The rng object advances in place, so only the types are returned.
static func _assign_types(rng: Rng) -> Array:
	var types: Array = []
	for row in range(Config.MAP_FLOORS):
		var floor := row + 1
		if floor == 1 or floor == Config.MAP_FLOORS:
			# Floor 1: all Normal Fights. Floor 8: all Rest Sites.
			var fixed: Array[int] = []
			for lane in range(Config.MAP_LANES):
				fixed.append(Types.NodeType.NORMAL if floor == 1 else Types.NodeType.REST)
			types.append(fixed)
			continue
		var row_types: Array[int] = []
		for lane in range(Config.MAP_LANES):
			row_types.append(rng.pick_one(_type_pool(floor)))
		# Floor 4 keeps at least one Treasure.
		if floor == 4 and not row_types.has(Types.NodeType.TREASURE):
			row_types[rng.next_int(Config.MAP_LANES)] = Types.NodeType.TREASURE
		types.append(row_types)

	# Every floor offers a visible choice: at least two distinct types.
	for row in range(1, Config.MAP_FLOORS - 1):
		var row_types: Array[int] = types[row]
		var distinct := {}
		for t in row_types:
			distinct[t] = true
		if distinct.size() != 1:
			continue
		var current: int = row_types[0]
		var alternatives: Array[int] = []
		for t in _type_pool(row + 1):
			if t != current:
				alternatives.append(t)
		row_types[rng.next_int(Config.MAP_LANES)] = rng.pick_one(alternatives)

	# No two Rest Sites or two Elites connected back to back. Floor 8 must stay
	# all Rest Sites, so a violation against it repairs the lower node instead.
	for row in range(Config.MAP_FLOORS - 1):
		var from_row: Array[int] = types[row]
		var to_row: Array[int] = types[row + 1]
		for lane in range(Config.MAP_LANES):
			for next_lane in [lane - 1, lane, lane + 1]:
				if next_lane < 0 or next_lane >= Config.MAP_LANES:
					continue
				var from_type: int = from_row[lane]
				var to_type: int = to_row[next_lane]
				if from_type != to_type or (from_type != Types.NodeType.REST and from_type != Types.NodeType.ELITE):
					continue
				if row + 1 == Config.MAP_FLOORS - 1:
					from_row[lane] = Types.NodeType.NORMAL
				else:
					to_row[next_lane] = Types.NodeType.NORMAL

	return types

## Builds the seeded map: 8 floors of 3 lanes plus the boss, centred.
static func build_map(seed_value: int) -> RunMap:
	var normalised := seed_value & 0xFFFFFFFF
	var rng := Rng.new(normalised)
	var types: Array = _assign_types(rng)

	var map := RunMap.new()
	for row in range(types.size()):
		var row_nodes: Array[MapNode] = []
		for lane in range(types[row].size()):
			row_nodes.append(MapNode.new("r%dc%d" % [row, lane], row, lane, types[row][lane]))
		map.rows.append(row_nodes)
	var boss_lane := (Config.MAP_LANES - 1) / 2
	var boss_row: Array[MapNode] = [MapNode.new("r%dc%d" % [Config.MAP_FLOORS, boss_lane], Config.MAP_FLOORS, boss_lane, Types.NodeType.BOSS)]
	map.rows.append(boss_row)

	for row in range(Config.MAP_FLOORS):
		var next_row: Array[MapNode] = map.rows[row + 1]
		var target_lanes: Array[int] = []
		for node in next_row:
			target_lanes.append(node.column)
		var options: Array = _edge_options(Config.MAP_LANES, target_lanes)
		var assignment: Array = rng.pick_one(options)
		for lane in range(Config.MAP_LANES):
			var targets: Array = assignment[lane]
			for target_lane in targets:
				map.edges.append(MapEdge.new("r%dc%d" % [row, lane], "r%dc%d" % [row + 1, target_lane]))

	return map

