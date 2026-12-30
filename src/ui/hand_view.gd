extends Control
## Draws the hand as clickable card panels along the bottom of the screen.
## When the hand is wider than the panel it scrolls: mouse wheel, or dragging
## with the left button / a finger. Cards are clipped to the panel and the
## card under the cursor is highlighted.

signal card_clicked(instance_id: String)

const SCROLL_STEP := 120.0
const DRAG_THRESHOLD := 12.0
const TRACK_HEIGHT := 6.0
const TRACK_MARGIN := 2.0
const CHEVRON_ZONE := 30.0
const MIN_THUMB_WIDTH := 40.0

var state: GameState
var selected_card := ""
## Pixels the card row is shifted left by (0 = leftmost card fully visible).
var scroll_offset := 0.0
var hover_index := -1
var _press_position := Vector2.ZERO
var _press_index := -1
var _dragging := false
## Scrollbar thumb drag state and the hand size seen by the last set_state
## (used to detect freshly drawn cards).
var _thumb_dragging := false
var _thumb_grab_dx := 0.0
var _last_hand_size := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true

## Clamps a scroll offset so the row stays within [0, content - view].
## Static and pure so it can be unit-tested headless.
static func clamp_scroll(offset: float, card_count: int, view_width: float) -> float:
	return clampf(offset, 0.0, maxf(0.0, content_width(card_count) - view_width))

## Total width of the card row for card_count cards (leading gap + cards).
static func content_width(card_count: int) -> float:
	return UILayout.CARD_GAP + card_count * (UILayout.CARD_SIZE.x + UILayout.CARD_GAP)

## How far one click on the scrollbar track scrolls (most of a panel width).
static func page_step(view_width: float) -> float:
	return maxf(SCROLL_STEP, view_width * 0.6)

## Scrollbar geometry in panel-local coordinates, or {} when every card fits.
## {track: Rect2, thumb: Rect2, max_offset: float} — the thumb sits at the
## position matching `offset`. Static and pure so it can be unit-tested.
static func scrollbar_geometry(offset: float, card_count: int, view_width: float, panel_height: float) -> Dictionary:
	var max_offset := maxf(0.0, content_width(card_count) - view_width)
	if max_offset <= 0.0 or card_count <= 0:
		return {}
	var track := Rect2(
		CHEVRON_ZONE, panel_height - TRACK_MARGIN - TRACK_HEIGHT,
		view_width - CHEVRON_ZONE * 2.0, TRACK_HEIGHT)
	var visible_ratio := clampf(view_width / content_width(card_count), 0.0, 1.0)
	var thumb_width := maxf(MIN_THUMB_WIDTH, track.size.x * visible_ratio)
	var travel := track.size.x - thumb_width
	var progress := 0.0 if max_offset <= 0.0 else clampf(offset / max_offset, 0.0, 1.0)
	var thumb := Rect2(track.position.x + progress * travel, track.position.y, thumb_width, TRACK_HEIGHT)
	return {"track": track, "thumb": thumb, "max_offset": max_offset}

## Maps a thumb drag (pointer x in panel coords, grab_dx = the pointer offset
## inside the thumb when the grab started) back to a scroll offset.
static func offset_from_thumb_x(pointer_x: float, grab_dx: float, card_count: int, view_width: float, panel_height: float) -> float:
	var geo := scrollbar_geometry(0.0, card_count, view_width, panel_height)
	if geo.is_empty():
		return 0.0
	var track: Rect2 = geo["track"]
	var thumb: Rect2 = geo["thumb"]
	var travel := track.size.x - thumb.size.x
	if travel <= 0.0:
		return 0.0
	var progress := (pointer_x - grab_dx - track.position.x) / travel
	return clamp_scroll(progress * geo["max_offset"], card_count, view_width)

func _card_x(index: int) -> float:
	return UILayout.CARD_GAP + index * (UILayout.CARD_SIZE.x + UILayout.CARD_GAP) - scroll_offset

func _draw() -> void:
	if state == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), UILayout.COL_PANEL)
	var font := ThemeDB.fallback_font
	for i in range(state.hand.size()):
		var x := _card_x(i)
		if x > size.x or x + UILayout.CARD_SIZE.x < 0.0:
			continue
		var instance_id: String = state.hand[i]
		var card := CardDefs.card_by_id(instance_id)
		var stats := CardDefs.card_stats(card, state.upgraded.has(instance_id))
		var pos := Vector2(x, 8)
		var rect := Rect2(pos, UILayout.CARD_SIZE)
		var selected := instance_id == selected_card
		var hovered := i == hover_index
		var fill := UILayout.COL_CARD
		if selected:
			fill = UILayout.COL_CARD_SELECTED
		elif hovered:
			fill = UILayout.COL_CARD.lightened(0.15)
		draw_rect(rect, fill)
		var border := Color(1, 1, 1, 0.6) if selected else Color(0, 0, 0, 0.4)
		if hovered and not selected:
			border = Color(1, 1, 1, 0.45)
		draw_rect(rect, border, false, 2.0)
		# Name + cost: wraps to at most 2 lines (draw_string would only clip).
		var name_text := "%s  (%d)" % [stats["name"], stats["cost"]]
		var inner_width := UILayout.CARD_SIZE.x - 16.0
		var name_size := font.get_multiline_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, inner_width, 13, 2)
		draw_multiline_string(font, pos + Vector2(10, 22), name_text, HORIZONTAL_ALIGNMENT_LEFT, inner_width, 13, 2, Color(1, 1, 0.6))
		# Description: starts under the name, wraps to at most 3 lines (2 when
		# the name itself wrapped, so the group label is never covered).
		var desc_y := 22.0 + name_size.y + 2.0
		if desc_y < 50.0:
			desc_y = 50.0
		var desc_lines := 3 if desc_y <= 50.0 else 2
		draw_multiline_string(font, pos + Vector2(10, desc_y), str(stats["description"]), HORIZONTAL_ALIGNMENT_LEFT, inner_width, 10, desc_lines, Color(0.85, 0.88, 0.92))
		draw_string(font, pos + Vector2(10, 90), _group_label(card), HORIZONTAL_ALIGNMENT_LEFT, inner_width, 9, Color(0.55, 0.6, 0.66))
	_draw_scroll_hints(font)
	_draw_scrollbar()

