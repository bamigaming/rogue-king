class_name Relics
## Relic content (Section 8). Relics are permanent passives for the whole run;
## the engine consults them through has_relic().

const RELICS: Array[Dictionary] = [
	{
		"id": Types.RelicId.BLACK_BANNER,
		"name": "Black Banner",
		"description": "Start every turn with 1 extra Authority.",
	},
	{
		"id": Types.RelicId.THORN_MAIL,
		"name": "Thorn Mail",
		"description": "When the King is hit, the attacker takes 1 damage.",
	},
	{
		"id": Types.RelicId.OBSIDIAN_MIRROR,
		"name": "Obsidian Mirror",
		"description": "Draw 1 extra card each turn.",
	},
	{
		"id": Types.RelicId.GRAVE_SIGIL,
		"name": "Grave Sigil",
		"description": "The first card you play each turn costs 1 less.",
	},
	{
		"id": Types.RelicId.IRON_CROWN,
		"name": "Iron Crown",
		"description": "Recover 1 HP after every won battle.",
	},
	{
		"id": Types.RelicId.HOLLOW_QUEEN,
		"name": "Hollow Queen",
		"description": "Begin every battle with a free Black Pawn.",
	},
]

static func relic_by_id(id: int) -> Dictionary:
	for relic in RELICS:
		if relic["id"] == id:
			return relic
	assert(false, "Unknown relic: %d" % id)
	return {}

static func has_relic(relics: Array[int], id: int) -> bool:
	return relics.has(id)
