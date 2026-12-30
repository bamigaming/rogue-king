class_name Board
## Board geometry and tile helpers (port of src/core/board.ts).
## Pure static functions only: every helper returns new values instead of
## mutating its arguments. A square is a Vector2i (x = file 0..7, y = rank 0..7
## with rank 8 at the top), matching the prototype's Square {x, y}.

const FILES := "abcdefgh"

## The eight king-step directions, used by movement cards and adjacency checks.
const KING_STEPS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
	Vector2i(1, 1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]

static func in_bounds(sq: Vector2i) -> bool:
	return sq.x >= 0 and sq.x < Config.BOARD_SIZE and sq.y >= 0 and sq.y < Config.BOARD_SIZE

static func index_of(sq: Vector2i) -> int:
	return sq.y * Config.BOARD_SIZE + sq.x

@warning_ignore("integer_division")
static func square_from_index(index: int) -> Vector2i:
	return Vector2i(index % Config.BOARD_SIZE, index / Config.BOARD_SIZE)

## Chess-style name such as `e1`; y = 0 is rank 8 (White's back rank).
static func square_name(sq: Vector2i) -> String:
	var file := "?"
	if sq.x >= 0 and sq.x < FILES.length():
		file = FILES[sq.x]
	return file + str(Config.BOARD_SIZE - sq.y)

static func create_board() -> Array[int]:
	var board: Array[int] = []
	board.resize(Config.BOARD_SQUARES)
	board.fill(Types.TileKind.FLOOR)
	return board

static func tile_at(board: Array[int], sq: Vector2i) -> int:
	assert(in_bounds(sq), "tile_at received an out-of-bounds square %s" % square_name(sq))
	return board[index_of(sq)]

static func with_tile(board: Array[int], sq: Vector2i, kind: int) -> Array[int]:
	var next_board := board.duplicate()
	next_board[index_of(sq)] = kind
	return next_board

static func is_abyss(board: Array[int], sq: Vector2i) -> bool:
	return tile_at(board, sq) == Types.TileKind.ABYSS

## First entity standing on the square, or null.
static func entity_at(entities: Array[Entity], sq: Vector2i) -> Entity:
	for entity in entities:
		if entity.square == sq:
			return entity
	return null

static func entity_by_id(entities: Array[Entity], id: String) -> Entity:
	for entity in entities:
		if entity.id == id:
			return entity
	return null

## All 64 squares in the fixed resolution order: left to right, top to bottom.
static func all_squares() -> Array[Vector2i]:
	var squares: Array[Vector2i] = []
	for y in Config.BOARD_SIZE:
		for x in Config.BOARD_SIZE:
			squares.append(Vector2i(x, y))
	return squares

static func manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

static func chebyshev(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))

## The unit step from `from` towards `to` (diagonal steps allowed).
static func step(from: Vector2i, to: Vector2i) -> Vector2i:
	return Vector2i(signi(to.x - from.x), signi(to.y - from.y))
