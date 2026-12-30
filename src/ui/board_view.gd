extends Node2D
## Draws the 8x8 board, the locked telegraphs, card targets and the pieces.
## Pure presentation: every value comes from the GameState handed in by the
## battle scene; clicking is reported through the tile_clicked signal.

signal tile_clicked(sq: Vector2i)

var state: GameState
## Valid squares for the currently selected card (highlighted in cyan).
var target_squares: Array[Vector2i] = []
## Basic action selection (Admin Settings feature): the chosen Black piece and
## where it may walk (green) or attack (red).
var selected_entity_id := ""
var basic_move_squares: Array[Vector2i] = []
var basic_attack_squares: Array[Vector2i] = []
## The square the mouse hovers, for target feedback.
var hover_square := Vector2i(-1, -1)

# Presentation-only animation bookkeeping, keyed by entity id. The logic state
# is never touched: pieces tween between their old and new logical squares,
# damaged pieces flash red and dead pieces fade out as ghosts.
var _visual_pos := {}    # id -> Vector2 pixel position while moving
var _flash := {}         # id -> float 0..1 hit-flash alpha
var _ghosts: Array = []  # [{pos, label, fill, text, alpha}] for dead pieces
var _last_squares := {}  # id -> Vector2i logical square last seen
var _last_hp := {}       # id -> int hp last seen
var _move_tweens := {}   # id -> Tween

const MOVE_TWEEN_SECONDS := 0.28
const FLASH_TWEEN_SECONDS := 0.4
const GHOST_TWEEN_SECONDS := 0.45

func _draw() -> void:
	if state == null:
		return
	for sq in Board.all_squares():
		var pos := UILayout.square_to_pos(sq)
		var rect := Rect2(pos, Vector2(UILayout.TILE, UILayout.TILE))
		if Board.is_abyss(state.board, sq):
			draw_rect(rect, UILayout.COL_ABYSS)
			draw_rect(rect, UILayout.COL_ABYSS_EDGE, false, 2.0)
		else:
			var light := (sq.x + sq.y) % 2 == 0
			draw_rect(rect, UILayout.COL_BOARD_LIGHT if light else UILayout.COL_BOARD_DARK)

	_draw_fire()
	_draw_telegraphs()
	_draw_targets()
	_draw_ghosts()
	_draw_pieces()
	_draw_legend()

func _draw_fire() -> void:
	for tile in state.fire:
		var pos := UILayout.square_to_pos(tile.square)
		draw_rect(Rect2(pos, Vector2(UILayout.TILE, UILayout.TILE)), UILayout.COL_FIRE)

func _draw_telegraphs() -> void:
	for intent in state.intents:
		var is_attack := intent.kind == Types.IntentKind.ATTACK
		var colour := UILayout.COL_TELEGRAPH_ATTACK if is_attack else UILayout.COL_TELEGRAPH_MOVE
		for sq in intent.path:
			var pos := UILayout.square_to_pos(sq)
			draw_rect(Rect2(pos, Vector2(UILayout.TILE, UILayout.TILE)), UILayout.COL_PATH)
		var target_pos := UILayout.square_to_pos(intent.target_square)
		draw_rect(Rect2(target_pos, Vector2(UILayout.TILE, UILayout.TILE)), colour)
		draw_rect(Rect2(target_pos, Vector2(UILayout.TILE, UILayout.TILE)), colour.lightened(0.3), false, 2.0)
		_draw_intent_arrow(intent, UILayout.COL_ARROW_ATTACK if is_attack else UILayout.COL_ARROW_MOVE)

## Arrow from the acting piece to its locked target (like the prototype).
func _draw_intent_arrow(intent: Intent, colour: Color) -> void:
	var geometry := UILayout.arrow_geometry(UILayout.square_center(intent.from_square), UILayout.square_center(intent.target_square))
	if geometry.is_empty():
		return
	draw_line(geometry["start"], geometry["end"], colour, 3.0)
	draw_colored_polygon(PackedVector2Array([geometry["tip"], geometry["head_left"], geometry["head_right"]]), colour)

