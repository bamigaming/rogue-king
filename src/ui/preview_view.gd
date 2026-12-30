extends Node2D
## Resolution Preview overlay (Follow-up 2): draws what the locked Intents and
## ally actions will do — per-piece damage numbers, death skulls and the
## squares shielded by an interrupted charge. Pure presentation.

var _per_piece := {}
var _shielded: Array[Vector2i] = []
var _active := false

func _draw() -> void:
	if not _active:
		return
	var font := ThemeDB.fallback_font
	for sq in _shielded:
		var pos := UILayout.square_to_pos(sq)
		draw_rect(Rect2(pos, Vector2(UILayout.TILE, UILayout.TILE)), Color(0.5, 0.5, 0.6, 0.35))
		for i in range(3):
			var offset := float(i) * 16.0
			draw_line(pos + Vector2(offset, UILayout.TILE), pos + Vector2(0, offset), Color(1, 1, 1, 0.25), 2.0)
	for sq in _per_piece:
		var report: Dictionary = _per_piece[sq]
		var center := UILayout.square_center(sq)
		if report["dies"]:
			draw_string(font, center + Vector2(-8, -26), "†", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 0.25, 0.2))
		var damage: int = report["damage_taken"]
		if damage > 0:
			var text := "-%d" % damage
			draw_string(font, center + Vector2(-14, 46), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.4, 0.3))

## report: {"per_piece": Array[{entity_id, damage_taken, dies, final_square}], "shielded": Array[Vector2i]}
func show_preview(report: Dictionary) -> void:
	_per_piece = {}
	_shielded = []
	for entry in report.get("per_piece", []):
		if entry["final_square"] != Vector2i(-1, -1) and entry["final_square"] != null:
			_per_piece[entry["final_square"]] = entry
	for sq in report.get("shielded", []):
		_shielded.append(sq)
	_active = true
	queue_redraw()

func clear() -> void:
	if _active:
		_active = false
		_per_piece = {}
		_shielded = []
		queue_redraw()
