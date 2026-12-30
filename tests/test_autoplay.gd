extends GutTest
## Tests for the dev autoplay picker (pure logic, no scene required).

const PIECES := [
	{"kind": Types.PieceKind.KING, "side": Types.Side.BLACK, "square": Vector2i(4, 7)},
	{"kind": Types.PieceKind.PAWN, "side": Types.Side.WHITE, "square": Vector2i(4, 4)},
]

func test_returns_empty_outside_chaos() -> void:
	var state := TestHelpers.make_state(PIECES)
	state.phase = Types.Phase.INTENT
	assert_eq(Autoplay.pick_action(state).size(), 0)
	assert_eq(Autoplay.pick_action(null).size(), 0)

func test_plays_first_affordable_card_with_target() -> void:
	var state := TestHelpers.make_state(PIECES)
	state = TestHelpers.with_hand(state, ["sidestep"], 3)
	var action := Autoplay.pick_action(state)
	assert_eq(action["type"], Types.ActionType.PLAY_CARD)
	assert_eq(action["card_id"], "sidestep")
	# The chosen target must be one of the card's legal targets.
	var card := CardDefs.card_by_id("sidestep")
	assert_has(Cards.valid_targets(state, card, false), action["target"])

func test_picked_action_is_legal_against_the_engine() -> void:
	var state := TestHelpers.make_state(PIECES)
	state = TestHelpers.with_hand(state, ["sidestep", "shove"], 3)
	var action := Autoplay.pick_action(state)
	var next_state := Actions.apply_action(state, action)
	assert_ne(next_state, state)
	Invariants.assert_invariants(next_state)

func test_ends_turn_when_the_hand_is_empty() -> void:
	var state := TestHelpers.make_state(PIECES)
	state = TestHelpers.with_hand(state, [], 3)
	assert_eq(Autoplay.pick_action(state)["type"], Types.ActionType.END_TURN)

func test_skips_unaffordable_cards() -> void:
	var state := TestHelpers.make_state(PIECES)
	state = TestHelpers.with_hand(state, ["sidestep"], 0)
	assert_eq(Autoplay.pick_action(state)["type"], Types.ActionType.END_TURN)

func test_skips_cards_without_legal_targets() -> void:
	# Shove needs an adjacent piece; the nearest White pawn is far away.
	var state := TestHelpers.make_state(PIECES)
	state = TestHelpers.with_hand(state, ["shove"], 3)
	assert_eq(Autoplay.pick_action(state)["type"], Types.ActionType.END_TURN)