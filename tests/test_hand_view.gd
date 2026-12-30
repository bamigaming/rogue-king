extends GutTest
## Tests for the hand panel's scroll math (pure static function).

const HandViewScript := preload("res://src/ui/hand_view.gd")

func test_empty_hand_has_no_scroll() -> void:
	assert_eq(HandViewScript.clamp_scroll(100.0, 0, 1232.0), 0.0)

func test_fitting_hand_clamps_to_zero() -> void:
	assert_eq(HandViewScript.clamp_scroll(50.0, 5, 1232.0), 0.0)
	assert_eq(HandViewScript.clamp_scroll(-20.0, 5, 1232.0), 0.0)

func test_overflowing_hand_clamps_to_range() -> void:
	# 12 cards: content = 10 + 12*160 = 1930; max offset = 1930 - 1232 = 698.
	assert_eq(HandViewScript.clamp_scroll(1000.0, 12, 1232.0), 698.0)
	assert_eq(HandViewScript.clamp_scroll(-5.0, 12, 1232.0), 0.0)
	assert_eq(HandViewScript.clamp_scroll(300.0, 12, 1232.0), 300.0)

func test_exact_fit_has_no_scroll() -> void:
	# The largest hand that still fits the 1232px panel has no scroll range.
	var count := int((1232.0 - UILayout.CARD_GAP) / (UILayout.CARD_SIZE.x + UILayout.CARD_GAP))
	assert_eq(HandViewScript.clamp_scroll(10.0, count, 1232.0), 0.0)

func test_narrow_view_scrolls_sooner() -> void:
	# 3 cards on a 400px panel: content = 490, max offset = 90.
	assert_eq(HandViewScript.clamp_scroll(200.0, 3, 400.0), 90.0)


# --- Visible scrollbar -------------------------------------------------------

func test_scrollbar_hidden_when_everything_fits() -> void:
	assert_true(HandViewScript.scrollbar_geometry(0.0, 5, 1232.0, 112.0).is_empty())
	assert_true(HandViewScript.scrollbar_geometry(0.0, 0, 1232.0, 112.0).is_empty())


func test_scrollbar_geometry_when_overflowing() -> void:
	# 12 cards: content = 1930, max offset = 698.
	var geo := HandViewScript.scrollbar_geometry(0.0, 12, 1232.0, 112.0)
	assert_false(geo.is_empty())
	var track: Rect2 = geo["track"]
	var thumb: Rect2 = geo["thumb"]
	assert_almost_eq(track.position.y + track.size.y, 110.0, 0.01, "the track hugs the panel bottom")
	assert_true(thumb.size.x >= 40.0, "the thumb keeps a minimum width")
	assert_true(track.size.x - thumb.size.x > 0.0, "the thumb can travel along the track")
	assert_true(track.has_point(thumb.position), "the thumb starts on the track")


func test_scrollbar_thumb_travels_with_offset() -> void:
	var geo_start := HandViewScript.scrollbar_geometry(0.0, 12, 1232.0, 112.0)
	var max_offset: float = geo_start["max_offset"]
	var geo_end := HandViewScript.scrollbar_geometry(max_offset, 12, 1232.0, 112.0)
	var travel: float = geo_start["track"].size.x - geo_start["thumb"].size.x
	assert_almost_eq(geo_start["thumb"].position.x, geo_start["track"].position.x, 0.01)
	assert_almost_eq(geo_end["thumb"].position.x, geo_start["track"].position.x + travel, 0.01)


func test_thumb_drag_maps_pointer_to_offset() -> void:
	var geo := HandViewScript.scrollbar_geometry(0.0, 12, 1232.0, 112.0)
	var track: Rect2 = geo["track"]
	var thumb: Rect2 = geo["thumb"]
	var max_offset: float = geo["max_offset"]
	# Thumb's left edge at the track start -> offset 0.
	assert_eq(HandViewScript.offset_from_thumb_x(track.position.x, 0.0, 12, 1232.0, 112.0), 0.0)
	# Thumb's right edge at the track end -> the full max offset.
	var full_drag_x := track.position.x + track.size.x - thumb.size.x
	assert_almost_eq(HandViewScript.offset_from_thumb_x(full_drag_x, 0.0, 12, 1232.0, 112.0), max_offset, 0.01)
	# Halfway along the travel -> roughly half the max offset.
	var half_x := track.position.x + (track.size.x - thumb.size.x) * 0.5
	assert_almost_eq(HandViewScript.offset_from_thumb_x(half_x, 0.0, 12, 1232.0, 112.0), max_offset * 0.5, 1.0)


func test_page_step_covers_most_of_the_panel() -> void:
	assert_true(HandViewScript.page_step(1232.0) >= 700.0)
	assert_true(HandViewScript.page_step(200.0) >= HandViewScript.SCROLL_STEP)


# --- Auto-scroll on fresh cards ---------------------------------------------

func test_drawing_new_cards_jumps_to_the_end() -> void:
	var hand = HandViewScript.new()
	add_child_autofree(hand)
	hand.size = Vector2(1232, 112)
	var deck: Array = []
	for i in range(12):
		deck.append("c%d" % i)
	var small := TestHelpers.with_hand(TestHelpers.make_state([], [], deck.slice(0, 5)), deck.slice(0, 5))
	hand.set_state(small, "")
	assert_almost_eq(hand.scroll_offset, 0.0, 0.01, "5 cards fit, no scroll needed")
	var big := TestHelpers.with_hand(TestHelpers.make_state([], [], deck), deck)
	hand.set_state(big, "")
	var expected := HandViewScript.clamp_scroll(1e9, 12, 1232.0)
	assert_almost_eq(hand.scroll_offset, expected, 0.01, "fresh cards scroll into view")


func test_playing_a_card_keeps_the_scroll_position() -> void:
	var hand = HandViewScript.new()
	add_child_autofree(hand)
	hand.size = Vector2(1232, 112)
	var deck: Array = []
	for i in range(12):
		deck.append("c%d" % i)
	var full := TestHelpers.with_hand(TestHelpers.make_state([], [], deck), deck)
	hand.set_state(full, "")
	var at_end := HandViewScript.clamp_scroll(1e9, 12, 1232.0)
	assert_almost_eq(hand.scroll_offset, at_end, 0.01)
	var smaller := TestHelpers.with_hand(TestHelpers.make_state([], [], deck.slice(0, 11)), deck.slice(0, 11))
	hand.set_state(smaller, "")
	assert_almost_eq(hand.scroll_offset, HandViewScript.clamp_scroll(at_end, 11, 1232.0), 0.01,
		"a shrinking hand only clamps, it does not jump")