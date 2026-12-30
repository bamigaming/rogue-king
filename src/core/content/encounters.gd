class_name Encounters
## Encounter content: enemy formations and the Abyss layout of each battle.
## Adding a fight means adding an entry here, never touching the engine.
## `kind` is "normal", "elite" or "boss".

const ENCOUNTERS: Array[Dictionary] = [
	{
		"id": "broken-court",
		"name": "The Broken Court",
		"kind": "normal",
		"abyss": [Vector2i(2, 4), Vector2i(3, 4), Vector2i(5, 5), Vector2i(6, 2)],
		"placements": [
			{"kind": Types.EntityKind.KING, "side": Types.Side.BLACK, "square": Vector2i(4, 7)},
			{"kind": Types.EntityKind.PAWN, "side": Types.Side.WHITE, "square": Vector2i(3, 2)},
			{"kind": Types.EntityKind.KNIGHT, "side": Types.Side.WHITE, "square": Vector2i(5, 3)},
			{"kind": Types.EntityKind.ROOK, "side": Types.Side.WHITE, "square": Vector2i(4, 4)},
		],
	},
	{
		"id": "twin-blades",
		"name": "Twin Blades",
		"kind": "normal",
		"abyss": [Vector2i(3, 5), Vector2i(5, 5)],
		"placements": [
			{"kind": Types.EntityKind.KING, "side": Types.Side.BLACK, "square": Vector2i(4, 7)},
			{"kind": Types.EntityKind.KNIGHT, "side": Types.Side.WHITE, "square": Vector2i(2, 3)},
			{"kind": Types.EntityKind.KNIGHT, "side": Types.Side.WHITE, "square": Vector2i(6, 3)},
			{"kind": Types.EntityKind.PAWN, "side": Types.Side.WHITE, "square": Vector2i(4, 4)},
		],
	},
	{
		"id": "the-long-rank",
		"name": "The Long Rank",
		"kind": "normal",
		"abyss": [Vector2i(2, 4), Vector2i(4, 4), Vector2i(6, 4)],
		"placements": [
			{"kind": Types.EntityKind.KING, "side": Types.Side.BLACK, "square": Vector2i(4, 7)},
			{"kind": Types.EntityKind.ROOK, "side": Types.Side.WHITE, "square": Vector2i(0, 3)},
			{"kind": Types.EntityKind.BISHOP, "side": Types.Side.WHITE, "square": Vector2i(7, 3)},
			{"kind": Types.EntityKind.PAWN, "side": Types.Side.WHITE, "square": Vector2i(3, 2)},
		],
	},
	{
		"id": "queen-of-dawn",
		"name": "The Queen of Dawn",
		"kind": "elite",
		"abyss": [Vector2i(3, 4), Vector2i(5, 4)],
		"placements": [
			{"kind": Types.EntityKind.KING, "side": Types.Side.BLACK, "square": Vector2i(4, 7)},
			{"kind": Types.EntityKind.QUEEN, "side": Types.Side.WHITE, "square": Vector2i(4, 3)},
			{"kind": Types.EntityKind.PAWN, "side": Types.Side.WHITE, "square": Vector2i(2, 3)},
			{"kind": Types.EntityKind.PAWN, "side": Types.Side.WHITE, "square": Vector2i(6, 3)},
			{"kind": Types.EntityKind.KNIGHT, "side": Types.Side.WHITE, "square": Vector2i(5, 1)},
		],
	},
	{
		"id": "the-white-king",
		"name": "The White King",
		"kind": "boss",
		"abyss": [Vector2i(3, 4), Vector2i(4, 4), Vector2i(5, 4)],
		"placements": [
			{"kind": Types.EntityKind.KING, "side": Types.Side.BLACK, "square": Vector2i(4, 7)},
			{"kind": Types.EntityKind.KING, "side": Types.Side.WHITE, "square": Vector2i(4, 1)},
			{"kind": Types.EntityKind.QUEEN, "side": Types.Side.WHITE, "square": Vector2i(3, 2)},
			{"kind": Types.EntityKind.ROOK, "side": Types.Side.WHITE, "square": Vector2i(7, 2)},
			{"kind": Types.EntityKind.PAWN, "side": Types.Side.WHITE, "square": Vector2i(2, 3)},
		],
	},
]

static func encounter_by_id(id: String) -> Dictionary:
	for encounter in ENCOUNTERS:
		if encounter["id"] == id:
			return encounter
	assert(false, "Unknown encounter: %s" % id)
	return {}

## Encounters of a given kind, used by the run map.
static func encounters_of_kind(kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for encounter in ENCOUNTERS:
		if encounter["kind"] == kind:
			out.append(encounter)
	return out
