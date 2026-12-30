class_name UILayout
## Shared layout constants for the 1280x720 battle screen.

const TILE := 64.0
## Board top-left. 8x8 tiles of 64px end at y=560, well above the hand panel
## (y 608..720) so the card section never covers the play area.
const BOARD_ORIGIN := Vector2(80, 48)
const HUD_RECT := Rect2(648, 24, 608, 560)
const HAND_RECT := Rect2(24, 608, 1232, 112)
const CARD_SIZE := Vector2(150, 96)
const CARD_GAP := 10.0

## Colours (dark theme, matching the prototype's palette).
const COL_BOARD_LIGHT := Color("3d4b5c")
const COL_BOARD_DARK := Color("2b3644")
const COL_ABYSS := Color("0b0f14")
const COL_ABYSS_EDGE := Color("1d2733")
const COL_TELEGRAPH_ATTACK := Color(0.9, 0.25, 0.2, 0.4)
const COL_TELEGRAPH_MOVE := Color(0.95, 0.72, 0.2, 0.35)
const COL_TARGET := Color(0.3, 0.85, 0.95, 0.45)
const COL_PATH := Color(1, 1, 1, 0.12)
const COL_WHITE_PIECE := Color("e8e2d0")
const COL_BLACK_PIECE := Color("1a1f26")
const COL_WHITE_TEXT := Color("10141a")
const COL_BLACK_TEXT := Color("f2f2f2")
const COL_PANEL := Color(0.08, 0.1, 0.13, 0.92)
const COL_CARD := Color("24303e")
const COL_CARD_SELECTED := Color("3d6b8f")
const COL_FIRE := Color(0.95, 0.45, 0.1, 0.55)
## Opaque variants for the telegraph arrows and the legend swatches.
const COL_ARROW_ATTACK := Color(0.95, 0.3, 0.25, 0.9)
const COL_ARROW_MOVE := Color(0.98, 0.78, 0.25, 0.9)
const COL_FIRE_SOLID := Color(0.95, 0.45, 0.1, 0.85)
## Basic action highlights (Admin Settings feature): green = may walk there,
## red = may attack there, gold ring = the selected piece.
const COL_BASIC_MOVE := Color(0.3, 0.85, 0.4, 0.4)
const COL_BASIC_ATTACK := Color(0.95, 0.35, 0.3, 0.45)
const COL_SELECTED := Color(1.0, 0.85, 0.3, 0.95)

static func square_to_pos(sq: Vector2i) -> Vector2:
	return BOARD_ORIGIN + Vector2(sq.x * TILE, sq.y * TILE)

static func square_center(sq: Vector2i) -> Vector2:
	return square_to_pos(sq) + Vector2(TILE, TILE) * 0.5

## The board square under a global position, or Vector2i(-1, -1).
static func square_at(global_pos: Vector2) -> Vector2i:
	var local := (global_pos - BOARD_ORIGIN) / TILE
	var x := int(floor(local.x))
	var y := int(floor(local.y))
	if x < 0 or x >= Config.BOARD_SIZE or y < 0 or y >= Config.BOARD_SIZE:
		return Vector2i(-1, -1)
	return Vector2i(x, y)

## Geometry for a telegraph arrow from a piece centre to its target centre:
## {start, end, tip, head_left, head_right} in pixels, or {} when the two
## centres are too close to draw. Pure math so it can be unit-tested headless.
static func arrow_geometry(from: Vector2, to: Vector2) -> Dictionary:
	var delta := to - from
	if delta.length() < 2.0:
		return {}
	var dir := delta.normalized()
	var tip := to - dir * 8.0
	return {
		"start": from + dir * 26.0,
		"end": to - dir * 18.0,
		"tip": tip,
		"head_left": tip - dir.rotated(0.55) * 13.0,
		"head_right": tip - dir.rotated(-0.55) * 13.0,
	}
