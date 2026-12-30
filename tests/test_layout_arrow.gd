extends GutTest
## Tests for the telegraph arrow geometry (pure static math in UILayout).

func test_horizontal_arrow_points_forward() -> void:
	var g := UILayout.arrow_geometry(Vector2.ZERO, Vector2(64, 0))
	assert_eq(g["start"], Vector2(26, 0))
	assert_eq(g["end"], Vector2(46, 0))
	assert_eq(g["tip"], Vector2(56, 0))
	# The head spreads sideways from the tip, symmetric around the line.
	assert_almost_eq(g["head_left"].y, -6.8, 0.2)
	assert_almost_eq(g["head_right"].y, 6.8, 0.2)
	assert_almost_eq(g["head_left"].x, g["head_right"].x, 0.01)

func test_diagonal_arrow_keeps_offsets() -> void:
	var target := Vector2(90.5, 90.5)
	var g := UILayout.arrow_geometry(Vector2.ZERO, target)
	assert_almost_eq(g["start"].length(), 26.0, 0.1)
	assert_almost_eq((target - g["tip"]).length(), 8.0, 0.1)
	# start, end and tip stay on the source->target line.
	var dir := target.normalized()
	assert_almost_eq((g["end"] - g["start"]).normalized().dot(dir), 1.0, 0.01)

func test_too_short_arrow_returns_empty() -> void:
	assert_eq(UILayout.arrow_geometry(Vector2.ZERO, Vector2(1, 0)).size(), 0)
	assert_eq(UILayout.arrow_geometry(Vector2(5, 5), Vector2(5, 5)).size(), 0)