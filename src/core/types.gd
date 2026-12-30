class_name Types
## Single source of truth for every shared enum (port of src/core/types.ts).
## Nothing in the core may import Node/Scene types: the rules engine is pure.
##
## Godot adaptation: TS string-literal unions become int enums. State classes
## (Entity, Intent, GameState, ...) live in their own files because GDScript
## allows one global class_name per file.

## Which army an Entity belongs to. The player always commands BLACK.
enum Side { BLACK, WHITE }

## The six chess piece kinds.
enum PieceKind { KING, QUEEN, ROOK, BISHOP, KNIGHT, PAWN }

## Everything that can stand on the board, including Summoned mercenaries.
## Shares its first six values with PieceKind, so any PieceKind is a valid EntityKind.
enum EntityKind { KING, QUEEN, ROOK, BISHOP, KNIGHT, PAWN, MERCENARY }

## A board square is either solid floor or the Abyss.
enum TileKind { FLOOR, ABYSS }

## The explicit battle turn state machine (Section 3).
enum Phase { INTENT, CHAOS, RESOLUTION, BATTLE_WON, BATTLE_LOST }

## The four Buffs of Section 7.
enum BuffId { FIRE_MARK, WINGS_OF_NIGHT, PACT_OF_WIND, TAUNT }

## The Relics of Section 8.
enum RelicId { BLACK_BANNER, THORN_MAIL, OBSIDIAN_MIRROR, GRAVE_SIGIL, IRON_CROWN, HOLLOW_QUEEN }

## Room types on the run map.
enum NodeType { NORMAL, ELITE, REST, TREASURE, BOSS }

## The run-level state machine (map -> battle -> reward -> ...).
enum RunPhase { MAP, BATTLE, REWARD, REST, TREASURE, VICTORY, DEFEAT }

## What the player may do at a Rest Site. NONE is the "no choice made" sentinel.
enum RestAction { NONE = -1, HEAL, REMOVE, UPGRADE }

## The three card groups of Section 6.
enum CardGroup { MOVEMENT, SUMMON, SPACE }

## What may stand on a card's target square.
enum TargetTile { EMPTY, ABYSS, PIECE, ALLY, ANY }

## How the target square is reached from the Black King.
enum TargetPattern { ANY, SELF, CLOSE, ADJACENT, KNIGHT, LINE_2, LINE_3, NEAR_2 }

## A locked Intent is either a strike or a walk.
enum IntentKind { ATTACK, MOVE }

## Where damage came from. Collision recoil never triggers reflect Relics.
enum DamageSource { ATTACK, COLLISION, FIRE }

## What a resolved Intent actually did.
enum ResolutionOutcome { STRUCK, MOVED, CANCELLED }

## Why a locked Intent did not do what it promised (Section 10).
enum CancelReason { NONE = -1, ACTOR_DEAD, ACTOR_DISPLACED, PATH_BLOCKED }

## The fixed set of effect primitives (Section 13.2). Every card composes these;
## the engine has no per-card code paths.
enum EffectType {
	MOVE,
	DAMAGE,
	PUSH,
	SUMMON,
	SET_TILE,
	SWAP_TILE,
	APPLY_BUFF,
	DRAW,
	GAIN_AUTHORITY,
}

## Every state change goes through Actions.apply_action() (Section 13.2).
enum ActionType { START_BATTLE, LOCK_INTENTS, BEGIN_CHAOS, PLAY_CARD, END_TURN, RESOLVE_NEXT, BASIC_MOVE, BASIC_ATTACK }

const SIDE_NAMES := {
	Side.BLACK: "black",
	Side.WHITE: "white",
}

const KIND_NAMES := {
	EntityKind.KING: "king",
	EntityKind.QUEEN: "queen",
	EntityKind.ROOK: "rook",
	EntityKind.BISHOP: "bishop",
	EntityKind.KNIGHT: "knight",
	EntityKind.PAWN: "pawn",
	EntityKind.MERCENARY: "mercenary",
}

static func side_name(side: int) -> String:
	return SIDE_NAMES[side]

static func kind_name(kind: int) -> String:
	return KIND_NAMES[kind]

const PHASE_NAMES := {
	Phase.INTENT: "intent",
	Phase.CHAOS: "chaos",
	Phase.RESOLUTION: "resolution",
	Phase.BATTLE_WON: "battle-won",
	Phase.BATTLE_LOST: "battle-lost",
}

static func phase_name(phase: int) -> String:
	return PHASE_NAMES.get(phase, "unknown")
