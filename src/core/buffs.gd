class_name Buffs
## Buff helpers (Section 7).
##
## An Entity carries at most one Buff (invariant 5), so applying a Buff always
## replaces the previous one. Fire Mark trails live on the board, not on the
## entity, and burn for FIRE_MARK_TURNS turns.

static func has_buff(entity: Entity, id: int) -> bool:
	return entity.buff != null and entity.buff.id == id

## Invariant 5: replace, never stack.
static func grant_buff(entities: Array[Entity], entity_id: String, id: int, turns_left := -1) -> Array[Entity]:
	var out: Array[Entity] = []
	for entity in entities:
		if entity.id == entity_id:
			var copy := entity.clone()
			copy.buff = Buff.new(id, turns_left)
			out.append(copy)
		else:
			out.append(entity)
	return out

## Ages finite Buffs by one turn and clears the ones that ran out.
static func tick_buffs(entities: Array[Entity]) -> Array[Entity]:
	var out: Array[Entity] = []
	for entity in entities:
		if entity.buff == null or entity.buff.turns_left < 0:
			out.append(entity)
			continue
		var turns_left := entity.buff.turns_left - 1
		var copy := entity.clone()
		copy.buff = Buff.new(entity.buff.id, turns_left) if turns_left > 0 else null
		out.append(copy)
	return out

## Adds or refreshes fire on the given squares. The Abyss cannot burn.
static func add_fire(state: GameState, squares: Array) -> GameState:
	var next_state := state.clone()
	for sq in squares:
		if Board.is_abyss(state.board, sq):
			continue
		var kept: Array[FireTile] = []
		for tile in next_state.fire:
			if tile.square != sq:
				kept.append(tile)
		kept.append(FireTile.new(sq, Config.FIRE_MARK_TURNS))
		next_state.fire = kept
	return next_state

## Ages fire by one turn and removes the squares that burned out.
static func tick_fire(fire: Array[FireTile]) -> Array[FireTile]:
	var out: Array[FireTile] = []
	for tile in fire:
		if tile.turns_left - 1 > 0:
			out.append(FireTile.new(tile.square, tile.turns_left - 1))
	return out

## The straight line from `from` to `to`: `from` excluded, `to` included.
static func line_between(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var dx := to.x - from.x
	var dy := to.y - from.y
	if dx != 0 and dy != 0:
		var single: Array[Vector2i] = [to]
		return single
	var steps := maxi(absi(dx), absi(dy))
	var squares: Array[Vector2i] = []
	if steps == 0:
		return squares
	var sx := signi(dx)
	var sy := signi(dy)
	for i in range(1, steps + 1):
		squares.append(Vector2i(from.x + sx * i, from.y + sy * i))
	return squares
