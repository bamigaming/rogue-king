class_name Chess
## Chess movement and attack generation (Section 3, Phase 1 of the turn loop).
##
## Two questions are answered per piece:
##  - attack_options: which squares does this piece threaten? Sliders stop on
##    the first occupied square (friend or foe, because friendly fire is a rule),
##    Knights jump over everything, Pawns threaten their forward diagonals.
##  - move_options: which empty squares may this piece walk to?
##
## Abyss rules (Section 4, invariant 13): sliding pieces are blocked by the
## Abyss and cannot pass it; Knights jump over it but cannot land on it; a
## piece with Wings of Night flies over it but also cannot land on it.

const _ORTHOGONAL: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]

const _DIAGONAL: Array[Vector2i] = [
	Vector2i(1, 1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]

const _ALL_DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
	Vector2i(1, 1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]

const _KNIGHT_OFFSETS: Array[Vector2i] = [
	Vector2i(1, 2),
	Vector2i(2, 1),
	Vector2i(2, -1),
	Vector2i(1, -2),
	Vector2i(-1, -2),
	Vector2i(-2, -1),
	Vector2i(-2, 1),
	Vector2i(-1, 2),
]

## Knights and Wings of Night entities may cross the Abyss (invariant 13).
static func can_cross_abyss(entity: Entity) -> bool:
	return entity.kind == Types.EntityKind.KNIGHT or Buffs.has_buff(entity, Types.BuffId.WINGS_OF_NIGHT)

## Squares the piece threatens. Occupied squares are included (friendly fire).
static func attack_options(state: GameState, entity: Entity) -> Array[MoveOption]:
	match entity.kind:
		Types.EntityKind.ROOK:
			return _slide(state, entity, _ORTHOGONAL)
		Types.EntityKind.BISHOP:
			return _slide(state, entity, _DIAGONAL)
		Types.EntityKind.QUEEN:
			return _slide(state, entity, _ALL_DIRECTIONS)
		Types.EntityKind.KNIGHT:
			return _jumps(state, entity, _KNIGHT_OFFSETS)
		Types.EntityKind.KING, Types.EntityKind.MERCENARY:
			return _jumps(state, entity, Board.KING_STEPS)
		Types.EntityKind.PAWN:
			return _pawn_attacks(state, entity)
	return []

## Empty squares the piece may walk to.
static func move_options(state: GameState, entity: Entity) -> Array[MoveOption]:
	if entity.kind == Types.EntityKind.PAWN:
		return _pawn_moves(state, entity)

	# Pact of Wind: pass through other pieces, but never stop on one.
	if Buffs.has_buff(entity, Types.BuffId.PACT_OF_WIND):
		var directions := _slide_directions(entity.kind)
		if not directions.is_empty():
			return _slide_through(state, entity, directions)

	var options: Array[MoveOption] = []
	for option in attack_options(state, entity):
		if Board.entity_at(state.entities, option.target) == null and not Board.is_abyss(state.board, option.target):
			options.append(option)
	return options

## True when the piece threatens that exact square.
static func attacks_square(state: GameState, entity: Entity, target: Vector2i) -> bool:
	for option in attack_options(state, entity):
		if option.target == target:
			return true
	return false

static func _slide_directions(kind: int) -> Array[Vector2i]:
	match kind:
		Types.EntityKind.ROOK:
			return _ORTHOGONAL
		Types.EntityKind.BISHOP:
			return _DIAGONAL
		Types.EntityKind.QUEEN:
			return _ALL_DIRECTIONS
	return []

## Sliding movement that ignores other pieces but still respects the Abyss.
static func _slide_through(state: GameState, entity: Entity, directions: Array[Vector2i]) -> Array[MoveOption]:
	var options: Array[MoveOption] = []
	var flies := can_cross_abyss(entity)
	for direction in directions:
		var path: Array[Vector2i] = []
		var current: Vector2i = entity.square + direction
		while Board.in_bounds(current):
			var abyss := Board.is_abyss(state.board, current)
			if abyss and not flies:
				break
			path.append(current)
			if not abyss and Board.entity_at(state.entities, current) == null:
				options.append(MoveOption.new(current, path))
			current += direction
	return options

static func _slide(state: GameState, entity: Entity, directions: Array[Vector2i]) -> Array[MoveOption]:
	var options: Array[MoveOption] = []
	var flies := can_cross_abyss(entity)
	for direction in directions:
		var path: Array[Vector2i] = []
		var current: Vector2i = entity.square + direction
		while Board.in_bounds(current):
			var abyss := Board.is_abyss(state.board, current)
			# A grounded slider is stopped by the Abyss before entering it.
			if abyss and not flies:
				break
			path.append(current)
			# A flying piece passes over the Abyss but cannot threaten or land on it.
			if not abyss:
				options.append(MoveOption.new(current, path))
			if Board.entity_at(state.entities, current) != null:
				break
			current += direction
	return options

static func _jumps(state: GameState, entity: Entity, offsets: Array[Vector2i]) -> Array[MoveOption]:
	var options: Array[MoveOption] = []
	for offset in offsets:
		var target: Vector2i = entity.square + offset
		if not Board.in_bounds(target) or Board.is_abyss(state.board, target):
			continue
		var path: Array[Vector2i] = [target]
		options.append(MoveOption.new(target, path))
	return options

static func _pawn_attacks(state: GameState, entity: Entity) -> Array[MoveOption]:
	var forward := 1 if entity.side == Types.Side.WHITE else -1
	var options: Array[MoveOption] = []
	for dx in [-1, 1]:
		var target: Vector2i = Vector2i(entity.square.x + dx, entity.square.y + forward)
		if not Board.in_bounds(target) or Board.is_abyss(state.board, target):
			continue
		var path: Array[Vector2i] = [target]
		options.append(MoveOption.new(target, path))
	return options

static func _pawn_moves(state: GameState, entity: Entity) -> Array[MoveOption]:
	var forward := 1 if entity.side == Types.Side.WHITE else -1
	var home_rank := 1 if entity.side == Types.Side.WHITE else Config.BOARD_SIZE - 2
	var options: Array[MoveOption] = []

	var one: Vector2i = Vector2i(entity.square.x, entity.square.y + forward)
	if not Board.in_bounds(one) or Board.is_abyss(state.board, one) or Board.entity_at(state.entities, one) != null:
		return options
	var path_one: Array[Vector2i] = [one]
	options.append(MoveOption.new(one, path_one))

	# Chess double-step, only from the home rank and only when both squares are free.
	if entity.square.y == home_rank:
		var two: Vector2i = Vector2i(entity.square.x, entity.square.y + forward * 2)
		if Board.in_bounds(two) and not Board.is_abyss(state.board, two) and Board.entity_at(state.entities, two) == null:
			var path_two: Array[Vector2i] = [one, two]
			options.append(MoveOption.new(two, path_two))
	return options

