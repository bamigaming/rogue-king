extends GutTest
## The invariants must accept every legal fixture state and reject each broken
## one with a specific message.

func _valid_state() -> GameState:
	return TestHelpers.make_state([
		{"kind": Types.EntityKind.KING, "side": Types.Side.BLACK, "square": Vector2i(4, 7), "id": "bk"},
		{"kind": Types.EntityKind.ROOK, "side": Types.Side.WHITE, "square": Vector2i(0, 4), "id": "wr"},
	], [Vector2i(2, 2)], ["card-a"])

func test_accepts_a_legal_state() -> void:
	assert_eq(Invariants.validate(_valid_state()), [])

func test_rejects_a_truncated_board() -> void:
	var state := _valid_state()
	state.board.remove_at(0)
	var violations := Invariants.validate(state)
	assert_eq(violations.size(), 1)
	assert_string_contains(violations[0], "board has 63 tiles")

func test_rejects_an_entity_on_the_abyss() -> void:
	var state := _valid_state()
	state.entities[0].square = Vector2i(2, 2)
	assert_string_contains(Invariants.validate(state)[0], "Abyss")

func test_rejects_duplicate_entity_ids() -> void:
	var state := _valid_state()
	state.entities[1].id = state.entities[0].id
	assert_string_contains(Invariants.validate(state)[0], "duplicate entity id")

func test_rejects_two_entities_on_one_square() -> void:
	var state := _valid_state()
	state.entities[1].square = state.entities[0].square
	assert_string_contains(Invariants.validate(state)[0], "share square")

func test_rejects_hp_above_max() -> void:
	var state := _valid_state()
	state.entities[0].hp = 99
	assert_string_contains(Invariants.validate(state)[0], "above maxHp")

func test_rejects_hp_at_zero() -> void:
	var state := _valid_state()
	state.entities[1].hp = 0
	assert_string_contains(Invariants.validate(state)[0], "still on the board")

func test_rejects_a_negative_authority() -> void:
	var state := _valid_state()
	state.authority = -1
	assert_string_contains(Invariants.validate(state)[0], "authority")

func test_rejects_a_card_in_two_piles() -> void:
	var state := _valid_state()
	state.hand.assign(["card-a"])
	state.discard_pile.assign(["card-a"])
	assert_string_contains(Invariants.validate(state)[0], "more than one pile")

func test_rejects_a_broken_deck_size() -> void:
	var state := _valid_state()
	state.deck_size = 5
	assert_string_contains(Invariants.validate(state)[0], "deck holds")

func test_rejects_a_missing_king_outside_resolution() -> void:
	var state := _valid_state()
	state.entities.remove_at(0)
	assert_string_contains(Invariants.validate(state)[0], "found 0")

func test_allows_a_missing_king_during_resolution() -> void:
	var state := _valid_state()
	state.entities.remove_at(0)
	state.phase = Types.Phase.RESOLUTION
	assert_eq(Invariants.validate(state), [])

func test_rejects_two_black_kings() -> void:
	var state := _valid_state()
	state.entities.append(Entities.create_entity(Types.EntityKind.KING, Types.Side.BLACK, Vector2i(3, 7), {"id": "bk2"}))
	assert_string_contains(Invariants.validate(state)[0], "found 2")

func test_rejects_a_king_above_the_run_maximum() -> void:
	var state := _valid_state()
	state.entities[0].max_hp = 5
	state.entities[0].hp = 4
	assert_string_contains(Invariants.validate(state)[0], "above the run maximum")

func test_rejects_fire_on_an_abyss_tile() -> void:
	var state := _valid_state()
	state.fire.append(FireTile.new(Vector2i(2, 2), 1))
	assert_string_contains(Invariants.validate(state)[0], "is not floor")

func test_rejects_a_bridge_with_no_turns_left() -> void:
	var state := _valid_state()
	state.bridges.append(Bridge.new(Vector2i(3, 3), 0))
	assert_string_contains(Invariants.validate(state)[0], "turns left")

func test_checks_can_be_disabled_for_bulk_simulations() -> void:
	Invariants.set_checks_enabled(false)
	assert_false(Invariants.checks_are_enabled())
	Invariants.set_checks_enabled(true)
	assert_true(Invariants.checks_are_enabled())
