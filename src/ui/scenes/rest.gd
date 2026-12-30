extends Control
## The campfire: heal 1 HP, remove a card, or upgrade a card.

var run: RunState
var _card_list: ItemList
var _confirm_button: Button
var _pending_action: int = Types.RestAction.NONE

func _ready() -> void:
	run = RunStore.run
	if run == null or run.phase != Types.RunPhase.REST:
		RunStore.navigate()
		return

	var title := Label.new()
	title.text = "A campfire. The King rests."
	title.position = Vector2(460, 100)
	title.add_theme_font_size_override("font_size", 30)
	add_child(title)

	var heal := Button.new()
	heal.text = "Heal 1 HP (%d -> %d)" % [run.king_hp, mini(Config.KING_START_HP, run.king_hp + 1)]
	heal.position = Vector2(200, 200)
	heal.size = Vector2(260, 48)
	heal.pressed.connect(func() -> void:
		RunStore.set_run(Run.choose_rest(run, Types.RestAction.HEAL))
		RunStore.navigate())
	add_child(heal)

	var upgrade := Button.new()
	upgrade.text = "Upgrade a card"
	upgrade.position = Vector2(200, 260)
	upgrade.size = Vector2(260, 48)
	upgrade.pressed.connect(func() -> void: _pick_card(Types.RestAction.UPGRADE))
	add_child(upgrade)

	var remove := Button.new()
	remove.text = "Remove a card"
	remove.position = Vector2(200, 320)
	remove.size = Vector2(260, 48)
	remove.pressed.connect(func() -> void: _pick_card(Types.RestAction.REMOVE))
	add_child(remove)

	_card_list = ItemList.new()
	_card_list.position = Vector2(560, 180)
	_card_list.size = Vector2(420, 380)
	add_child(_card_list)

	var confirm := Button.new()
	confirm.text = "Confirm choice"
	confirm.position = Vector2(200, 400)
	confirm.size = Vector2(260, 44)
	confirm.visible = false
	confirm.pressed.connect(_confirm_pending)
	add_child(confirm)
	_confirm_button = confirm

	add_child(UIKit.make_menu_button(func() -> void: RunStore.go_to_menu()))

func _pick_card(action: int) -> void:
	_pending_action = action
	_confirm_button.visible = true
	_card_list.clear()
	for i in range(run.deck.size()):
		var instance_id: String = run.deck[i]
		var stats := CardDefs.card_stats(CardDefs.card_by_id(instance_id), run.upgraded.has(instance_id))
		_card_list.add_item("%s  (%d)%s" % [stats["name"], stats["cost"], "  +" if run.upgraded.has(instance_id) else ""])

func _confirm_pending() -> void:
	var selected := _card_list.get_selected_items()
	if selected.is_empty():
		return
	var instance_id: String = run.deck[selected[0]]
	var next_run := Run.choose_rest(run, _pending_action)
	if next_run.phase == Types.RunPhase.REST:
		next_run = Run.choose_rest_card(next_run, instance_id)
	RunStore.set_run(next_run)
	RunStore.navigate()
