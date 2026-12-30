extends GutTest
## Mirrors tests/board.test.ts from the prototype.

func test_board_is_exactly_64_squares() -> void:
	assert_eq(Config.BOARD_SIZE, 8)
	assert_eq(Board.create_board().size(), Config.BOARD_SQUARES)
	assert_eq(Board.all_squares().size(), 64)

func test_round_trips_between_index_and_square() -> void:
	for sq in Board.all_squares():
		assert_eq(Board.square_from_index(Board.index_of(sq)), sq)

func test_rejects_off_board_squares() -> void:
	assert_true(Board.in_bounds(Vector2i(0, 0)))
	assert_true(Board.in_bounds(Vector2i(7, 7)))
	assert_false(Board.in_bounds(Vector2i(-1, 0)))
	assert_false(Board.in_bounds(Vector2i(8, 0)))
	assert_false(Board.in_bounds(Vector2i(0, 8)))

func test_names_squares_in_chess_notation_with_rank_8_at_the_top() -> void:
	assert_eq(Board.square_name(Vector2i(0, 0)), "a8")
	assert_eq(Board.square_name(Vector2i(4, 7)), "e1")
	assert_eq(Board.square_name(Vector2i(7, 3)), "h5")

func test_lists_squares_left_to_right_top_to_bottom() -> void:
	var squares := Board.all_squares()
	assert_eq(squares[0], Vector2i(0, 0))
	assert_eq(squares[7], Vector2i(7, 0))
	assert_eq(squares[8], Vector2i(0, 1))
	assert_eq(squares[63], Vector2i(7, 7))

func test_sets_tiles_immutably() -> void:
	var board := Board.create_board()
	var next_board := Board.with_tile(board, Vector2i(2, 2), Types.TileKind.ABYSS)
	assert_eq(Board.tile_at(board, Vector2i(2, 2)), Types.TileKind.FLOOR)
	assert_eq(Board.tile_at(next_board, Vector2i(2, 2)), Types.TileKind.ABYSS)
	assert_true(Board.is_abyss(next_board, Vector2i(2, 2)))
	assert_false(Board.is_abyss(board, Vector2i(2, 2)))

func test_finds_entities_by_square() -> void:
	var rook := Entities.create_entity(Types.EntityKind.ROOK, Types.Side.WHITE, Vector2i(0, 4), {"id": "w-rook"})
	var entities: Array[Entity] = [rook]
	assert_eq(Board.entity_at(entities, Vector2i(0, 4)).id, "w-rook")
	assert_null(Board.entity_at(entities, Vector2i(1, 4)))

func test_finds_entities_by_id() -> void:
	var rook := Entities.create_entity(Types.EntityKind.ROOK, Types.Side.WHITE, Vector2i(0, 4), {"id": "w-rook"})
	var entities: Array[Entity] = [rook]
	assert_eq(Board.entity_by_id(entities, "w-rook"), rook)
	assert_null(Board.entity_by_id(entities, "nope"))

func test_measures_manhattan_and_chebyshev_distance() -> void:
	assert_eq(Board.manhattan(Vector2i(0, 0), Vector2i(3, 4)), 7)
	assert_eq(Board.chebyshev(Vector2i(0, 0), Vector2i(3, 4)), 4)
	assert_eq(Board.manhattan(Vector2i(2, 2), Vector2i(2, 2)), 0)

func test_derives_unit_steps() -> void:
	assert_eq(Board.step(Vector2i(1, 1), Vector2i(4, 1)), Vector2i(1, 0))
	assert_eq(Board.step(Vector2i(1, 1), Vector2i(1, 0)), Vector2i(0, -1))
	assert_eq(Board.step(Vector2i(1, 1), Vector2i(0, 0)), Vector2i(-1, -1))

func test_exposes_the_eight_king_steps() -> void:
	assert_eq(Board.KING_STEPS.size(), 8)
	var unique := {}
	for offset in Board.KING_STEPS:
		unique["%d,%d" % [offset.x, offset.y]] = true
	assert_eq(unique.size(), 8)
