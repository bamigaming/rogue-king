extends GutTest
## Balance constants must match the prototype's src/core/config.ts exactly.

func test_board_is_8x8() -> void:
	assert_eq(Config.BOARD_SIZE, 8)
	assert_eq(Config.BOARD_SQUARES, 64)

func test_turn_economy_matches_the_prototype() -> void:
	assert_eq(Config.AUTHORITY_PER_TURN, 3)
	assert_eq(Config.CARDS_DRAWN_PER_TURN, 5)
	assert_eq(Config.BASE_DAMAGE, 1)
	assert_eq(Config.FIRE_DAMAGE, 1)

func test_piece_hp_table_matches_the_prototype() -> void:
	assert_eq(Config.PIECE_HP[Types.EntityKind.KING], 3)
	assert_eq(Config.PIECE_HP[Types.EntityKind.PAWN], 1)
	assert_eq(Config.PIECE_HP[Types.EntityKind.KNIGHT], 3)
	assert_eq(Config.PIECE_HP[Types.EntityKind.BISHOP], 3)
	assert_eq(Config.PIECE_HP[Types.EntityKind.ROOK], 5)
	assert_eq(Config.PIECE_HP[Types.EntityKind.QUEEN], 9)
	assert_eq(Config.PIECE_HP[Types.EntityKind.MERCENARY], 2)

func test_run_constants_match_the_prototype() -> void:
	assert_eq(Config.KING_START_HP, 3)
	assert_eq(Config.FIRE_MARK_TURNS, 2)
	assert_eq(Config.CONSTRUCT_TURNS, 3)
	assert_eq(Config.COLLISION_RECOIL_DAMAGE, 1)
	assert_eq(Config.DEFAULT_SEED, 20261111)
	assert_eq(Config.MAP_LANES, 3)
	assert_eq(Config.MAP_FLOORS, 8)
	assert_eq(Config.DEFAULT_ENCOUNTER_ID, "broken-court")
