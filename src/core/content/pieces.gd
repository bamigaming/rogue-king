class_name Pieces
## Piece content (port of src/core/content/pieces.ts): names and HP come from
## the balance config, never from literals here. `charge_collision` marks the
## sliding pieces whose charge can be interrupted by a Blocker; each slider can
## be switched off independently.

const _PIECE_META := {
	Types.EntityKind.KING: {"name": "King", "is_king": true, "charge_collision": false},
	Types.EntityKind.QUEEN: {"name": "Queen", "is_king": false, "charge_collision": true},
	Types.EntityKind.ROOK: {"name": "Rook", "is_king": false, "charge_collision": true},
	Types.EntityKind.BISHOP: {"name": "Bishop", "is_king": false, "charge_collision": true},
	Types.EntityKind.KNIGHT: {"name": "Knight", "is_king": false, "charge_collision": false},
	Types.EntityKind.PAWN: {"name": "Pawn", "is_king": false, "charge_collision": false},
	Types.EntityKind.MERCENARY: {"name": "Mercenary", "is_king": false, "charge_collision": false},
}

## Returns {kind, name, max_hp, is_king, charge_collision} for the piece kind.
static func piece_def(kind: int) -> Dictionary:
	var meta: Dictionary = _PIECE_META[kind]
	return {
		"kind": kind,
		"name": meta["name"],
		"max_hp": Config.PIECE_HP[kind],
		"is_king": meta["is_king"],
		"charge_collision": meta["charge_collision"],
	}
