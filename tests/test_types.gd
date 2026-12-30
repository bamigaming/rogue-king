extends GutTest
## The enum layout the rest of the port relies on.

func test_entity_kind_extends_piece_kind() -> void:
	# The first six EntityKind values must equal the PieceKind values so any
	# PieceKind is a valid EntityKind (prefix property).
	var piece_values := Types.PieceKind.values()
	var entity_values := Types.EntityKind.values()
	for i in piece_values.size():
		assert_eq(piece_values[i], entity_values[i])

func test_side_and_kind_names() -> void:
	assert_eq(Types.side_name(Types.Side.BLACK), "black")
	assert_eq(Types.side_name(Types.Side.WHITE), "white")
	assert_eq(Types.kind_name(Types.EntityKind.KING), "king")
	assert_eq(Types.kind_name(Types.EntityKind.MERCENARY), "mercenary")

func test_sentinel_enums_start_at_minus_one() -> void:
	assert_eq(Types.CancelReason.NONE, -1)
	assert_eq(Types.RestAction.NONE, -1)
