extends Control
## Admin Settings: the balance rules used while playtesting. Every change is
## applied live (persisted as the admin defaults and pushed into the running
## run and its battle) so tweaks can be tested without restarting anything.

var _discard_check: CheckBox
var _authority_spin: SpinBox
var _basic_check: CheckBox
var _cost_spin: SpinBox
var _status: Label

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color(0.07, 0.09, 0.12)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var title := Label.new()
	title.text = "Admin Settings (balance)"
	title.position = Vector2(340, 60)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	add_child(title)

	var intro := Label.new()
	intro.text = "Changes apply immediately to the current run and battle, and become the defaults for new runs."
	intro.position = Vector2(240, 112)
	intro.add_theme_font_size_override("font_size", 15)
	intro.add_theme_color_override("font_color", Color(0.75, 0.79, 0.85))
	add_child(intro)

	# 1. Discard leftover cards at end of turn.
	_discard_check = _make_check(Vector2(340, 180),
		"Discard leftover cards at end of turn",
		"On: the hand is emptied into the discard pile when the turn ends (classic deckbuilder cycling).\nOff: leftover cards stay in the hand (original rule).")
	_discard_check.toggled.connect(func(pressed: bool) -> void:
		_apply_rules(func(rules: RulesConfig) -> void: rules.discard_hand_at_end_turn = pressed))

	# 2. Authority per turn.
	_authority_spin = _make_spin(Vector2(340, 260), "Authority per turn", 1, 10,
		"Authority granted at the start of every turn (base value; the Black Banner relic still adds +1).")
	_authority_spin.value_changed.connect(func(value: float) -> void:
		_apply_rules(func(rules: RulesConfig) -> void: rules.authority_per_turn = int(value)))

	# 3. Basic actions on/off.
	_basic_check = _make_check(Vector2(340, 340),
		"Enable basic actions (move / attack)",
		"On: the King and your allies can use their chess move/attack for Authority during your turn.\nOff: only cards can act.")
	_basic_check.toggled.connect(func(pressed: bool) -> void:
		_apply_rules(func(rules: RulesConfig) -> void: rules.basic_actions_enabled = pressed))

	# 4. Basic action cost.
	_cost_spin = _make_spin(Vector2(340, 420), "Basic action cost (Authority)", 0, 5,
		"Authority paid per basic move or basic attack. 0 makes them free.")
	_cost_spin.value_changed.connect(func(value: float) -> void:
		_apply_rules(func(rules: RulesConfig) -> void: rules.basic_action_cost = int(value)))

	_status = Label.new()
	_status.position = Vector2(340, 500)
	_status.add_theme_font_size_override("font_size", 14)
	_status.add_theme_color_override("font_color", Color(0.5, 0.9, 0.5))
	add_child(_status)

	var back := Button.new()
	back.text = "Back to Menu"
	back.position = Vector2(340, 560)
	back.size = Vector2(200, 44)
	back.pressed.connect(func() -> void:
		Sfx.play("click")
		RunStore.go_to_menu())
	add_child(back)

	_load_current()

func _make_check(pos: Vector2, text: String, hint: String) -> CheckBox:
	var check := CheckBox.new()
	check.text = text
	check.position = pos
	check.add_theme_font_size_override("font_size", 18)
	add_child(check)
	_add_hint(pos + Vector2(28, 26), hint)
	return check

func _make_spin(pos: Vector2, text: String, minimum: int, maximum: int, hint: String) -> SpinBox:
	var label := Label.new()
	label.text = text
	label.position = pos + Vector2(0, -4)
	label.add_theme_font_size_override("font_size", 18)
	add_child(label)
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.step = 1
	spin.position = pos + Vector2(360, -10)
	spin.size = Vector2(90, 34)
	add_child(spin)
	_add_hint(pos + Vector2(28, 26), hint)
	return spin

func _add_hint(pos: Vector2, text: String) -> void:
	var hint := Label.new()
	hint.text = text
	hint.position = pos
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.6, 0.64, 0.7))
	add_child(hint)

## Reads the current admin rules into the controls.
func _load_current() -> void:
	var rules := Settings.admin_rules
	_discard_check.button_pressed = rules.discard_hand_at_end_turn
	_authority_spin.value = rules.authority_per_turn
	_basic_check.button_pressed = rules.basic_actions_enabled
	_cost_spin.value = rules.basic_action_cost

## Applies one field change through Settings.set_admin_rules (persist + push
## into the live run/battle) and reports what happened.
func _apply_rules(mutate: Callable) -> void:
	var rules := Settings.admin_rules.clone()
	mutate.call(rules)
	Settings.set_admin_rules(rules)
	if RunStore.run != null:
		_status.text = "Applied to the current run."
	else:
		_status.text = "Saved as the default for new runs."
