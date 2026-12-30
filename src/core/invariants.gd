class_name Invariants
## The hard invariants of Section 12 (plus 15..17 from Follow-up 2), checked
## after every state change. Port of src/core/invariants.ts.
##
## Godot adaptation: instead of throwing on the first broken rule, validate()
## collects every violation so tests can assert on them; assert_invariants()
## pushes each one as an error and fails loudly in debug builds.

static var checks_enabled := true

## Dev builds keep this on; it can be disabled for very large simulations.
static func set_checks_enabled(enabled: bool) -> void:
	checks_enabled = enabled

static func checks_are_enabled() -> bool:
	return checks_enabled

static func assert_invariants(state: GameState) -> void:
	if not checks_enabled:
		return
	var violations := validate(state)
	for violation in violations:
		push_error("Invariant violated: %s" % violation)
	assert(violations.is_empty(), "Invariant violated: %s" % (violations[0] if not violations.is_empty() else "unknown"))

## Returns every broken invariant as a human-readable message; empty when the
## state is legal.
static func validate(state: GameState) -> Array[String]:
	var violations: Array[String] = []
	_check_board_size(state, violations)
	_check_entities(state, violations)
	_check_abyss(state, violations)
	_check_hp(state, violations)
	_check_buffs(state, violations)
	_check_authority(state, violations)
	_check_cards(state, violations)
	_check_resolution(state, violations)
	_check_bridges(state, violations)
	_check_fire(state, violations)
	_check_king(state, violations)
	return violations

## Invariant 1: the board is always exactly 8x8 = 64 squares.
static func _check_board_size(state: GameState, violations: Array[String]) -> void:
	if state.board.size() != Config.BOARD_SQUARES:
		violations.append("board has %d tiles, expected %d" % [state.board.size(), Config.BOARD_SQUARES])

## Invariant 2: unique ids, on-board squares, no two entities share a square.
static func _check_entities(state: GameState, violations: Array[String]) -> void:
	var seen_ids := {}
	for entity in state.entities:
		if seen_ids.has(entity.id):
			violations.append("duplicate entity id %s" % entity.id)
		seen_ids[entity.id] = true
		if not Board.in_bounds(entity.square):
			violations.append("entity %s is off the board" % entity.id)
	for i in state.entities.size():
		for j in range(i + 1, state.entities.size()):
			var a: Entity = state.entities[i]
			var b: Entity = state.entities[j]
			if a.square == b.square:
				violations.append("entities %s and %s share square %s" % [a.id, b.id, Board.square_name(a.square)])

## Invariant 3: nothing stands on an Abyss square once an action is resolved.
## Section 4 also forbids Knights and Wings of Night from *landing* on the
## Abyss, so the check is simply "no entity on an Abyss tile".
static func _check_abyss(state: GameState, violations: Array[String]) -> void:
	for entity in state.entities:
		if Board.in_bounds(entity.square) and state.board[Board.index_of(entity.square)] == Types.TileKind.ABYSS:
			violations.append("entity %s stands on Abyss square %s" % [entity.id, Board.square_name(entity.square)])

## Invariant 4: 0 < HP <= maxHP; an entity at 0 HP is removed immediately.
static func _check_hp(state: GameState, violations: Array[String]) -> void:
	for entity in state.entities:
		if entity.max_hp <= 0:
			violations.append("entity %s has maxHp %d" % [entity.id, entity.max_hp])
		if entity.hp <= 0:
			violations.append("entity %s is at %d HP but still on the board" % [entity.id, entity.hp])
		if entity.hp > entity.max_hp:
			violations.append("entity %s has %d HP above maxHp %d" % [entity.id, entity.hp, entity.max_hp])

## Invariant 5: at most one Buff per entity, and it must be a known Buff.
static func _check_buffs(state: GameState, violations: Array[String]) -> void:
	for entity in state.entities:
		if entity.buff == null:
			continue
		if entity.buff.id < 0 or entity.buff.id >= Types.BuffId.size():
			violations.append("entity %s carries unknown buff %d" % [entity.id, entity.buff.id])
		if entity.buff.turns_left < -1:
			violations.append("entity %s has invalid buff duration %d" % [entity.id, entity.buff.turns_left])

