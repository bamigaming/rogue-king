extends GutTest
## Card targeting and effect tests (port of tests/cards behaviour).

const TestHelpers := preload("res://tests/helpers.gd")

const HAND := ["sidestep#1", "shove#1", "raise-pawn#1", "shatter#1", "sinkhole#1", "rally#1"]

func _chaos_state() -> GameState:
	var state := TestHelpers.make_state([
		{"kind": Types.EntityKind.KING, "side": Types.Side.BLACK, "square": Vector2i(4, 7), "id": "b-king"},
		{"kind": Types.EntityKind.PAWN, "side": Types.Side.WHITE, "square": Vector2i(3, 6), "id": "w-pawn"},
	], [], HAND)
	return TestHelpers.with_hand(state, HAND, 3)

func test_sidestep_targets_adjacent_empty_squares() -> void:
	var state := _chaos_state()
	var card := CardDefs.card_by_id("sidestep#1")
	var targets := Cards.valid_targets(state, card)
	assert_eq(targets.size(), 4, "five in-bounds neighbours minus the square held by the white pawn")
	assert_has(targets, Vector2i(5, 6))
	assert_false(targets.has(Vector2i(3, 6)), "an occupied square is not a legal target")

func test_play_move_card_moves_the_king() -> void:
	var state := _chaos_state()
	var played := Cards.play_card(state, "sidestep#1", Vector2i(5, 6))
	var king := Entities.player_king(played.entities)
	assert_eq(king.square, Vector2i(5, 6))
	assert_eq(played.authority, 2, "the cost is paid")
	assert_false(played.hand.has("sidestep#1"), "the card leaves the hand")
	assert_true(played.discard_pile.has("sidestep#1"), "the card joins the discard pile")

func test_play_card_requires_enough_authority() -> void:
	var state := _chaos_state()
	var poor := state.clone()
	poor.authority = 0
	var rejected := Cards.play_card(poor, "sidestep#1", Vector2i(5, 6))
	assert_eq(rejected, poor, "an unaffordable card does not change the state")

func test_play_card_rejects_invalid_targets() -> void:
	var state := _chaos_state()
	var rejected := Cards.play_card(state, "sidestep#1", Vector2i(0, 0))
	assert_eq(rejected, state, "an illegal target does not change the state")

func test_shove_pushes_the_victim_away_from_the_king() -> void:
	var state := _chaos_state()
	var played := Cards.play_card(state, "shove#1", Vector2i(3, 6))
	var pawn := Board.entity_by_id(played.entities, "w-pawn")
	assert_eq(pawn.square, Vector2i(2, 5), "the pawn is pushed one square directly away from the king")

func test_shatter_turns_an_empty_tile_into_abyss() -> void:
	var state := _chaos_state()
	var played := Cards.play_card(state, "shatter#1", Vector2i(0, 0))
	assert_eq(played.board[Board.index_of(Vector2i(0, 0))], Types.TileKind.ABYSS)

func test_sinkhole_drowns_the_piece_on_the_square() -> void:
	var state := _chaos_state()
	var played := Cards.play_card(state, "sinkhole#1", Vector2i(3, 6))
	assert_eq(played.board[Board.index_of(Vector2i(3, 6))], Types.TileKind.ABYSS)
	assert_eq(Board.entity_by_id(played.entities, "w-pawn"), null, "the piece standing there drowns")

func test_raise_pawn_summons_an_ally() -> void:
	var state := _chaos_state()
	var played := Cards.play_card(state, "raise-pawn#1", Vector2i(5, 6))
	var summoned := 0
	for entity in played.entities:
		if entity.side == Types.Side.BLACK and entity.kind == Types.EntityKind.PAWN:
			summoned += 1
			assert_true(entity.summoned, "the new pawn is a summon")
	assert_eq(summoned, 1)

func test_rally_grants_authority() -> void:
	var state := _chaos_state()
	var played := Cards.play_card(state, "rally#1", Vector2i(4, 7))
	assert_eq(played.authority, 4, "rally costs 1 and grants 2")

func test_card_stats_resolves_upgrades() -> void:
	var card := CardDefs.card_by_id("sidestep#1")
	var base := CardDefs.card_stats(card, false)
	assert_eq(base["cost"], 1)
	assert_eq(base["name"], "Sidestep")
	var upgraded := CardDefs.card_stats(card, true)
	assert_eq(upgraded["cost"], 0)
	assert_eq(upgraded["name"], "Sidestep+")
	assert_eq(upgraded["targeting"], card["targeting"], "the upgrade inherits the base targeting")

func test_starter_deck_instance_ids_are_unique() -> void:
	var seen := {}
	for instance_id in CardDefs.STARTER_DECK:
		assert_false(seen.has(instance_id), "instance id %s appears twice" % instance_id)
		seen[instance_id] = true
		assert_true(CardDefs.card_by_id(instance_id).size() > 0)
	assert_eq(CardDefs.STARTER_DECK.size(), 18)

