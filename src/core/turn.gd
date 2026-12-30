class_name Turn
## The three-phase turn loop (Section 3): Intent, Chaos, Resolution.
## Phase 2 hands out Authority and cards, Phase 3 resolves the locked Intents
## and then the Summoned allies strike.

## Reason the last illegal action was rejected (for debugging and tests).
static var last_error := ""

## Draws n cards from the draw pile, reshuffling the discard pile when needed.
## Returns {"hand", "draw_pile", "discard_pile", "rng", "reshuffles"}.
static func draw_cards(state: GameState, count: int, rng: Rng) -> Dictionary:
	var hand: Array[String] = []
	for card_id in state.hand:
		hand.append(card_id)
	var draw_pile: Array[String] = []
	for card_id in state.draw_pile:
		draw_pile.append(card_id)
	var discard_pile: Array[String] = []
	for card_id in state.discard_pile:
		discard_pile.append(card_id)
	var reshuffles := 0

	for i in range(count):
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break
			var shuffled: Array = rng.shuffle(discard_pile)
			draw_pile = []
			for card_id in shuffled:
				draw_pile.append(card_id)
			discard_pile = []
			reshuffles += 1
		hand.append(draw_pile.pop_front())
	return {"hand": hand, "draw_pile": draw_pile, "discard_pile": discard_pile, "rng": rng, "reshuffles": reshuffles}

## Human-readable log lines for the reshuffles that happened during a draw.
static func reshuffle_events(state_at_draw: GameState, reshuffles: int) -> Array[String]:
	var events: Array[String] = []
	for i in range(reshuffles):
		events.append("Reshuffled the discard pile into the draw pile.")
	return events

## Phase 2: the Chaos phase. Authority is granted, cards are drawn, and the
## allies' actions are locked in for the coming resolution.
static func begin_chaos(state: GameState) -> GameState:
	if state.phase != Types.Phase.INTENT:
		_illegal("begin-chaos is only legal in the intent phase, not %s" % Types.phase_name(state.phase))
		return state

	var rng := Rng.new(state.seed_value, state.rng_state)
	var authority: int = state.rules.authority_per_turn if state.rules != null else Config.AUTHORITY_PER_TURN
	if Relics.has_relic(state.relics, Types.RelicId.BLACK_BANNER):
		authority += 1
	var draw_count := Config.CARDS_DRAWN_PER_TURN
	if Relics.has_relic(state.relics, Types.RelicId.OBSIDIAN_MIRROR):
		draw_count += 1

	var drawn := draw_cards(state, draw_count, rng)
	var next_state := state.clone()
	next_state.phase = Types.Phase.CHAOS
	next_state.authority = authority
	next_state.cards_played = 0
	next_state.hand = drawn["hand"]
	next_state.draw_pile = drawn["draw_pile"]
	next_state.discard_pile = drawn["discard_pile"]
	next_state.rng_state = drawn["rng"].state
	next_state.ally_actions = Allies.plan_ally_actions(state)
	next_state.resolution_index = 0
	next_state.resolution_log = []
	next_state.log.append_array(reshuffle_events(state, drawn["reshuffles"]))
	next_state.log.append("Turn %d: %d Authority, %d card(s) drawn." % [state.turn, authority, draw_count])
	Invariants.assert_invariants(next_state)
	return next_state

## Phase 3, step 0: fire burns before anything else moves (Section 10).
static func _burn_fire(state: GameState) -> Dictionary:
	var entities := state.entities
	var events: Array[ResolutionEvent] = []
	var slain_by: Variant = state.king_slain_by

	for tile in state.fire:
		var victim := Board.entity_at(entities, tile.square)
		if victim == null:
			continue
		var result := Resolution.damage(entities, victim.id, Config.FIRE_DAMAGE)
		entities = result["entities"]
		if victim.side == Types.Side.BLACK and victim.kind == Types.EntityKind.KING and result["hit"].hp_after == 0:
			slain_by = "Fire Mark"
		var event := ResolutionEvent.new()
		event.intent_id = "fire-mark"
		event.piece_id = "fire-mark"
		event.outcome = Types.ResolutionOutcome.STRUCK
		event.target = tile.square
		var hits: Array[Hit] = [result["hit"]]
		event.hits = hits
		events.append(event)

	var next_state := state.clone()
	next_state.entities = entities
	next_state.fire = Buffs.tick_fire(state.fire)
	next_state.king_slain_by = slain_by
	return {"state": next_state, "events": events}

