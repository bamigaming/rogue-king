class_name Cards
## Card targeting and effect application (Section 6).
##
## valid_targets answers "where may this card be dropped?" and play_card
## composes the card's effect primitives. Both are pure functions.

## Reason the last illegal play was rejected (for debugging and tests).
static var last_error := ""

## Every square the card may be dropped on, given the current board.
static func valid_targets(state: GameState, card: Dictionary, upgraded := false) -> Array[Vector2i]:
	var king := Entities.player_king(state.entities)
	if king == null:
		return []
	var stats := CardDefs.card_stats(card, upgraded)
	var out: Array[Vector2i] = []
	for sq in Board.all_squares():
		if _matches_tile(state, sq, stats["targeting"]) and _matches_pattern(state, king.square, sq, stats["targeting"]["pattern"]):
			out.append(sq)
	return out

static func play_card(state: GameState, instance_id: String, target: Vector2i) -> GameState:
	if state.phase != Types.Phase.CHAOS:
		_illegal("play-card is only legal in the chaos phase, not %s" % Types.phase_name(state.phase))
		return state
	if not state.hand.has(instance_id):
		_illegal("card %s is not in the hand" % instance_id)
		return state

	var card := CardDefs.card_by_id(instance_id)
	var stats := CardDefs.card_stats(card, state.upgraded.has(instance_id))
	var discount := 1 if (Relics.has_relic(state.relics, Types.RelicId.GRAVE_SIGIL) and state.cards_played == 0) else 0
	var cost: int = maxi(0, stats["cost"] - discount)

	if state.authority < cost:
		_illegal("not enough Authority for %s" % stats["name"])
		return state
	var legal := false
	for sq in valid_targets(state, card, false):
		if sq == target:
			legal = true
			break
	if not legal:
		_illegal("%s cannot target %s" % [stats["name"], Board.square_name(target)])
		return state

	var next_state := state.clone()
	next_state.authority = state.authority - cost
	next_state.cards_played = state.cards_played + 1
	for effect in stats["effects"]:
		next_state = _apply_effect(next_state, effect, target)

	next_state.hand.erase(instance_id)
	next_state.discard_pile.append(instance_id)
	next_state.log.append("Played %s on %s." % [stats["name"], Board.square_name(target)])
	Invariants.assert_invariants(next_state)
	return next_state

static func _apply_effect(state: GameState, effect: Dictionary, target: Vector2i) -> GameState:
	match effect["type"]:
		Types.EffectType.MOVE:
			return _move_king(state, target)
		Types.EffectType.DAMAGE:
			return _damage_at(state, target, effect["amount"])
		Types.EffectType.PUSH:
			return _push_at(state, target, effect["distance"])
		Types.EffectType.SUMMON:
			return _summon_at(state, target, effect["kind"])
		Types.EffectType.SET_TILE:
			return _set_tile_at(state, target, effect["tile"], effect["turns"])
		Types.EffectType.SWAP_TILE:
			return _swap_tile_at(state, target)
		Types.EffectType.APPLY_BUFF:
			return _apply_buff_at(state, target, effect["buff"])
		Types.EffectType.DRAW:
			return _draw_at(state, effect["count"])
		Types.EffectType.GAIN_AUTHORITY:
			var next_state := state.clone()
			next_state.authority = state.authority + effect["amount"]
			return next_state
	return state

static func _matches_tile(state: GameState, sq: Vector2i, targeting: Dictionary) -> bool:
	var abyss := Board.is_abyss(state.board, sq)
	var occupant := Board.entity_at(state.entities, sq)
	match targeting["tile"]:
		Types.TargetTile.EMPTY:
			return not abyss and occupant == null
		Types.TargetTile.ABYSS:
			return abyss
		Types.TargetTile.PIECE:
			return occupant != null
		Types.TargetTile.ALLY:
			return occupant != null and occupant.side == Types.Side.BLACK
		Types.TargetTile.ANY:
			return true
	return false

