class_name Allies
## Summoned allies act automatically in Phase 3 (Section 6): each one strikes
## the nearest White piece inside its own attack pattern.

## Plans one action per living ally, in the fixed left-to-right order.
static func plan_ally_actions(state: GameState) -> Array[AllyAction]:
	var allies: Array[Entity] = []
	for entity in state.entities:
		if entity.side == Types.Side.BLACK and entity.kind != Types.EntityKind.KING:
			allies.append(entity)
	allies.sort_custom(_compare_by_square)

	var actions: Array[AllyAction] = []
	for ally in allies:
		var targets: Array[Vector2i] = []
		for option in Chess.attack_options(state, ally):
			var occupant := Board.entity_at(state.entities, option.target)
			if occupant != null and occupant.side == Types.Side.WHITE:
				targets.append(option.target)
		if targets.is_empty():
			continue
		actions.append(AllyAction.new(ally.id, ally.square, _nearest(targets, ally.square), Config.BASE_DAMAGE))
	return actions

## Returns {"state": GameState, "event": ResolutionEvent}.
static func resolve_ally_action(state: GameState, action: AllyAction) -> Dictionary:
	var ally := Board.entity_by_id(state.entities, action.entity_id)
	if ally == null:
		return {"state": state, "event": _cancelled(action, Types.CancelReason.ACTOR_DEAD)}
	if ally.square != action.from_square:
		return {"state": state, "event": _cancelled(action, Types.CancelReason.ACTOR_DISPLACED)}

	var victim := Board.entity_at(state.entities, action.target_square)
	if victim == null or victim.side != Types.Side.WHITE:
		return {"state": state, "event": _struck(action, [])}

	var result := Resolution.damage(state.entities, victim.id, action.damage)
	var next_state := state.clone()
	next_state.entities = result["entities"]
	return {"state": next_state, "event": _struck(action, [result["hit"]])}

static func _struck(action: AllyAction, hits: Array) -> ResolutionEvent:
	var event := ResolutionEvent.new()
	event.intent_id = "ally-%s" % action.entity_id
	event.piece_id = action.entity_id
	event.outcome = Types.ResolutionOutcome.STRUCK
	event.target = action.target_square
	var typed: Array[Hit] = []
	for hit in hits:
		typed.append(hit)
	event.hits = typed
	return event

static func _cancelled(action: AllyAction, reason: int) -> ResolutionEvent:
	var event := ResolutionEvent.new()
	event.intent_id = "ally-%s" % action.entity_id
	event.piece_id = action.entity_id
	event.outcome = Types.ResolutionOutcome.CANCELLED
	event.target = action.target_square
	event.reason = reason
	return event

static func _nearest(squares: Array[Vector2i], from: Vector2i) -> Vector2i:
	var sorted := squares.duplicate()
	sorted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := Board.chebyshev(a, from)
		var db := Board.chebyshev(b, from)
		if da != db:
			return da < db
		if a.x != b.x:
			return a.x < b.x
		return a.y < b.y)
	return sorted[0]

static func _compare_by_square(a: Entity, b: Entity) -> bool:
	if a.square.x != b.square.x:
		return a.square.x < b.square.x
	return a.square.y < b.square.y