## Applies the next locked Intent or ally action. This is the single Phase 3
## step implementation: resolve_next (the real loop) and simulate_resolution
## (the preview and the AI) both go through it, so the preview always equals
## the actual outcome (Follow-up 2, invariant 15).
## Returns {"state": GameState, "event": ResolutionEvent} or null when done.
static func step_resolution(state: GameState) -> Variant:
	if state.resolution_index < state.intents.size():
		return Resolution.resolve_intent(state, state.intents[state.resolution_index])
	var ally_index := state.resolution_index - state.intents.size()
	if ally_index < state.ally_actions.size():
		return Allies.resolve_ally_action(state, state.ally_actions[ally_index])
	return null

## Applies the next locked Intent or ally action, then finishes the turn.
static func resolve_next(state: GameState) -> GameState:
	if state.phase != Types.Phase.RESOLUTION:
		_illegal("resolve-next is only legal in the resolution phase, not %s" % Types.phase_name(state.phase))
		return state

	var step: Variant = step_resolution(state)
	if step == null:
		return _finish_resolution(state)
	var next_state: GameState = step["state"]
	next_state.resolution_index = state.resolution_index + 1
	next_state.resolution_log.append(step["event"])
	Invariants.assert_invariants(next_state)
	return next_state

## Replays the whole Phase 3 from `state` without touching the real state:
## one step per Intent and ally action, in the fixed order, each applied to the
## live board left by the previous step. Used by the Resolution Preview and by
## the AI's evaluation (Follow-up 2, Tasks 1 and 3).
##
## `intents` replaces state.intents when given, so callers can evaluate
## hypothetical plans without mutating anything.
## Returns {"steps": Array[ResolutionEvent], "final_state": GameState}.
static func simulate_resolution(state: GameState, intents: Array[Intent] = []) -> Dictionary:
	var cursor := state
	if not intents.is_empty():
		cursor = state.clone()
		cursor.intents = intents
		cursor.resolution_index = 0
		cursor.resolution_log = []
	var steps: Array[ResolutionEvent] = []

	# Hard cap: one step per Intent and ally action.
	var max_steps := cursor.intents.size() + cursor.ally_actions.size()
	for i in range(max_steps):
		var step: Variant = step_resolution(cursor)
		if step == null:
			break
		steps.append(step["event"])
		var advanced: GameState = step["state"]
		advanced.resolution_index = cursor.resolution_index + 1
		advanced.resolution_log = cursor.resolution_log.duplicate()
		advanced.resolution_log.append(step["event"])
		cursor = advanced

	return {"steps": steps, "final_state": cursor}

## Ends Phase 3: buffs age, the turn counter advances, win/lose is decided.
static func _finish_resolution(state: GameState) -> GameState:
	var next_state := state.clone()
	next_state.entities = Buffs.tick_buffs(state.entities)
	next_state.turn = state.turn + 1
	next_state.phase = Types.Phase.INTENT
	next_state.intents = []
	next_state.ally_actions = []
	next_state.resolution_index = 0
	next_state.resolution_log = []
	next_state.log.append("Turn %d ends." % state.turn)

	# Optional rule (Admin Settings): leftover hand cards go to the discard
	# pile when the turn ends instead of staying in the hand.
	if state.rules != null and state.rules.discard_hand_at_end_turn and not state.hand.is_empty():
		var discarded := state.hand.size()
		for card_id in state.hand:
			next_state.discard_pile.append(card_id)
		next_state.hand = []
		next_state.log.append("Discarded %d leftover card(s) at the end of the turn." % discarded)

	if next_state.king_slain_by != "":
		next_state.phase = Types.Phase.BATTLE_LOST
		next_state.log.append("The Black King was slain by %s." % next_state.king_slain_by)
	elif Entities.enemies_of(next_state.entities, Types.Side.BLACK).is_empty():
		next_state.phase = Types.Phase.BATTLE_WON
		next_state.log.append("The White army is destroyed. The board is ours.")
	Invariants.assert_invariants(next_state)
	return next_state

## Ends the Chaos phase: fire burns, then the resolution phase begins.
static func end_turn(state: GameState) -> GameState:
	if state.phase != Types.Phase.CHAOS:
		_illegal("end-turn is only legal in the chaos phase, not %s" % Types.phase_name(state.phase))
		return state

	var burned := _burn_fire(state)
	var next_state: GameState = burned["state"]
	next_state.phase = Types.Phase.RESOLUTION
	next_state.resolution_index = 0
	next_state.resolution_log = []
	for event in burned["events"]:
		next_state.resolution_log.append(event)
	next_state.log.append("The resolution begins.")
	Invariants.assert_invariants(next_state)
	return next_state

static func _illegal(message: String) -> void:
	last_error = message

