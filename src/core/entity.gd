class_name Entity
extends RefCounted
## Anything that occupies a square: the King, enemies, and Summoned allies.
## Mutation happens only through the effect primitives (Giai đoạn 4); this
## class stays a plain data holder with a deep clone().

var id: String
var side: int = Types.Side.BLACK
var kind: int = Types.EntityKind.PAWN
var square := Vector2i.ZERO
var hp := 1
var max_hp := 1
## Invariant 5: an Entity carries at most one Buff.
var buff: Buff = null
## True for pieces created by a Summon card.
var summoned := false

func clone() -> Entity:
	var copy := Entity.new()
	copy.id = id
	copy.side = side
	copy.kind = kind
	copy.square = square
	copy.hp = hp
	copy.max_hp = max_hp
	copy.buff = buff.clone() if buff != null else null
	copy.summoned = summoned
	return copy
