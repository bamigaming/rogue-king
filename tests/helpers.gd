class_name TestHelpers
extends RefCounted
## Test fixture (port of tests/helpers.ts): builds a GameState from an explicit
## piece list so core tests do not depend on the shipped encounters.
##
## A piece spec is a Dictionary with keys: kind, side, square, and optionally
## id, buff, hp.

static func make_state(pieces: Array, abyss: Array = [], deck: Array = []) -> GameState:
	var board := Board.create_board()
	for abyss_square in abyss:
		board = Board.with_tile(board, abyss_square, Types.TileKind.ABYSS)

	var entities: Array[Entity] = []
	var index := 0
	for piece in pieces:
		var options := {}
		if piece.has("id"):
			options["id"] = piece["id"]
		else:
			options["id"] = "%s-%s-%d" % [Types.side_name(piece["side"]), Types.kind_name(piece["kind"]), index]
		if piece.has("buff"):
			options["buff"] = piece["buff"]
		if piece.has("hp"):
			options["hp"] = piece["hp"]
		entities.append(Entities.create_entity(piece["kind"], piece["side"], piece["square"], options))
		index += 1

	var state := GameState.new()
	state.seed_value = 1
	state.rng_state = 1
	state.turn = 1
	state.phase = Types.Phase.INTENT
	state.board = board
	state.entities = entities
	state.draw_pile.assign(deck)
	state.deck_size = deck.size()
	return state

## Puts the given cards in the hand and opens the Chaos phase.
## The hand cards are removed from the other piles so invariant 10 holds.
static func with_hand(state: GameState, hand: Array, authority: int = 3) -> GameState:
	var next_state := state.clone()
	next_state.phase = Types.Phase.CHAOS
	next_state.hand.assign(hand)
	var hand_set := {}
	for card_id in hand:
		hand_set[card_id] = true
	var draw_pile: Array[String] = []
	for card_id in state.draw_pile:
		if not hand_set.has(card_id):
			draw_pile.append(card_id)
	var discard_pile: Array[String] = []
	for card_id in state.discard_pile:
		if not hand_set.has(card_id):
			discard_pile.append(card_id)
	next_state.draw_pile = draw_pile
	next_state.discard_pile = discard_pile
	next_state.authority = authority
	next_state.deck_size = draw_pile.size() + discard_pile.size() + state.exhausted.size() + hand.size()
	return next_state
