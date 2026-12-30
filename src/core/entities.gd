class_name Entities
## Entity construction and selectors (port of src/core/entities.ts).
## Read-only helpers; mutation happens only through the effect primitives
## (Giai đoạn 4). `options` accepts: id (String), hp (int), buff (Buff),
## summoned (bool) — mirroring the TypeScript CreateEntityOptions.

static func create_entity(kind: int, side: int, sq: Vector2i, options: Dictionary = {}) -> Entity:
	var def := Pieces.piece_def(kind)
	var max_hp: int = def["max_hp"]
	var hp: int = options.get("hp", max_hp)
	assert(hp > 0 and hp <= max_hp, "create_entity: hp %d is outside 1..%d for %s" % [hp, max_hp, Types.kind_name(kind)])
	var entity := Entity.new()
	entity.id = options.get("id", "%s-%s" % [Types.side_name(side), Types.kind_name(kind)])
	entity.side = side
	entity.kind = kind
	entity.square = sq
	entity.hp = hp
	entity.max_hp = max_hp
	entity.buff = options.get("buff", null)
	entity.summoned = options.get("summoned", false)
	return entity

static func is_player_king(entity: Entity) -> bool:
	return entity.side == Types.Side.BLACK and entity.kind == Types.EntityKind.KING

## The player's Black King, or null when it has fallen.
static func player_king(entities: Array[Entity]) -> Entity:
	for entity in entities:
		if is_player_king(entity):
			return entity
	return null

static func enemies_of(entities: Array[Entity], side: int) -> Array[Entity]:
	var enemies: Array[Entity] = []
	for entity in entities:
		if entity.side != side:
			enemies.append(entity)
	return enemies
