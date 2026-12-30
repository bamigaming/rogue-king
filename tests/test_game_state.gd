extends GutTest
## The clone() contract: mutating a clone never touches the original.

func _make_state() -> GameState:
	var state := TestHelpers.make_state([
		{"kind": Types.EntityKind.KING, "side": Types.Side.BLACK, "square": Vector2i(4, 7), "id": "bk"},
		{"kind": Types.EntityKind.ROOK, "side": Types.Side.WHITE, "square": Vector2i(0, 4), "id": "wr"},
	], [Vector2i(2, 2)], ["card-a", "card-b"])
	state.authority = 3
	state.hand.assign(["card-a"])
	state.draw_pile.assign(["card-b"])
	state.deck_size = 2
	return state

func test_clone_is_independent_for_entities() -> void:
	var original := _make_state()
	var copy := original.clone()
	copy.entities[0].hp = 1
	copy.entities[0].square = Vector2i(0, 0)
	assert_eq(original.entities[0].hp, 3)
	assert_eq(original.entities[0].square, Vector2i(4, 7))

func test_clone_is_independent_for_the_board_and_piles() -> void:
	var original := _make_state()
	var copy := original.clone()
	copy.board[Board.index_of(Vector2i(3, 3))] = Types.TileKind.ABYSS
	copy.hand.append("card-c")
	copy.log.append("new entry")
	assert_eq(Board.tile_at(original.board, Vector2i(3, 3)), Types.TileKind.FLOOR)
	assert_eq(original.hand.size(), 1)
	assert_eq(original.log.size(), 0)

func test_clone_copies_scalars() -> void:
	var original := _make_state()
	var copy := original.clone()
	copy.authority = 0
	copy.turn = 5
	copy.phase = Types.Phase.CHAOS
	assert_eq(original.authority, 3)
	assert_eq(original.turn, 1)
	assert_eq(original.phase, Types.Phase.INTENT)

func test_entity_clone_is_independent_for_buffs() -> void:
	var original := _make_state()
	original.entities[1].buff = Buff.new(Types.BuffId.TAUNT, 2)
	var copy := original.clone()
	copy.entities[1].buff.turns_left = 9
	assert_eq(original.entities[1].buff.turns_left, 2)