## Little chevrons at the panel edges while there is more to see on that side.
func _draw_scroll_hints(font: Font) -> void:
	if state == null or state.hand.is_empty():
		return
	var max_offset := clamp_scroll(scroll_offset, state.hand.size(), size.x)
	if max_offset <= 0.0:
		return
	if scroll_offset > 0.0:
		draw_string(font, Vector2(4, size.y * 0.5 + 8), "<", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.7))
	if scroll_offset < max_offset:
		draw_string(font, Vector2(size.x - 20, size.y * 0.5 + 8), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.7))

## The visible scrollbar along the bottom edge while the row overflows: a track
## you can click (pages toward the click) and a thumb you can drag.
func _draw_scrollbar() -> void:
	if state == null or state.hand.is_empty():
		return
	var geo := scrollbar_geometry(scroll_offset, state.hand.size(), size.x, size.y)
	if geo.is_empty():
		return
	draw_rect(geo["track"], Color(1, 1, 1, 0.14))
	draw_rect(geo["thumb"], Color(1, 1, 1, 0.55 if _thumb_dragging else 0.32))

func _group_label(card: Dictionary) -> String:
	match card["group"]:
		"movement":
			return "movement"
		"summon":
			return "summon"
		"space":
			return "space"
	return ""

## The hand index under a local position, or -1 (gaps and empty space miss).
func _index_at(pos: Vector2) -> int:
	if state == null:
		return -1
	if pos.y < 8.0 or pos.y > 8.0 + UILayout.CARD_SIZE.y:
		return -1
	var local_x := pos.x + scroll_offset - UILayout.CARD_GAP
	var step := UILayout.CARD_SIZE.x + UILayout.CARD_GAP
	var index := int(floor(local_x / step))
	if index < 0 or index >= state.hand.size():
		return -1
	if local_x - index * step > UILayout.CARD_SIZE.x:
		return -1
	return index

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_scroll_by(-SCROLL_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_scroll_by(SCROLL_STEP)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press_position = event.position
				_press_index = _index_at(event.position)
				_dragging = false
				_thumb_dragging = false
				if _try_begin_scrollbar_drag(event.position):
					_press_index = -1
			else:
				_thumb_dragging = false
				if not _dragging and _press_index >= 0:
					card_clicked.emit(state.hand[_press_index])
					_press_index = -1
	elif event is InputEventMouseMotion:
		if _thumb_dragging:
			# The scrollbar thumb follows the pointer precisely.
			scroll_offset = offset_from_thumb_x(event.position.x, _thumb_grab_dx, state.hand.size(), size.x, size.y)
			queue_redraw()
		elif event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			# Dragging scrolls the row; a press that never drags stays a click.
			if not _dragging and absf(event.position.x - _press_position.x) > DRAG_THRESHOLD:
				_dragging = true
			if _dragging:
				_scroll_by(-event.relative.x)
		else:
			var new_hover := _index_at(event.position)
			if new_hover != hover_index:
				hover_index = new_hover
				queue_redraw()

## Starts a scrollbar thumb drag when the press lands on the thumb, or pages
## toward the press when it lands on the empty track. Returns true when the
## press was consumed by the scrollbar (a card press is then ignored).
func _try_begin_scrollbar_drag(pos: Vector2) -> bool:
	if state == null or state.hand.is_empty():
		return false
	var geo := scrollbar_geometry(scroll_offset, state.hand.size(), size.x, size.y)
	if geo.is_empty():
		return false
	var thumb: Rect2 = geo["thumb"]
	var track: Rect2 = geo["track"]
	if thumb.has_point(pos):
		_thumb_dragging = true
		_thumb_grab_dx = pos.x - thumb.position.x
		return true
	if track.has_point(pos):
		# Click on the empty track: scroll one page toward the click.
		var direction := 1.0 if pos.x > thumb.position.x else -1.0
		_scroll_by(direction * page_step(size.x))
		return true
	return false

func _scroll_by(delta: float) -> void:
	var next := clamp_scroll(scroll_offset + delta, state.hand.size(), size.x)
	if next != scroll_offset:
		scroll_offset = next
		queue_redraw()

func set_state(next_state: GameState, selected: String) -> void:
	var previous_count := _last_hand_size
	state = next_state
	selected_card = selected
	var count := 0 if state == null else state.hand.size()
	_last_hand_size = count
	if count > previous_count:
		# Fresh cards were drawn: jump to the end of the row so the new cards
		# are visible immediately.
		scroll_offset = clamp_scroll(1e9, count, size.x)
	else:
		# The hand may have shrunk: keep the offset inside the new range.
		scroll_offset = clamp_scroll(scroll_offset, count, size.x)
	hover_index = -1
	queue_redraw()
