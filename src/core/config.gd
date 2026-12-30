class_name Config
## Every balance number in Rogue King lives here (port of src/core/config.ts).
## Content files may reference these values, but must not hard-code their own copies.

## The board is a fixed 8x8 grid and is never resized (invariant 1).
const BOARD_SIZE := 8
const BOARD_SQUARES := BOARD_SIZE * BOARD_SIZE

## Authority granted at the start of every Chaos phase (invariant 9).
const AUTHORITY_PER_TURN := 3

## Cards drawn at the start of every Chaos phase (Section 3).
const CARDS_DRAWN_PER_TURN := 5

## Base damage of every attack (invariant 6).
const BASE_DAMAGE := 1

## Damage dealt by a Fire Mark trail at the start of Phase 3.
const FIRE_DAMAGE := 1

## HP table from Section 5, keyed by Types.EntityKind.
const PIECE_HP := {
	Types.EntityKind.KING: 3,
	Types.EntityKind.PAWN: 1,
	Types.EntityKind.KNIGHT: 3,
	Types.EntityKind.BISHOP: 3,
	Types.EntityKind.ROOK: 5,
	Types.EntityKind.QUEEN: 9,
	Types.EntityKind.MERCENARY: 2,
}

## The Black King's HP at run start; the only HP that carries between battles (invariant 11).
const KING_START_HP := 3

## Fire Mark trail lifetime, in turns (Section 7).
const FIRE_MARK_TURNS := 2

## How long a Construct bridge lasts before collapsing back into the Abyss (Section 6).
const CONSTRUCT_TURNS := 3

## Damage a slider takes when its charge is interrupted by a Blocker before the
## final square. The Blocker takes the attack damage; the slider takes this recoil once.
const COLLISION_RECOIL_DAMAGE := 1

## Default seed used by the UI when no seed is supplied.
const DEFAULT_SEED := 20261111

## Map layout: 3 lanes, 8 playable floors plus the boss row.
const MAP_LANES := 3
const MAP_FLOORS := 8

## Encounter shown by the Phase 1 board.
const DEFAULT_ENCOUNTER_ID := "broken-court"
