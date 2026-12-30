extends GutTest
## RulesConfig (Admin Settings), the optional end-of-turn discard rule and the
## basic chess actions (move / attack paid with Authority).

const K := Types.EntityKind.KING
const P := Types.EntityKind.PAWN
const M := Types.EntityKind.MERCENARY
const BLACK := Types.Side.BLACK
const WHITE := Types.Side.WHITE


func _chaos_state(pieces: Array, authority := 3) -> GameState:
	var state := TestHelpers.make_state(pieces)
	state.phase = Types.Phase.CHAOS
	state.authority = authority
	return state


func _resolve_all(state: GameState) -> GameState:
	var guard := 0
	while state.phase == Types.Phase.RESOLUTION and guard < 64:
		state = Turn.resolve_next(state)
		guard += 1
	return state


# --- RulesConfig -------------------------------------------------------------

func test_default_rules_match_the_original_design() -> void:
	var rules := RulesConfig.new()
	assert_false(rules.discard_hand_at_end_turn, "leftover cards stay in the hand by default")
	assert_eq(rules.authority_per_turn, Config.AUTHORITY_PER_TURN)
	assert_true(rules.basic_actions_enabled)
	assert_eq(rules.basic_action_cost, 1)


func test_rules_roundtrip_through_dict() -> void:
	var rules := RulesConfig.new()
	rules.discard_hand_at_end_turn = true
	rules.authority_per_turn = 7
	rules.basic_actions_enabled = false
	rules.basic_action_cost = 2
	var back := RulesConfig.from_dict(rules.to_dict())
	assert_true(back.discard_hand_at_end_turn)
	assert_eq(back.authority_per_turn, 7)
	assert_false(back.basic_actions_enabled)
	assert_eq(back.basic_action_cost, 2)


func test_rules_from_dict_tolerates_missing_keys() -> void:
	var partial := RulesConfig.from_dict({"authority_per_turn": 5})
	assert_eq(partial.authority_per_turn, 5)
	assert_false(partial.discard_hand_at_end_turn)
	assert_true(partial.basic_actions_enabled)
	assert_eq(partial.basic_action_cost, 1)
	var empty := RulesConfig.from_dict(null)
	assert_eq(empty.authority_per_turn, Config.AUTHORITY_PER_TURN)


func test_rules_survive_save_roundtrip() -> void:
	var state := _chaos_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
	])
	state.rules.discard_hand_at_end_turn = true
	state.rules.authority_per_turn = 9
	var back := Serialize.game_state_in(Serialize.game_state_out(state))
	assert_true(back.rules.discard_hand_at_end_turn)
	assert_eq(back.rules.authority_per_turn, 9)

	var run := Run.create_run(77, state.rules)
	var run_back := Serialize.run_state_in(Serialize.run_state_out(run))
	assert_eq(run_back.rules.authority_per_turn, 9)
	assert_true(run_back.rules.discard_hand_at_end_turn)


# --- Authority per turn ------------------------------------------------------

func test_authority_per_turn_override() -> void:
	var state := TestHelpers.make_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
		{"kind": P, "side": WHITE, "square": Vector2i(0, 0)},
	])
	state.rules.authority_per_turn = 6
	var next_state := Turn.begin_chaos(state)
	assert_eq(next_state.authority, 6)


func test_black_banner_still_adds_one_authority() -> void:
	var state := TestHelpers.make_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
		{"kind": P, "side": WHITE, "square": Vector2i(0, 0)},
	])
	state.rules.authority_per_turn = 2
	state.relics.append(Types.RelicId.BLACK_BANNER)
	var next_state := Turn.begin_chaos(state)
	assert_eq(next_state.authority, 3)


# --- End-of-turn discard rule ------------------------------------------------

