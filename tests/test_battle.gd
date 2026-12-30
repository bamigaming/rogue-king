extends GutTest
## Battle loop tests: build a battle from encounter data and drive the full
## three-phase turn loop through the single mutator (Actions.apply_action).

const SEED := 42

func _start_battle() -> GameState:
	return Actions.apply_action(null, {"type": Types.ActionType.START_BATTLE, "encounter_id": "broken-court", "seed": SEED})

func test_create_battle_builds_the_encounter() -> void:
	var state := _start_battle()
	assert_eq(state.phase, Types.Phase.INTENT)
	assert_eq(state.entities.size(), 4, "king + pawn + knight + rook")
	assert_eq(state.board[Board.index_of(Vector2i(2, 4))], Types.TileKind.ABYSS)
	assert_eq(state.board[Board.index_of(Vector2i(3, 4))], Types.TileKind.ABYSS)
	assert_eq(state.draw_pile.size(), CardDefs.STARTER_DECK.size(), "the full deck is shuffled into the draw pile")
	assert_eq(state.hand.size(), 0)
	var king := Entities.player_king(state.entities)
	assert_eq(king.hp, Config.KING_START_HP)
	assert_eq(king.square, Vector2i(4, 7))

func test_create_battle_is_deterministic() -> void:
	var first := _start_battle()
	var second := _start_battle()
	assert_eq(first.draw_pile, second.draw_pile, "the same seed shuffles the deck identically")
	assert_eq(first.rng_state, second.rng_state)

func test_lock_intents_gives_every_white_piece_one_intent() -> void:
	var state := _start_battle()
	var locked := Actions.apply_action(state, {"type": Types.ActionType.LOCK_INTENTS})
	assert_eq(locked.phase, Types.Phase.INTENT, "intents are locked but the phase only changes at begin-chaos")
	assert_eq(locked.intents.size(), 3, "one intent per white piece")
	for intent in locked.intents:
		assert_ne(intent.piece_id, "")
		assert_ne(intent.kind, -1)

func test_begin_chaos_grants_authority_and_draws() -> void:
	var state := Actions.apply_action(_start_battle(), {"type": Types.ActionType.LOCK_INTENTS})
	var chaos := Actions.apply_action(state, {"type": Types.ActionType.BEGIN_CHAOS})
	assert_eq(chaos.phase, Types.Phase.CHAOS)
	assert_eq(chaos.authority, Config.AUTHORITY_PER_TURN)
	assert_eq(chaos.hand.size(), Config.CARDS_DRAWN_PER_TURN)
	assert_eq(chaos.draw_pile.size(), CardDefs.STARTER_DECK.size() - Config.CARDS_DRAWN_PER_TURN)

func test_end_turn_starts_resolution_and_loop_returns_to_intent() -> void:
	var state := Actions.apply_action(_start_battle(), {"type": Types.ActionType.LOCK_INTENTS})
	state = Actions.apply_action(state, {"type": Types.ActionType.BEGIN_CHAOS})
	state = Actions.apply_action(state, {"type": Types.ActionType.END_TURN})
	assert_eq(state.phase, Types.Phase.RESOLUTION)

	var guard := 0
	while state.phase == Types.Phase.RESOLUTION and guard < 32:
		state = Actions.apply_action(state, {"type": Types.ActionType.RESOLVE_NEXT})
		guard += 1
	assert_lt(guard, 32, "the resolution loop terminates")
	assert_true(
		state.phase == Types.Phase.INTENT or state.phase == Types.Phase.BATTLE_WON or state.phase == Types.Phase.BATTLE_LOST,
		"after the resolution the battle continues or ends")

func test_full_autoplay_reaches_a_verdict_with_invariants_intact() -> void:
	var state := _start_battle()
	var guard := 0
	while guard < 200:
		guard += 1
		match state.phase:
			Types.Phase.INTENT:
				state = Actions.apply_action(state, {"type": Types.ActionType.LOCK_INTENTS})
				state = Actions.apply_action(state, {"type": Types.ActionType.BEGIN_CHAOS})
			Types.Phase.CHAOS:
				state = Actions.apply_action(state, {"type": Types.ActionType.END_TURN})
			Types.Phase.RESOLUTION:
				state = Actions.apply_action(state, {"type": Types.ActionType.RESOLVE_NEXT})
			_:
				break
	assert_lt(guard, 200, "the battle ends long before the guard trips")
	assert_true(
		state.phase == Types.Phase.BATTLE_WON or state.phase == Types.Phase.BATTLE_LOST,
		"an untouched king eventually falls to the white army")
	assert_eq(state.phase, Types.Phase.BATTLE_LOST, "passive play loses the battle")
	assert_true(state.king_slain_by != null and state.king_slain_by != "", "the defeat cause is recorded")

func test_illegal_action_is_rejected_and_keeps_state() -> void:
	var state := _start_battle()
	var before := state.clone()
	var rejected := Actions.apply_action(state, {"type": Types.ActionType.END_TURN})
	assert_eq(rejected.phase, before.phase, "end-turn is illegal in the intent phase")
	assert_eq(rejected.turn, before.turn)

func test_simulate_resolution_matches_the_real_loop() -> void:
	var state := Actions.apply_action(_start_battle(), {"type": Types.ActionType.LOCK_INTENTS})
	state = Actions.apply_action(state, {"type": Types.ActionType.BEGIN_CHAOS})
	state = Actions.apply_action(state, {"type": Types.ActionType.END_TURN})

	var simulation := Turn.simulate_resolution(state)
	var cursor: GameState = state
	var guard := 0
	while cursor.phase == Types.Phase.RESOLUTION and guard < 32:
		cursor = Actions.apply_action(cursor, {"type": Types.ActionType.RESOLVE_NEXT})
		guard += 1

	var simulated_final: GameState = simulation["final_state"]
	assert_eq(simulated_final.entities.size(), cursor.entities.size(), "the preview and the real loop agree on survivors")
	for entity in simulated_final.entities:
		var live := Board.entity_by_id(cursor.entities, entity.id)
		assert_true(live != null, "survivor %s exists in both runs" % entity.id)
		if live != null:
			assert_eq(live.square, entity.square, "survivors end on the same squares")
