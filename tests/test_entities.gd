extends GutTest
## Mirrors tests/entities.test.ts from the prototype.

func test_uses_the_hp_table_from_the_config() -> void:
	assert_eq(Entities.create_entity(Types.EntityKind.PAWN, Types.Side.WHITE, Vector2i.ZERO).max_hp, 1)
	assert_eq(Entities.create_entity(Types.EntityKind.KNIGHT, Types.Side.WHITE, Vector2i.ZERO).max_hp, 3)
	assert_eq(Entities.create_entity(Types.EntityKind.BISHOP, Types.Side.WHITE, Vector2i.ZERO).max_hp, 3)
	assert_eq(Entities.create_entity(Types.EntityKind.ROOK, Types.Side.WHITE, Vector2i.ZERO).max_hp, 5)
	assert_eq(Entities.create_entity(Types.EntityKind.QUEEN, Types.Side.WHITE, Vector2i.ZERO).max_hp, 9)
	assert_eq(Entities.create_entity(Types.EntityKind.KING, Types.Side.BLACK, Vector2i.ZERO).max_hp, 3)
	assert_eq(Entities.create_entity(Types.EntityKind.MERCENARY, Types.Side.BLACK, Vector2i.ZERO).max_hp, 2)

func test_starts_at_full_hp_with_no_buff_and_not_summoned() -> void:
	var entity := Entities.create_entity(Types.EntityKind.ROOK, Types.Side.WHITE, Vector2i(1, 1))
	assert_eq(entity.hp, entity.max_hp)
	assert_null(entity.buff)
	assert_false(entity.summoned)

func test_defaults_to_a_side_kind_id() -> void:
	var entity := Entities.create_entity(Types.EntityKind.ROOK, Types.Side.WHITE, Vector2i(1, 1))
	assert_eq(entity.id, "white-rook")

func test_accepts_an_explicit_id_hp_and_buff() -> void:
	var entity := Entities.create_entity(Types.EntityKind.ROOK, Types.Side.WHITE, Vector2i(1, 1), {
		"id": "w-rook-9",
		"hp": 2,
		"buff": Buff.new(Types.BuffId.TAUNT, 1),
		"summoned": true,
	})
	assert_eq(entity.id, "w-rook-9")
	assert_eq(entity.hp, 2)
	assert_eq(entity.buff.id, Types.BuffId.TAUNT)
	assert_eq(entity.buff.turns_left, 1)
	assert_true(entity.summoned)

func test_finds_the_black_king_and_only_the_black_king() -> void:
	var black_king := Entities.create_entity(Types.EntityKind.KING, Types.Side.BLACK, Vector2i(4, 7), {"id": "bk"})
	var white_king := Entities.create_entity(Types.EntityKind.KING, Types.Side.WHITE, Vector2i(4, 0), {"id": "wk"})
	var entities: Array[Entity] = [white_king, black_king]
	assert_eq(Entities.player_king(entities).id, "bk")
	assert_false(Entities.is_player_king(white_king))
	assert_true(Entities.is_player_king(black_king))

func test_returns_null_when_the_king_is_gone() -> void:
	var entities: Array[Entity] = [Entities.create_entity(Types.EntityKind.PAWN, Types.Side.WHITE, Vector2i.ZERO)]
	assert_null(Entities.player_king(entities))

func test_lists_the_entities_of_the_opposing_side() -> void:
	var black := Entities.create_entity(Types.EntityKind.KING, Types.Side.BLACK, Vector2i(4, 7), {"id": "bk"})
	var white := Entities.create_entity(Types.EntityKind.PAWN, Types.Side.WHITE, Vector2i.ZERO, {"id": "wp"})
	var entities: Array[Entity] = [black, white]
	assert_eq(Entities.enemies_of(entities, Types.Side.BLACK).map(func(e): return e.id), ["wp"])
	assert_eq(Entities.enemies_of(entities, Types.Side.WHITE).map(func(e): return e.id), ["bk"])