func test_discard_rule_empties_hand_at_end_of_turn() -> void:
	var state := TestHelpers.make_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
		{"kind": P, "side": WHITE, "square": Vector2i(0, 0)},
	], [], ["c1", "c2", "c3"])
	state = TestHelpers.with_hand(state, ["c1", "c2"], 3)
	state.rules.discard_hand_at_end_turn = true

	state = _resolve_all(Turn.end_turn(state))
	assert_eq(state.phase, Types.Phase.INTENT)
	assert_eq(state.hand.size(), 0, "the hand is emptied")
	assert_has(state.discard_pile, "c1")
	assert_has(state.discard_pile, "c2")
	assert_has(state.draw_pile, "c3", "the draw pile is untouched")


func test_default_keeps_leftover_cards_in_hand() -> void:
	var state := TestHelpers.make_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
		{"kind": P, "side": WHITE, "square": Vector2i(0, 0)},
	], [], ["c1", "c2", "c3"])
	state = TestHelpers.with_hand(state, ["c1", "c2"], 3)

	state = _resolve_all(Turn.end_turn(state))
	assert_eq(state.phase, Types.Phase.INTENT)
	assert_eq(state.hand.size(), 2, "leftover cards stay in the hand")
	assert_false(state.discard_pile.has("c1"))


# --- Basic actions -----------------------------------------------------------

func test_basic_move_moves_the_king_and_charges_authority() -> void:
	var state := _chaos_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
		{"kind": P, "side": WHITE, "square": Vector2i(0, 0)},
	])
	var next_state := Actions.apply_action(state, {
		"type": Types.ActionType.BASIC_MOVE,
		"entity_id": "black-king-0",
		"target": Vector2i(4, 6),
	})
	assert_ne(next_state, state)
	var king := Board.entity_by_id(next_state.entities, "black-king-0")
	assert_eq(king.square, Vector2i(4, 6))
	assert_eq(next_state.authority, 2)


func test_basic_attack_kills_an_adjacent_enemy() -> void:
	var state := _chaos_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
		{"kind": P, "side": WHITE, "square": Vector2i(4, 6)},
	])
	var next_state := Actions.apply_action(state, {
		"type": Types.ActionType.BASIC_ATTACK,
		"entity_id": "black-king-0",
		"target": Vector2i(4, 6),
	})
	assert_ne(next_state, state)
	assert_eq(next_state.authority, 2)
	assert_null(Board.entity_by_id(next_state.entities, "white-pawn-1"), "the 1 HP pawn dies")


func test_basic_attack_allows_friendly_fire_like_chess() -> void:
	var state := _chaos_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
		{"kind": P, "side": BLACK, "square": Vector2i(4, 6)},
	])
	var next_state := Actions.apply_action(state, {
		"type": Types.ActionType.BASIC_ATTACK,
		"entity_id": "black-king-0",
		"target": Vector2i(4, 6),
	})
	assert_ne(next_state, state, "friendly fire is a legal (if unwise) chess attack")
	assert_null(Board.entity_by_id(next_state.entities, "black-pawn-1"))
	assert_eq(next_state.king_slain_by, "")


func test_allies_can_use_basic_actions_with_their_chess_rules() -> void:
	var state := _chaos_state([
		{"kind": K, "side": BLACK, "square": Vector2i(0, 0)},
		{"kind": M, "side": BLACK, "square": Vector2i(7, 7), "id": "ally"},
	])
	var next_state := Actions.apply_action(state, {
		"type": Types.ActionType.BASIC_MOVE,
		"entity_id": "ally",
		"target": Vector2i(7, 6),
	})
	assert_ne(next_state, state)
	var ally := Board.entity_by_id(next_state.entities, "ally")
	assert_eq(ally.square, Vector2i(7, 6))


func test_basic_action_rejected_outside_chaos() -> void:
	var state := TestHelpers.make_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
	])
	var next_state := Actions.apply_action(state, {
		"type": Types.ActionType.BASIC_MOVE,
		"entity_id": "black-king-0",
		"target": Vector2i(4, 6),
	})
	assert_eq(next_state, state)
	assert_true(BasicActions.last_error.contains("chaos"))


