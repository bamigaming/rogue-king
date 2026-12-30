extends GutTest
## Tests for chess attack/move generation (port of tests/chess behaviour).

const TestHelpers := preload("res://tests/helpers.gd")

func _empty_state() -> GameState:
	return TestHelpers.make_state([])

func test_rook_attacks_14_squares_on_empty_board() -> void:
	var state := _empty_state()
	var rook := Entities.create_entity(Types.EntityKind.ROOK, Types.Side.WHITE, Vector2i(3, 3), {"id": "w-rook"})
	state.entities = [rook]
	var options := Chess.attack_options(state, rook)
	assert_eq(options.size(), 14)

func test_rook_stops_at_first_occupied_square() -> void:
	var state := _empty_state()
	var rook := Entities.create_entity(Types.EntityKind.ROOK, Types.Side.WHITE, Vector2i(3, 3), {"id": "w-rook"})
	var pawn := Entities.create_entity(Types.EntityKind.PAWN, Types.Side.BLACK, Vector2i(3, 5), {"id": "b-pawn"})
	state.entities = [rook, pawn]
	var options := Chess.attack_options(state, rook)
	var targets := []
	for option in options:
		targets.append(option.target)
	assert_has(targets, Vector2i(3, 5), "the occupied square is threatened (friendly fire)")
	assert_false(targets.has(Vector2i(3, 6)), "squares behind the occupant are not threatened")
	assert_eq(options.size(), 12)

func test_knight_jumps_over_abyss_but_cannot_land_on_it() -> void:
	var state := _empty_state()
	state.board = Board.with_tile(state.board, Vector2i(4, 4), Types.TileKind.ABYSS)
	var knight := Entities.create_entity(Types.EntityKind.KNIGHT, Types.Side.WHITE, Vector2i(3, 3), {"id": "w-knight"})
	state.entities = [knight]
	var targets := []
	for option in Chess.attack_options(state, knight):
		targets.append(option.target)
	assert_has(targets, Vector2i(4, 5), "the knight jumps over the abyss square")
	assert_has(targets, Vector2i(5, 4), "the knight jumps over the abyss square")
	assert_false(targets.has(Vector2i(4, 4)), "the knight cannot land on the abyss")

func test_slider_is_blocked_by_abyss() -> void:
	var state := _empty_state()
	state.board = Board.with_tile(state.board, Vector2i(3, 5), Types.TileKind.ABYSS)
	var rook := Entities.create_entity(Types.EntityKind.ROOK, Types.Side.WHITE, Vector2i(3, 3), {"id": "w-rook"})
	state.entities = [rook]
	var targets := []
	for option in Chess.attack_options(state, rook):
		targets.append(option.target)
	assert_has(targets, Vector2i(3, 4), "the square before the abyss is threatened")
	assert_false(targets.has(Vector2i(3, 5)), "the abyss itself is not threatened")
	assert_false(targets.has(Vector2i(3, 6)), "nothing beyond the abyss is threatened")

func test_pawn_attacks_forward_diagonals_only() -> void:
	var state := _empty_state()
	var pawn := Entities.create_entity(Types.EntityKind.PAWN, Types.Side.WHITE, Vector2i(3, 3), {"id": "w-pawn"})
	state.entities = [pawn]
	var targets := []
	for option in Chess.attack_options(state, pawn):
		targets.append(option.target)
	assert_eq(targets.size(), 2)
	assert_has(targets, Vector2i(2, 4))
	assert_has(targets, Vector2i(4, 4))

func test_pawn_moves_one_step_or_two_from_home_rank() -> void:
	var state := _empty_state()
	var pawn := Entities.create_entity(Types.EntityKind.PAWN, Types.Side.WHITE, Vector2i(3, 1), {"id": "w-pawn"})
	state.entities = [pawn]
	var targets := []
	for option in Chess.move_options(state, pawn):
		targets.append(option.target)
	assert_eq(targets.size(), 2, "a pawn on its home rank may move one or two squares")
	assert_has(targets, Vector2i(3, 2))
	assert_has(targets, Vector2i(3, 3))

	var advanced := Entities.create_entity(Types.EntityKind.PAWN, Types.Side.WHITE, Vector2i(3, 3), {"id": "w-pawn-2"})
	state.entities = [advanced]
	var advanced_targets := []
	for option in Chess.move_options(state, advanced):
		advanced_targets.append(option.target)
	assert_eq(advanced_targets.size(), 1, "an advanced pawn may only move one square")

func test_move_options_exclude_occupied_and_abyss() -> void:
	var state := _empty_state()
	state.board = Board.with_tile(state.board, Vector2i(4, 3), Types.TileKind.ABYSS)
	var king := Entities.create_entity(Types.EntityKind.KING, Types.Side.WHITE, Vector2i(3, 3), {"id": "w-king"})
	var friend := Entities.create_entity(Types.EntityKind.PAWN, Types.Side.WHITE, Vector2i(2, 2), {"id": "w-pawn"})
	state.entities = [king, friend]
	var targets := []
	for option in Chess.move_options(state, king):
		targets.append(option.target)
	assert_false(targets.has(Vector2i(4, 3)), "the abyss is not walkable")
	assert_false(targets.has(Vector2i(2, 2)), "an occupied square is not walkable")
	assert_has(targets, Vector2i(2, 3), "a free adjacent square is walkable")

func test_wings_of_night_flies_over_abyss() -> void:
	var state := _empty_state()
	state.board = Board.with_tile(state.board, Vector2i(3, 4), Types.TileKind.ABYSS)
	var rook := Entities.create_entity(Types.EntityKind.ROOK, Types.Side.WHITE, Vector2i(3, 3), {"id": "w-rook"})
	rook.buff = Buff.new(Types.BuffId.WINGS_OF_NIGHT, -1)
	state.entities = [rook]
	var targets := []
	for option in Chess.attack_options(state, rook):
		targets.append(option.target)
	assert_has(targets, Vector2i(3, 5), "the flying rook threatens squares beyond the abyss")
	assert_false(targets.has(Vector2i(3, 4)), "the flying rook still cannot land on the abyss")
