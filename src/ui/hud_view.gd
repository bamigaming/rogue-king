extends Control
## The right-hand panel: turn, phase, Authority, King HP, piles and the log,
## plus the End Turn button and the battle result overlay.

signal end_turn_pressed
signal pile_clicked(which: String)

var _labels := {}
var _log_label: Label
var _result_label: Label
var _end_button: Button
var _pile_buttons := {}

func _ready() -> void:
	position = UILayout.HUD_RECT.position
	size = UILayout.HUD_RECT.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Panel background so the stats read as one column (drawn behind the labels).
	var panel := ColorRect.new()
	panel.color = UILayout.COL_PANEL
	panel.position = Vector2.ZERO
	panel.size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)

	var title := _make_label("title", Vector2(16, 12), 22, Color(1, 1, 0.75))
	title.text = "Rogue King"

	_labels["turn"] = _make_label("turn", Vector2(16, 52), 16)
	_labels["phase"] = _make_label("phase", Vector2(16, 80), 16)
	_labels["authority"] = _make_label("authority", Vector2(16, 116), 18, Color(0.6, 0.9, 1))
	_labels["king"] = _make_label("king", Vector2(16, 150), 16, Color(1, 0.6, 0.6))

	# Pile buttons open the pile overlay.
	for config in [["draw", "Draw pile", Vector2(16, 184)], ["discard", "Discard pile", Vector2(120, 184)]]:
		var button := Button.new()
		button.text = config[1]
		button.flat = true
		button.position = config[2]
		button.add_theme_font_size_override("font_size", 14)
		var which: String = config[0]
		button.pressed.connect(func() -> void: pile_clicked.emit(which))
		add_child(button)
		_pile_buttons[which] = button

	_labels["intents"] = _make_label("intents", Vector2(16, 212), 14, Color(0.75, 0.78, 0.82))
	_labels["hint"] = _make_label("hint", Vector2(16, 538), 11, Color(0.65, 0.85, 0.65))

	_end_button = Button.new()
	_end_button.text = "End Turn"
	_end_button.position = Vector2(16, 248)
	_end_button.size = Vector2(160, 40)
	_end_button.pressed.connect(func() -> void: end_turn_pressed.emit())
	add_child(_end_button)

	var log_title := _make_label("log_title", Vector2(16, 306), 13, Color(0.6, 0.64, 0.7))
	log_title.text = "Battle log"
	# Thin separator between the controls and the log.
	var separator := ColorRect.new()
	separator.color = Color(1, 1, 1, 0.12)
	separator.position = Vector2(16, 300)
	separator.size = Vector2(size.x - 32, 1.0)
	separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(separator)
	_log_label = _make_label("log", Vector2(16, 328), 12, Color(0.8, 0.83, 0.87))
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.size = Vector2(size.x - 32, 200)

	_result_label = _make_label("result", Vector2(16, 120), 30, Color(1, 0.9, 0.3))
	_result_label.visible = false

func _make_label(id: String, pos: Vector2, font_size: int, colour := Color(0.92, 0.94, 0.97)) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	add_child(label)
	return label

func set_state(state: GameState) -> void:
	_labels["turn"].text = "Turn %d" % state.turn
	_labels["phase"].text = "Phase: %s" % Types.phase_name(state.phase)
	_labels["authority"].text = "Authority: %d" % state.authority
	var king := Entities.player_king(state.entities)
	_labels["king"].text = "Black King HP: %d" % (king.hp if king else 0)
	_pile_buttons["draw"].text = "Draw %d" % state.draw_pile.size()
	_pile_buttons["discard"].text = "Discard %d" % state.discard_pile.size()
	_labels["intents"].text = "Locked intents: %d | Allies: %d" % [state.intents.size(), state.ally_actions.size()]
	_end_button.disabled = state.phase != Types.Phase.CHAOS

	# The last few log lines, newest at the bottom.
	var lines := state.log
	var start := maxi(0, lines.size() - 9)
	var recent := []
	for i in range(start, lines.size()):
		recent.append(lines[i])
	_log_label.text = "\n".join(recent)

	match state.phase:
		Types.Phase.BATTLE_WON:
			_show_result("Victory!", "The White army is destroyed.")
		Types.Phase.BATTLE_LOST:
			_show_result("Defeat", "The Black King was slain by %s." % state.king_slain_by)
		_:
			_result_label.visible = false

func set_hint(text: String) -> void:
	_labels["hint"].text = text

func _show_result(title: String, detail: String) -> void:
	_result_label.text = "%s\n%s" % [title, detail]
	_result_label.visible = true