## Compact legend under the board: what the special square colours and the
## telegraph colours mean.
func _draw_legend() -> void:
	var font := ThemeDB.fallback_font
	var board_bottom := UILayout.BOARD_ORIGIN.y + Config.BOARD_SIZE * UILayout.TILE
	var col1 := UILayout.BOARD_ORIGIN.x
	var col2 := col1 + 280.0
	_draw_legend_entry(font, col1, board_bottom + 18.0, UILayout.COL_ABYSS, UILayout.COL_ABYSS_EDGE, "Abyss: blocks sliders, pushed pieces drown")
	_draw_legend_entry(font, col2, board_bottom + 18.0, UILayout.COL_FIRE_SOLID, UILayout.COL_FIRE_SOLID, "Fire: 1 damage each turn")
	_draw_legend_entry(font, col1, board_bottom + 36.0, UILayout.COL_ARROW_ATTACK, UILayout.COL_ARROW_ATTACK, "Red: attack target")
	_draw_legend_entry(font, col2, board_bottom + 36.0, UILayout.COL_ARROW_MOVE, UILayout.COL_ARROW_MOVE, "Yellow: move target")

func _draw_legend_entry(font: Font, x: float, baseline: float, swatch: Color, border: Color, text: String) -> void:
	var rect := Rect2(x, baseline - 11.0, 12.0, 12.0)
	draw_rect(rect, swatch)
	draw_rect(rect, border, false, 1.0)
	draw_string(font, Vector2(x + 18.0, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.78, 0.81, 0.86))

func _draw_targets() -> void:
	for sq in target_squares:
		var pos := UILayout.square_to_pos(sq)
		draw_rect(Rect2(pos, Vector2(UILayout.TILE, UILayout.TILE)), UILayout.COL_TARGET)
		if sq == hover_square:
			draw_rect(Rect2(pos, Vector2(UILayout.TILE, UILayout.TILE)), UILayout.COL_TARGET.lightened(0.4), false, 3.0)
	for sq in basic_move_squares:
		var pos := UILayout.square_to_pos(sq)
		draw_rect(Rect2(pos, Vector2(UILayout.TILE, UILayout.TILE)), UILayout.COL_BASIC_MOVE)
		if sq == hover_square:
			draw_rect(Rect2(pos, Vector2(UILayout.TILE, UILayout.TILE)), UILayout.COL_BASIC_MOVE.lightened(0.4), false, 3.0)
	for sq in basic_attack_squares:
		var pos := UILayout.square_to_pos(sq)
		draw_rect(Rect2(pos, Vector2(UILayout.TILE, UILayout.TILE)), UILayout.COL_BASIC_ATTACK)
		if sq == hover_square:
			draw_rect(Rect2(pos, Vector2(UILayout.TILE, UILayout.TILE)), UILayout.COL_BASIC_ATTACK.lightened(0.4), false, 3.0)

