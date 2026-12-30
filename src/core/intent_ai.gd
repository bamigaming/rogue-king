class_name IntentAI
static func plan_intents(state: GameState) -> Dictionary:
	var target := priority_target(state)
	var actors: Array[Entity] = []
	for entity in state.entities:
		if entity.side == Types.Side.WHITE:
			actors.append(entity)
	actors.sort_custom(_compare_by_square)
	var intents: Array[Intent] = []
	var rng := Rng.new(state.seed_value, state.rng_state)
	for actor in actors:
		var planned := _plan_for_actor(state, actor, target, rng)
		if planned["intent"] != null:
			intents.append(planned["intent"])
	return {"intents": intents, "rng": rng}

static func priority_target(state: GameState) -> Entity:
	for entity in state.entities:
		if entity.side == Types.Side.BLACK and Buffs.has_buff(entity, Types.BuffId.TAUNT):
			return entity
	return Entities.player_king(state.entities)

static func _plan_for_actor(state: GameState, actor: Entity, target: Entity, rng: Rng) -> Dictionary:
	if target == null:
		return {"intent": null, "rng": rng}
	var attacks := Chess.attack_options(state, actor)
	for option in attacks:
		if option.target == target.square:
			return {"intent": _make_intent(actor, option, Types.IntentKind.ATTACK), "rng": rng}
	var reachable: Array[MoveOption] = []
	for option in attacks:
		var occupant := Board.entity_at(state.entities, option.target)
		if occupant != null and occupant.side == Types.Side.BLACK:
			reachable.append(option)
	if not reachable.is_empty():
		var picked: Variant = rng.pick_one(_closest_moves(reachable, actor.square))
		return {"intent": _make_intent(actor, picked, Types.IntentKind.ATTACK), "rng": rng}
	var moves := Chess.move_options(state, actor)
	if moves.is_empty():
		return {"intent": null, "rng": rng}
	var picked_move: Variant = rng.pick_one(_closest_moves(moves, target.square))
	return {"intent": _make_intent(actor, picked_move, Types.IntentKind.MOVE), "rng": rng}

static func _closest_moves(options: Array[MoveOption], target: Vector2i) -> Array[MoveOption]:
	var best_distance := 999
	var best: Array[MoveOption] = []
	for option in options:
		var distance := Board.chebyshev(option.target, target)
		if distance < best_distance:
			best_distance = distance
			var fresh: Array[MoveOption] = [option]
			best = fresh
		elif distance == best_distance:
			best.append(option)
	return best

static func _make_intent(actor: Entity, option: MoveOption, kind: int) -> Intent:
	var intent := Intent.new()
	intent.id = "intent-%s" % actor.id
	intent.piece_id = actor.id
	intent.from_square = actor.square
	intent.target_square = option.target
	intent.kind = kind
	intent.path = option.path.duplicate()
	intent.damage = Config.BASE_DAMAGE
	return intent

static func _compare_by_square(a: Entity, b: Entity) -> bool:
	if a.square.x != b.square.x:
		return a.square.x < b.square.x
	return a.square.y < b.square.y