static func _matches_pattern(state: GameState, from: Vector2i, sq: Vector2i, pattern: int) -> bool:
	match pattern:
		Types.TargetPattern.ANY:
			return true
		Types.TargetPattern.SELF:
			return from == sq
		Types.TargetPattern.CLOSE:
			return Board.chebyshev(from, sq) <= 2
		Types.TargetPattern.ADJACENT:
			return Board.chebyshev(from, sq) == 1
		Types.TargetPattern.KNIGHT:
			var dx: int = absi(from.x - sq.x)
			var dy: int = absi(from.y - sq.y)
			return (dx == 1 and dy == 2) or (dx == 2 and dy == 1)
		Types.TargetPattern.LINE_2:
			return _is_clear_line(state, from, sq, 2, 2)
		Types.TargetPattern.LINE_3:
			return _is_clear_line(state, from, sq, 1, 3)
		Types.TargetPattern.NEAR_2:
			var distance := Board.chebyshev(from, sq)
			return distance >= 1 and distance <= 2
	return false

## Straight line from `from` to `to` with every intermediate square clear.
static func _is_clear_line(state: GameState, from: Vector2i, to: Vector2i, min_dist: int, max_dist: int) -> bool:
	var dx := to.x - from.x
	var dy := to.y - from.y
	if dx != 0 and dy != 0:
		return false
	var distance := absi(dx) + absi(dy)
	if distance < min_dist or distance > max_dist:
		return false

	var direction := Board.step(from, to)
	var current := from + direction
	while current != to:
		if Board.is_abyss(state.board, current) or Board.entity_at(state.entities, current) != null:
			return false
		current += direction
	return true

static func _move_king(state: GameState, target: Vector2i) -> GameState:
	var king := Entities.player_king(state.entities)
	if king == null:
		return state
	var entities: Array[Entity] = []
	for entity in state.entities:
		if entity.id == king.id:
			var moved := entity.clone()
			moved.square = target
			entities.append(moved)
		else:
			entities.append(entity)
	var next_state := state.clone()
	next_state.entities = entities
	if Buffs.has_buff(king, Types.BuffId.FIRE_MARK):
		next_state = Buffs.add_fire(next_state, Buffs.line_between(king.square, target))
	return next_state

static func _damage_at(state: GameState, target: Vector2i, amount: int) -> GameState:
	var victim := Board.entity_at(state.entities, target)
	if victim == null:
		return state
	var result := Resolution.damage(state.entities, victim.id, amount)
	var next_state := state.clone()
	next_state.entities = result["entities"]
	return next_state

static func _push_at(state: GameState, target: Vector2i, distance: int) -> GameState:
	var victim := Board.entity_at(state.entities, target)
	var king := Entities.player_king(state.entities)
	if victim == null or king == null:
		return state
	var direction := Board.step(king.square, target)
	if direction == Vector2i.ZERO:
		return state
	return _push_entity(state, victim.id, direction, distance)

## Pushes one entity away from the King. A blocked square stops the push
## (Section 10 default) and an Abyss square is an Instant Kill (invariant 7).
static func _push_entity(state: GameState, entity_id: String, direction: Vector2i, distance: int) -> GameState:
	var pushed := Board.entity_by_id(state.entities, entity_id)
	var leaves_fire: bool = pushed != null and Buffs.has_buff(pushed, Types.BuffId.FIRE_MARK)
	var entities := state.entities
	var entered: Array[Vector2i] = []
	var king_slain_by: Variant = state.king_slain_by

	for i in range(distance):
		var current := Board.entity_by_id(entities, entity_id)
		if current == null:
			break
		var next := current.square + direction
		if not Board.in_bounds(next):
			break
		if Board.is_abyss(state.board, next):
			if current.side == Types.Side.BLACK and current.kind == Types.EntityKind.KING:
				king_slain_by = "a Push into the Abyss"
			var without: Array[Entity] = []
			for entity in entities:
				if entity.id != entity_id:
					without.append(entity)
			entities = without
			break
		if Board.entity_at(entities, next) != null:
			break
		var moved_entities: Array[Entity] = []
		for entity in entities:
			if entity.id == entity_id:
				var moved := entity.clone()
				moved.square = next
				moved_entities.append(moved)
			else:
				moved_entities.append(entity)
		entities = moved_entities
		entered.append(next)

	var next_state := state.clone()
	next_state.entities = entities
	next_state.king_slain_by = king_slain_by
	if leaves_fire and not entered.is_empty():
		next_state = Buffs.add_fire(next_state, entered)
	return next_state

