class_name BasicActions
## Basic chess actions for the Black side (the King and its allies): walk to an
## empty square or attack a threatened square, paid with Authority. Targets
## come from the same chess generation the White intents use
## (Chess.move_options / Chess.attack_options), so every ally follows the
## movement rules of its piece kind — including the Abyss and Pact of Wind.
##
## Legal only in the Chaos phase (the player's action window), only when
## state.rules.basic_actions_enabled is on, and only while the player can pay
## state.rules.basic_action_cost Authority.

## Reason the last illegal basic action was rejected (for debugging and tests).
static var last_error := ""

static func is_enabled(state: GameState) -> bool:
	return state.rules != null and state.rules.basic_actions_enabled

static func cost(state: GameState) -> int:
	return state.rules.basic_action_cost if state.rules != null else 0

## The Black entity that may act, or null (missing, White, or not enabled).
static func actor(state: GameState, entity_id: String) -> Entity:
	if not is_enabled(state):
		return null
	var entity := Board.entity_by_id(state.entities, entity_id)
	if entity == null or entity.side != Types.Side.BLACK:
		return null
	return entity

## Empty squares the piece may walk to with a basic move.
static func move_targets(state: GameState, entity_id: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var piece := actor(state, entity_id)
	if piece == null:
		return out
	for option in Chess.move_options(state, piece):
		out.append(option.target)
	return out

## Squares the piece threatens with a basic attack (friendly fire included —
## the same chess rule the White intents obey).
static func attack_targets(state: GameState, entity_id: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var piece := actor(state, entity_id)
	if piece == null:
		return out
	for option in Chess.attack_options(state, piece):
		out.append(option.target)
	return out

## Shared gate for both actions: phase, enable flag, side and Authority.
static func _validate(state: GameState, entity_id: String, action_name: String) -> Entity:
	if state.phase != Types.Phase.CHAOS:
		last_error = "basic actions are only legal in the chaos phase, not %s" % Types.phase_name(state.phase)
		return null
	if not is_enabled(state):
		last_error = "basic actions are disabled in the rules"
		return null
	var piece := Board.entity_by_id(state.entities, entity_id)
	if piece == null:
		last_error = "no entity %s for a basic action" % entity_id
		return null
	if piece.side != Types.Side.BLACK:
		last_error = "basic actions are for the Black side only"
		return null
	if state.authority < cost(state):
		last_error = "not enough Authority for a basic %s" % action_name
		return null
	return piece

static func _contains(squares: Array[Vector2i], target: Vector2i) -> bool:
	return squares.has(target)

## Basic move: walk to an empty square, paying the configured Authority cost.
static func do_move(state: GameState, entity_id: String, target: Vector2i) -> GameState:
	last_error = ""
	var piece := _validate(state, entity_id, "move")
	if piece == null:
		return state
	if not _contains(move_targets(state, entity_id), target):
		last_error = "%s cannot move to %s" % [Types.kind_name(piece.kind), Board.square_name(target)]
		return state

	var next_state := state.clone()
	var moved := Board.entity_by_id(next_state.entities, entity_id)
	moved.square = target
	next_state.authority = state.authority - cost(state)
	next_state.log.append("%s moved to %s (basic action)." % [Types.kind_name(piece.kind), Board.square_name(target)])
	Invariants.assert_invariants(next_state)
	return next_state

## Basic attack: strike a threatened square for BASE_DAMAGE, paying the
## configured Authority cost. Friendly fire and Thorn Mail behave exactly as
## they do for the White intents.
static func do_attack(state: GameState, entity_id: String, target: Vector2i) -> GameState:
	last_error = ""
	var piece := _validate(state, entity_id, "attack")
	if piece == null:
		return state
	if not _contains(attack_targets(state, entity_id), target):
		last_error = "%s cannot attack %s" % [Types.kind_name(piece.kind), Board.square_name(target)]
		return state

	var victim := Board.entity_at(state.entities, target)
	if victim == null:
		last_error = "nothing to attack on %s" % Board.square_name(target)
		return state

	var dealt := Resolution.direct_attack(state, piece, victim)
	var next_state: GameState = dealt["state"]
	next_state.authority = state.authority - cost(state)
	next_state.log.append("%s attacked %s on %s (basic action)." % [
		Types.kind_name(piece.kind), Types.kind_name(victim.kind), Board.square_name(target)])
	Invariants.assert_invariants(next_state)
	return next_state