func _draw_pieces() -> void:
	var font := ThemeDB.fallback_font
	for entity in state.entities:
		var center: Vector2 = _visual_pos.get(entity.id, UILayout.square_center(entity.square))
		var is_black_side := entity.side == Types.Side.BLACK
		var fill := UILayout.COL_BLACK_PIECE if is_black_side else UILayout.COL_WHITE_PIECE
		var text_colour := UILayout.COL_BLACK_TEXT if is_black_side else UILayout.COL_WHITE_TEXT
		draw_circle(center, 22.0, fill)
		draw_arc(center, 22.0, 0.0, TAU, 32, text_colour, 1.5)
		var label: String = Types.kind_name(entity.kind).left(1).to_upper()
		var text_size := 22
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
		draw_string(font, center + Vector2(-width * 0.5, 8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, text_colour)
		if entity.id == selected_entity_id:
			draw_arc(center, 27.0, 0.0, TAU, 32, UILayout.COL_SELECTED, 3.0)
		# HP pips for damaged pieces.
		var max_hp: int = Pieces.piece_def(entity.kind)["max_hp"]
		if entity.hp < max_hp:
			for i in range(entity.hp):
				draw_circle(center + Vector2(-8.0 + i * 8.0, 30.0), 2.5, Color(0.4, 1.0, 0.4))
		if entity.buff != null:
			draw_circle(center + Vector2(16, -16), 5.0, Color(0.9, 0.5, 0.9))
		var flash: float = _flash.get(entity.id, 0.0)
		if flash > 0.0:
			draw_circle(center, 22.0, Color(1.0, 0.25, 0.15, 0.55 * flash))

func set_state(next_state: GameState) -> void:
	if state != null and next_state != state:
		_animate_transition(state, next_state)
	state = next_state
	_record_state(next_state)
	queue_redraw()

func set_targets(squares: Array[Vector2i]) -> void:
	target_squares = squares
	queue_redraw()

## Shows/hides the basic action selection: the gold ring on the chosen piece
## plus its walk (green) and attack (red) squares.
func set_basic_selection(entity_id: String, moves: Array[Vector2i], attacks: Array[Vector2i]) -> void:
	selected_entity_id = entity_id
	basic_move_squares = moves
	basic_attack_squares = attacks
	queue_redraw()

func set_hover(sq: Vector2i) -> void:
	if sq != hover_square:
		hover_square = sq
		queue_redraw()

# --- Animation (presentation only) -----------------------------------------

func _record_state(next_state: GameState) -> void:
	if next_state == null:
		return
	for entity in next_state.entities:
		_last_squares[entity.id] = entity.square
		_last_hp[entity.id] = entity.hp

## Compares the previous and the new state and starts the matching tweens:
## movement for pieces that changed square, a flash for pieces that lost HP
## and a fading ghost for pieces that disappeared.
func _animate_transition(old_state: GameState, new_state: GameState) -> void:
	var seen := {}
	for entity in new_state.entities:
		seen[entity.id] = true
		var old_square: Vector2i = _last_squares.get(entity.id, entity.square)
		if old_square != entity.square:
			_start_move_tween(entity.id, UILayout.square_center(old_square), UILayout.square_center(entity.square))
		var old_hp: int = _last_hp.get(entity.id, entity.hp)
		if entity.hp < old_hp:
			_start_flash_tween(entity.id)
	for entity in old_state.entities:
		if seen.has(entity.id):
			continue
		var square: Vector2i = _last_squares.get(entity.id, entity.square)
		_spawn_ghost(entity, UILayout.square_center(square))
		_last_squares.erase(entity.id)
		_last_hp.erase(entity.id)

func _start_move_tween(id: String, from_pos: Vector2, to_pos: Vector2) -> void:
	var old_tween: Tween = _move_tweens.get(id)
	if old_tween != null and old_tween.is_valid():
		old_tween.kill()
	_visual_pos[id] = from_pos
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_method(_set_visual_pos.bind(id), from_pos, to_pos, MOVE_TWEEN_SECONDS)
	tween.finished.connect(_on_move_done.bind(id))
	_move_tweens[id] = tween

func _set_visual_pos(value: Vector2, id: String) -> void:
	_visual_pos[id] = value
	queue_redraw()

func _on_move_done(id: String) -> void:
	_visual_pos.erase(id)
	_move_tweens.erase(id)
	queue_redraw()

func _start_flash_tween(id: String) -> void:
	_flash[id] = 1.0
	var tween := create_tween()
	tween.tween_method(_set_flash.bind(id), 1.0, 0.0, FLASH_TWEEN_SECONDS)
	tween.finished.connect(_on_flash_done.bind(id))

func _set_flash(value: float, id: String) -> void:
	_flash[id] = value
	queue_redraw()

func _on_flash_done(id: String) -> void:
	_flash.erase(id)
	queue_redraw()

func _spawn_ghost(entity: Entity, pos: Vector2) -> void:
	var is_black_side := entity.side == Types.Side.BLACK
	var ghost := {
		"pos": pos,
		"label": Types.kind_name(entity.kind).left(1).to_upper(),
		"fill": UILayout.COL_BLACK_PIECE if is_black_side else UILayout.COL_WHITE_PIECE,
		"text": UILayout.COL_BLACK_TEXT if is_black_side else UILayout.COL_WHITE_TEXT,
		"alpha": 1.0,
	}
	_ghosts.append(ghost)
	var tween := create_tween()
	tween.tween_method(_set_ghost_alpha.bind(ghost), 1.0, 0.0, GHOST_TWEEN_SECONDS)
	tween.finished.connect(_on_ghost_done.bind(ghost))

func _set_ghost_alpha(value: float, ghost: Dictionary) -> void:
	ghost["alpha"] = value
	queue_redraw()

func _on_ghost_done(ghost: Dictionary) -> void:
	_ghosts.erase(ghost)
	queue_redraw()

func _draw_ghosts() -> void:
	var font := ThemeDB.fallback_font
	for ghost in _ghosts:
		var fill: Color = ghost["fill"]
		fill.a = 0.6 * ghost["alpha"]
		draw_circle(ghost["pos"], 22.0, fill)
		var text_colour: Color = ghost["text"]
		text_colour.a = ghost["alpha"]
		var label: String = ghost["label"]
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_string(font, ghost["pos"] + Vector2(-width * 0.5, 8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, text_colour)