func test_basic_action_rejected_for_white_pieces() -> void:
	var state := _chaos_state([
		{"kind": P, "side": WHITE, "square": Vector2i(4, 6)},
	])
	var next_state := Actions.apply_action(state, {
		"type": Types.ActionType.BASIC_MOVE,
		"entity_id": "white-pawn-0",
		"target": Vector2i(4, 5),
	})
	assert_eq(next_state, state)
	assert_true(BasicActions.last_error.contains("Black"))


func test_basic_action_rejected_when_disabled() -> void:
	var state := _chaos_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
	])
	state.rules.basic_actions_enabled = false
	var next_state := Actions.apply_action(state, {
		"type": Types.ActionType.BASIC_MOVE,
		"entity_id": "black-king-0",
		"target": Vector2i(4, 6),
	})
	assert_eq(next_state, state)
	assert_true(BasicActions.last_error.contains("disabled"))


func test_basic_action_rejected_without_authority() -> void:
	var state := _chaos_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
	], 0)
	var next_state := Actions.apply_action(state, {
		"type": Types.ActionType.BASIC_ATTACK,
		"entity_id": "black-king-0",
		"target": Vector2i(4, 6),
	})
	assert_eq(next_state, state)
	assert_true(BasicActions.last_error.contains("Authority"))


func test_basic_move_rejected_on_illegal_target() -> void:
	var state := _chaos_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
	])
	var next_state := Actions.apply_action(state, {
		"type": Types.ActionType.BASIC_MOVE,
		"entity_id": "black-king-0",
		"target": Vector2i(6, 5),
	})
	assert_eq(next_state, state)
	assert_true(BasicActions.last_error.contains("cannot move"))


func test_basic_action_cost_zero_is_free() -> void:
	var state := _chaos_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
	], 0)
	state.rules.basic_action_cost = 0
	var next_state := Actions.apply_action(state, {
		"type": Types.ActionType.BASIC_MOVE,
		"entity_id": "black-king-0",
		"target": Vector2i(4, 6),
	})
	assert_ne(next_state, state)
	assert_eq(next_state.authority, 0)


func test_basic_target_helpers() -> void:
	var state := _chaos_state([
		{"kind": K, "side": BLACK, "square": Vector2i(4, 7)},
		{"kind": P, "side": WHITE, "square": Vector2i(4, 6)},
	])
	var moves := BasicActions.move_targets(state, "black-king-0")
	assert_false(moves.has(Vector2i(4, 6)), "occupied squares are not move targets")
	assert_true(moves.has(Vector2i(3, 6)))
	var attacks := BasicActions.attack_targets(state, "black-king-0")
	assert_true(attacks.has(Vector2i(4, 6)), "the occupied neighbour is an attack target")


# --- Run wiring --------------------------------------------------------------

func test_run_rules_flow_into_battles() -> void:
	var rules := RulesConfig.new()
	rules.authority_per_turn = 5
	rules.discard_hand_at_end_turn = true
	var run := Run.create_run(12345, rules)
	assert_eq(run.rules.authority_per_turn, 5)

	var battle_node: MapNode = null
	for node in run.map.rows[0]:
		if node.type == Types.NodeType.NORMAL:
			battle_node = node
			break
	assert_ne(battle_node, null, "the first floor is all normal battles")
	run = Run.enter_node(run, battle_node.id)
	assert_ne(run.battle, null)
	assert_eq(run.battle.rules.authority_per_turn, 5)
	assert_true(run.battle.rules.discard_hand_at_end_turn)


func test_create_run_without_rules_uses_defaults() -> void:
	var run := Run.create_run(42)
	assert_eq(run.rules.authority_per_turn, Config.AUTHORITY_PER_TURN)
	assert_false(run.rules.discard_hand_at_end_turn)