## Invariant 9: Authority never goes below 0.
static func _check_authority(state: GameState, violations: Array[String]) -> void:
	if state.authority < 0:
		violations.append("authority is %d" % state.authority)

## Invariant 10: every card is in exactly one pile, and the deck size is conserved.
static func _check_cards(state: GameState, violations: Array[String]) -> void:
	var seen := {}
	var total := 0
	for pile in [state.draw_pile, state.hand, state.discard_pile, state.exhausted]:
		for card_id in pile:
			if seen.has(card_id):
				violations.append("card %s appears in more than one pile" % card_id)
			seen[card_id] = true
			total += 1
	if total != state.deck_size:
		violations.append("deck holds %d cards, expected %d" % [total, state.deck_size])

## The resolution cursor must stay inside the locked Intent and ally lists.
static func _check_resolution(state: GameState, violations: Array[String]) -> void:
	var total := state.intents.size() + state.ally_actions.size()
	if state.resolution_index < 0 or state.resolution_index > total:
		violations.append("resolutionIndex %d is outside 0..%d" % [state.resolution_index, total])
	_check_resolution_log(state, violations)

## Invariant 16: a charge interruption applies recoil exactly once per Intent,
## and no piece is damaged twice by the same event. A collision event has at
## most two hits (Blocker + slider recoil).
static func _check_resolution_log(state: GameState, violations: Array[String]) -> void:
	for event in state.resolution_log:
		var seen := {}
		for hit in event.hits:
			if seen.has(hit.entity_id):
				violations.append("event %s damages %s more than once" % [event.intent_id, hit.entity_id])
			seen[hit.entity_id] = true
		if event.collision != null:
			if event.hits.size() > 2:
				violations.append("collision event %s has %d hits, expected at most 2" % [event.intent_id, event.hits.size()])
			var recoil_count := 0
			var slider_hit: Hit = null
			for hit in event.hits:
				if hit.source == Types.DamageSource.COLLISION:
					recoil_count += 1
					if hit.entity_id == event.piece_id:
						slider_hit = hit
			if recoil_count != 1:
				violations.append("collision event %s applies recoil %d times" % [event.intent_id, recoil_count])
			if slider_hit == null:
				violations.append("collision event %s does not recoil the slider" % event.intent_id)

## Every temporary bridge must sit on a floor tile and still have turns left.
static func _check_bridges(state: GameState, violations: Array[String]) -> void:
	var seen := {}
	for bridge in state.bridges:
		var index := Board.index_of(bridge.square)
		if seen.has(index):
			violations.append("duplicate bridge on %s" % Board.square_name(bridge.square))
		seen[index] = true
		if state.board[index] != Types.TileKind.FLOOR:
			violations.append("bridge on %s is not floor" % Board.square_name(bridge.square))
		if bridge.turns_left <= 0:
			violations.append("bridge on %s has %d turns left" % [Board.square_name(bridge.square), bridge.turns_left])

## Fire only burns on solid floor and always has at least one turn left.
static func _check_fire(state: GameState, violations: Array[String]) -> void:
	var seen := {}
	for tile in state.fire:
		var index := Board.index_of(tile.square)
		if seen.has(index):
			violations.append("duplicate fire on %s" % Board.square_name(tile.square))
		seen[index] = true
		if state.board[index] != Types.TileKind.FLOOR:
			violations.append("fire on %s is not floor" % Board.square_name(tile.square))
		if tile.turns_left <= 0:
			violations.append("fire on %s has %d turns left" % [Board.square_name(tile.square), tile.turns_left])

## Invariant 11: exactly one Black King, and its HP never exceeds the run
## maximum. A missing King is only legal while the battle is resolving or lost.
static func _check_king(state: GameState, violations: Array[String]) -> void:
	var king_count := 0
	var king: Entity = null
	for entity in state.entities:
		if entity.side == Types.Side.BLACK and entity.kind == Types.EntityKind.KING:
			king_count += 1
			king = entity
	if king_count > 1:
		violations.append("expected exactly one Black King, found %d" % king_count)
	if king == null:
		if state.phase != Types.Phase.RESOLUTION and state.phase != Types.Phase.BATTLE_LOST:
			violations.append("expected exactly one Black King, found 0")
		return
	if king.hp > Config.KING_START_HP:
		violations.append("Black King has %d HP above the run maximum" % king.hp)