static func _summon_at(state: GameState, target: Vector2i, kind: int) -> GameState:
	var id := _unique_id(state.entities, "summon-%s" % Types.kind_name(kind))
	var ally := Entities.create_entity(kind, Types.Side.BLACK, target, {"id": id, "summoned": true})
	var next_state := state.clone()
	next_state.entities.append(ally)
	return next_state

static func _unique_id(entities: Array[Entity], base: String) -> String:
	var index := 1
	while Board.entity_by_id(entities, "%s-%d" % [base, index]) != null:
		index += 1
	return "%s-%d" % [base, index]

## Changing a tile to Abyss under a piece is an Instant Kill (Section 10).
static func _set_tile_at(state: GameState, target: Vector2i, tile: int, turns: int) -> GameState:
	var board := Board.with_tile(state.board, target, tile)
	var entities := state.entities
	var king_slain_by: Variant = state.king_slain_by

	if tile == Types.TileKind.ABYSS:
		var victim := Board.entity_at(entities, target)
		if victim != null:
			if victim.side == Types.Side.BLACK and victim.kind == Types.EntityKind.KING:
				king_slain_by = "a Shatter"
			var without: Array[Entity] = []
			for entity in entities:
				if entity.id != victim.id:
					without.append(entity)
			entities = without

	var bridges: Array[Bridge] = []
	for bridge in state.bridges:
		if bridge.square != target:
			bridges.append(bridge)
	if tile == Types.TileKind.FLOOR and turns > 0:
		bridges.append(Bridge.new(target, turns))

	var next_state := state.clone()
	next_state.board = board
	next_state.entities = entities
	next_state.bridges = bridges
	next_state.king_slain_by = king_slain_by
	return next_state

static func _swap_tile_at(state: GameState, target: Vector2i) -> GameState:
	var partner := _nearest_empty_floor(state, target)
	if partner.x < 0:
		return state
	var board := Board.with_tile(state.board, target, Types.TileKind.FLOOR)
	board = Board.with_tile(board, partner, Types.TileKind.ABYSS)
	var next_state := state.clone()
	next_state.board = board
	return next_state

static func _nearest_empty_floor(state: GameState, from: Vector2i) -> Vector2i:
	var candidates: Array[Vector2i] = []
	for sq in Board.all_squares():
		if not Board.is_abyss(state.board, sq) and Board.entity_at(state.entities, sq) == null:
			candidates.append(sq)
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := Board.chebyshev(a, from)
		var db := Board.chebyshev(b, from)
		if da != db:
			return da < db
		if a.x != b.x:
			return a.x < b.x
		return a.y < b.y)
	if candidates.is_empty():
		return Vector2i(-1, -1)
	return candidates[0]

## Invariant 5: a new Buff replaces the old one atomically.
static func _apply_buff_at(state: GameState, target: Vector2i, buff: int) -> GameState:
	var victim := Board.entity_at(state.entities, target)
	if victim == null:
		return state
	var next_state := state.clone()
	next_state.entities = Buffs.grant_buff(state.entities, victim.id, buff)
	return next_state

static func _draw_at(state: GameState, count: int) -> GameState:
	var rng := Rng.new(state.seed_value, state.rng_state)
	var drawn := Turn.draw_cards(state, count, rng)
	var next_state := state.clone()
	next_state.hand = drawn["hand"]
	next_state.draw_pile = drawn["draw_pile"]
	next_state.discard_pile = drawn["discard_pile"]
	next_state.rng_state = drawn["rng"].state
	next_state.log.append_array(Turn.reshuffle_events(state, drawn["reshuffles"]))
	return next_state

static func _illegal(message: String) -> void:
	last_error = message


