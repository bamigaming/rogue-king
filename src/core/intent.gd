class_name Intent
extends RefCounted
## A locked-in White action for the current turn (Section 3, Phase 1).
## `target_square` is fixed at lock time and never follows the piece (invariant 8).

var id: String
var piece_id: String
var from_square := Vector2i.ZERO
var target_square := Vector2i.ZERO
var kind: int = Types.IntentKind.ATTACK
## Squares walked through: `from_square` excluded, `target_square` included.
var path: Array[Vector2i] = []
var damage := 1

func clone() -> Intent:
	var copy := Intent.new()
	copy.id = id
	copy.piece_id = piece_id
	copy.from_square = from_square
	copy.target_square = target_square
	copy.kind = kind
	copy.path = path.duplicate()
	copy.damage = damage
	return copy
