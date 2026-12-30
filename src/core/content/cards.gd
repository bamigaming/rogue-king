class_name CardDefs
## Card content (Section 6). Every card is pure data: a targeting rule plus a
## list of effect primitives. Adding a card never touches the engine.
##
## Piles store unique *instance* ids of the form `cardId#n`, so a deck may hold
## several copies of the same card without breaking invariant 10.

## Upgrade targeting: null means "same as the base card" (Types.TargetingInherit).
const TARGETING_INHERIT := -1

static func _t(tile: int, pattern: int) -> Dictionary:
	return {"tile": tile, "pattern": pattern}

static func _card(id: String, card_name: String, cost: int, group: String, description: String, targeting: Dictionary, effects: Array, upgrade: Dictionary) -> Dictionary:
	return {
		"id": id, "name": card_name, "cost": cost, "group": group,
		"description": description, "targeting": targeting, "effects": effects, "upgrade": upgrade,
	}

static func _up(up_name: String, up_description: String, up_cost: int, up_effects: Array, up_targeting: Dictionary) -> Dictionary:
	return {"name": up_name, "description": up_description, "cost": up_cost, "effects": up_effects, "targeting": up_targeting}

static var CARD_DEFS: Array[Dictionary] = [
	# --- Footwork: the Black King's own movement -----------------------------
	_card("night-leap", "Night Leap", 1, "movement", "The King jumps in an L shape.",
		_t(Types.TargetTile.EMPTY, Types.TargetPattern.KNIGHT),
		[{"type": Types.EffectType.MOVE}],
		_up("Night Leap+", "The King jumps in an L shape. Costs 0.", 0, [{"type": Types.EffectType.MOVE}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("sidestep", "Sidestep", 1, "movement", "The King steps one square in any direction.",
		_t(Types.TargetTile.EMPTY, Types.TargetPattern.ADJACENT),
		[{"type": Types.EffectType.MOVE}],
		_up("Sidestep+", "The King steps one square in any direction. Costs 0.", 0, [{"type": Types.EffectType.MOVE}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("dash", "Dash", 1, "movement", "The King dashes two squares in a straight line.",
		_t(Types.TargetTile.EMPTY, Types.TargetPattern.LINE_2),
		[{"type": Types.EffectType.MOVE}],
		_up("Dash+", "The King dashes two squares in a straight line. Costs 0.", 0, [{"type": Types.EffectType.MOVE}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("long-dash", "Long Dash", 2, "movement", "The King dashes up to three squares in a straight line.",
		_t(Types.TargetTile.EMPTY, Types.TargetPattern.LINE_3),
		[{"type": Types.EffectType.MOVE}],
		_up("Long Dash+", "The King dashes up to three squares in a straight line. Costs 1.", 1, [{"type": Types.EffectType.MOVE}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("shadow-step", "Shadow Step", 2, "movement", "The King slips to any empty square within two.",
		_t(Types.TargetTile.EMPTY, Types.TargetPattern.NEAR_2),
		[{"type": Types.EffectType.MOVE}],
		_up("Shadow Step+", "The King slips to any empty square within two. Costs 1.", 1, [{"type": Types.EffectType.MOVE}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("shove", "Shove", 1, "movement", "Push an adjacent piece one square away.",
		_t(Types.TargetTile.PIECE, Types.TargetPattern.ADJACENT),
		[{"type": Types.EffectType.PUSH, "distance": 1}],
		_up("Shove+", "Push an adjacent piece two squares away.", 1, [{"type": Types.EffectType.PUSH, "distance": 2}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("ram", "Ram", 2, "movement", "Push an adjacent piece two squares away.",
		_t(Types.TargetTile.PIECE, Types.TargetPattern.ADJACENT),
		[{"type": Types.EffectType.PUSH, "distance": 2}],
		_up("Ram+", "Push an adjacent piece three squares away.", 2, [{"type": Types.EffectType.PUSH, "distance": 3}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("charge", "Charge", 2, "movement", "Deal 1 damage to an adjacent piece, then push it one square away.",
		_t(Types.TargetTile.PIECE, Types.TargetPattern.ADJACENT),
		[{"type": Types.EffectType.DAMAGE, "amount": 1}, {"type": Types.EffectType.PUSH, "distance": 1}],
		_up("Charge+", "Deal 2 damage to an adjacent piece, then push it one square away.", 2, [{"type": Types.EffectType.DAMAGE, "amount": 2}, {"type": Types.EffectType.PUSH, "distance": 1}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),

	# --- Soldiers: Summoned allies -------------------------------------------
	_card("raise-pawn", "Raise Pawn", 1, "summon", "Summon a Black Pawn on an empty square next to the King.",
		_t(Types.TargetTile.EMPTY, Types.TargetPattern.ADJACENT),
		[{"type": Types.EffectType.SUMMON, "kind": Types.EntityKind.PAWN}],
		_up("Raise Pawn+", "Summon a Black Pawn on an empty square next to the King. Costs 0.", 0, [{"type": Types.EffectType.SUMMON, "kind": Types.EntityKind.PAWN}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("hire-mercenary", "Hire Mercenary", 2, "summon", "Summon a mercenary on an empty square next to the King.",
		_t(Types.TargetTile.EMPTY, Types.TargetPattern.ADJACENT),
		[{"type": Types.EffectType.SUMMON, "kind": Types.EntityKind.MERCENARY}],
		_up("Hire Mercenary+", "Summon a mercenary on an empty square next to the King. Costs 1.", 1, [{"type": Types.EffectType.SUMMON, "kind": Types.EntityKind.MERCENARY}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("raise-knight", "Raise Knight", 2, "summon", "Summon a Black Knight on an empty square next to the King.",
		_t(Types.TargetTile.EMPTY, Types.TargetPattern.ADJACENT),
		[{"type": Types.EffectType.SUMMON, "kind": Types.EntityKind.KNIGHT}],
		_up("Raise Knight+", "Summon a Black Knight on an empty square next to the King. Costs 1.", 1, [{"type": Types.EffectType.SUMMON, "kind": Types.EntityKind.KNIGHT}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("raise-bishop", "Raise Bishop", 2, "summon", "Summon a Black Bishop on an empty square next to the King.",
		_t(Types.TargetTile.EMPTY, Types.TargetPattern.ADJACENT),
		[{"type": Types.EffectType.SUMMON, "kind": Types.EntityKind.BISHOP}],
		_up("Raise Bishop+", "Summon a Black Bishop on an empty square next to the King. Costs 1.", 1, [{"type": Types.EffectType.SUMMON, "kind": Types.EntityKind.BISHOP}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("raise-rook", "Raise Rook", 3, "summon", "Summon a Black Rook on an empty square next to the King.",
		_t(Types.TargetTile.EMPTY, Types.TargetPattern.ADJACENT),
		[{"type": Types.EffectType.SUMMON, "kind": Types.EntityKind.ROOK}],
		_up("Raise Rook+", "Summon a Black Rook on an empty square next to the King. Costs 2.", 2, [{"type": Types.EffectType.SUMMON, "kind": Types.EntityKind.ROOK}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("rally", "Rally", 1, "summon", "Gain 2 Authority.",
		_t(Types.TargetTile.ANY, Types.TargetPattern.SELF),
		[{"type": Types.EffectType.GAIN_AUTHORITY, "amount": 2}],
		_up("Rally+", "Gain 3 Authority.", 1, [{"type": Types.EffectType.GAIN_AUTHORITY, "amount": 3}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("feint", "Feint", 1, "movement", "Deal 1 damage to an adjacent piece and gain 1 Authority.",
		_t(Types.TargetTile.PIECE, Types.TargetPattern.ADJACENT),
		[{"type": Types.EffectType.DAMAGE, "amount": 1}, {"type": Types.EffectType.GAIN_AUTHORITY, "amount": 1}],
		_up("Feint+", "Deal 2 damage to an adjacent piece and gain 1 Authority.", 1, [{"type": Types.EffectType.DAMAGE, "amount": 2}, {"type": Types.EffectType.GAIN_AUTHORITY, "amount": 1}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),

	# --- Space: terrain ------------------------------------------------------
	_card("shatter", "Shatter", 1, "space", "Turn an empty tile into Abyss.",
		_t(Types.TargetTile.EMPTY, Types.TargetPattern.ANY),
		[{"type": Types.EffectType.SET_TILE, "tile": Types.TileKind.ABYSS, "turns": -1}],
		_up("Shatter+", "Turn an empty tile into Abyss. Costs 0.", 0, [{"type": Types.EffectType.SET_TILE, "tile": Types.TileKind.ABYSS, "turns": -1}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),

	_card("construct", "Construct", 1, "space", "Bridge an Abyss square for a few turns.",
		_t(Types.TargetTile.ABYSS, Types.TargetPattern.ANY),
		[{"type": Types.EffectType.SET_TILE, "tile": Types.TileKind.FLOOR, "turns": Config.CONSTRUCT_TURNS}],
		_up("Construct+", "Bridge an Abyss square for a few turns. Costs 0.", 0, [{"type": Types.EffectType.SET_TILE, "tile": Types.TileKind.FLOOR, "turns": Config.CONSTRUCT_TURNS}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("bridge", "Bridge", 2, "space", "Permanently fill an Abyss square.",
		_t(Types.TargetTile.ABYSS, Types.TargetPattern.ANY),
		[{"type": Types.EffectType.SET_TILE, "tile": Types.TileKind.FLOOR, "turns": -1}],
		_up("Bridge+", "Permanently fill an Abyss square. Costs 1.", 1, [{"type": Types.EffectType.SET_TILE, "tile": Types.TileKind.FLOOR, "turns": -1}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("swap", "Swap", 1, "space", "Swap an Abyss square with the nearest empty tile.",
		_t(Types.TargetTile.ABYSS, Types.TargetPattern.ANY),
		[{"type": Types.EffectType.SWAP_TILE}],
		_up("Swap+", "Swap an Abyss square with the nearest empty tile. Costs 0.", 0, [{"type": Types.EffectType.SWAP_TILE}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("sinkhole", "Sinkhole", 2, "space", "Drop an adjacent piece into the Abyss. Instant Kill.",
		_t(Types.TargetTile.PIECE, Types.TargetPattern.ADJACENT),
		[{"type": Types.EffectType.SET_TILE, "tile": Types.TileKind.ABYSS, "turns": -1}],
		_up("Sinkhole+", "Drop an adjacent piece into the Abyss. Instant Kill. Costs 1.", 1, [{"type": Types.EffectType.SET_TILE, "tile": Types.TileKind.ABYSS, "turns": -1}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),

	# --- Buffs (Section 7) ---------------------------------------------------
	_card("fire-mark", "Fire Mark", 1, "space", "A nearby ally leaves a trail of fire as it moves.",
		_t(Types.TargetTile.ALLY, Types.TargetPattern.CLOSE),
		[{"type": Types.EffectType.APPLY_BUFF, "buff": Types.BuffId.FIRE_MARK}],
		_up("Fire Mark+", "A nearby ally leaves a trail of fire as it moves. Costs 0.", 0, [{"type": Types.EffectType.APPLY_BUFF, "buff": Types.BuffId.FIRE_MARK}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("wings-of-night", "Wings of Night", 1, "movement", "A nearby ally flies straight over the Abyss.",
		_t(Types.TargetTile.ALLY, Types.TargetPattern.CLOSE),
		[{"type": Types.EffectType.APPLY_BUFF, "buff": Types.BuffId.WINGS_OF_NIGHT}],
		_up("Wings of Night+", "A nearby ally flies straight over the Abyss. Costs 0.", 0, [{"type": Types.EffectType.APPLY_BUFF, "buff": Types.BuffId.WINGS_OF_NIGHT}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("pact-of-wind", "Pact of Wind", 1, "movement", "A nearby ally moves through other pieces.",
		_t(Types.TargetTile.ALLY, Types.TargetPattern.CLOSE),
		[{"type": Types.EffectType.APPLY_BUFF, "buff": Types.BuffId.PACT_OF_WIND}],
		_up("Pact of Wind+", "A nearby ally moves through other pieces. Costs 0.", 0, [{"type": Types.EffectType.APPLY_BUFF, "buff": Types.BuffId.PACT_OF_WIND}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("taunt", "Taunt", 1, "summon", "White attacks this ally before the King.",
		_t(Types.TargetTile.ALLY, Types.TargetPattern.CLOSE),
		[{"type": Types.EffectType.APPLY_BUFF, "buff": Types.BuffId.TAUNT}],
		_up("Taunt+", "White attacks this ally before the King. Costs 0.", 0, [{"type": Types.EffectType.APPLY_BUFF, "buff": Types.BuffId.TAUNT}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
	_card("scout", "Scout", 0, "movement", "Draw 1 card.",
		_t(Types.TargetTile.ANY, Types.TargetPattern.SELF),
		[{"type": Types.EffectType.DRAW, "count": 1}],
		_up("Scout+", "Draw 2 cards.", 0, [{"type": Types.EffectType.DRAW, "count": 2}], {"tile": TARGETING_INHERIT, "pattern": TARGETING_INHERIT})),
]

## The deck every run starts with.
static var STARTER_DECK: Array[String] = _build_deck([
	"shove", "shove", "sidestep", "sidestep", "dash", "night-leap", "ram",
	"raise-pawn", "hire-mercenary", "shatter", "sinkhole", "swap", "rally",
	"feint", "fire-mark", "wings-of-night", "pact-of-wind", "taunt",
])

## Turns a list of card ids into unique instance ids (`shove#1`, `shove#2`, ...).
static func _build_deck(card_ids: Array) -> Array[String]:
	var counts := {}
	var out: Array[String] = []
	for card_id in card_ids:
		var next: int = counts.get(card_id, 0) + 1
		counts[card_id] = next
		out.append("%s#%d" % [card_id, next])
	return out

static func card_id_of(instance_id: String) -> String:
	var hash_index := instance_id.find("#")
	return instance_id if hash_index == -1 else instance_id.substr(0, hash_index)

static func card_by_id(instance_id: String) -> Dictionary:
	var id := card_id_of(instance_id)
	for card in CARD_DEFS:
		if card["id"] == id:
			return card
	assert(false, "Unknown card: %s" % id)
	return {}

## Resolves a card to its base or upgraded numbers.
static func card_stats(card: Dictionary, upgraded: bool) -> Dictionary:
	if not upgraded or card["upgrade"].is_empty():
		return {
			"name": card["name"], "description": card["description"], "cost": card["cost"],
			"effects": card["effects"], "targeting": card["targeting"],
		}
	var upgrade: Dictionary = card["upgrade"]
	var targeting: Dictionary = upgrade["targeting"]
	if targeting["tile"] == TARGETING_INHERIT:
		targeting = card["targeting"]
	return {
		"name": upgrade["name"], "description": upgrade["description"], "cost": upgrade["cost"],
		"effects": upgrade["effects"], "targeting": targeting,
	}

