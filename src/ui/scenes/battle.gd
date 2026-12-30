extends Node2D
## The battle screen: owns the GameState and drives the three-phase turn loop.
## Every state change goes through Actions.apply_action(); the views only read.

const RESOLVE_STEP_SECONDS := 0.45

var state: GameState
var selected_card := ""
## Basic action selection (Admin Settings feature): the chosen Black piece and
## where it may walk (green) or attack (red).
var basic_entity_id := ""
var basic_moves: Array[Vector2i] = []
var basic_attacks: Array[Vector2i] = []

# Dev autoplay (Section: dev tools). When on, the player side is driven by
# Autoplay.pick_action() with a short pause between moves.
var autoplay_on := false
var _autoplay_running := false
var _auto_button: Button

@onready var board: Node2D = $Board
@onready var preview: Node2D = $Preview
@onready var hand: Control = $Hand
@onready var hud: Control = $HUD
@onready var pile_overlay: Control = $PileOverlay
@onready var tutorial: Control = $Tutorial

func _ready() -> void:
	hand.card_clicked.connect(_on_card_clicked)
	hud.end_turn_pressed.connect(_on_end_turn)
	hud.pile_clicked.connect(_on_pile_clicked)
	# Inside a run the battle comes from the RunStore; standalone launches
	# (running battle.tscn directly) start the default encounter instead.
	if RunStore.run != null and RunStore.run.phase == Types.RunPhase.BATTLE and RunStore.run.battle != null:
		state = RunStore.run.battle
	else:
		state = Actions.apply_action(null, {
			"type": Types.ActionType.START_BATTLE,
			"encounter_id": Config.DEFAULT_ENCOUNTER_ID,
			"seed": Config.DEFAULT_SEED,
		})
	if not TutorialOverlay.has_seen_tutorial():
		tutorial.visible = true
	_make_auto_button()
	_make_menu_button()
	if state.phase == Types.Phase.RESOLUTION:
		# Resumed mid-resolution (the player left via Menu during the White turn).
		_step_resolution()
	elif state.phase == Types.Phase.BATTLE_WON or state.phase == Types.Phase.BATTLE_LOST:
		# Resumed on a finished battle: paint the result, then hand it back.
		_refresh()
		_after_resolution()
	else:
		# A fresh battle (INTENT) or one resumed mid-turn (CHAOS): advance the
		# phases when needed, then always paint the whole UI.
		_open_chaos()
		_refresh()

func _open_chaos() -> void:
	# Phase 1 + 2: lock the White intents, then draw cards and Authority.
	if state.phase == Types.Phase.INTENT:
		state = Actions.apply_action(state, {"type": Types.ActionType.LOCK_INTENTS})
		state = Actions.apply_action(state, {"type": Types.ActionType.BEGIN_CHAOS})
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var sq := UILayout.square_at(event.position)
		board.set_hover(sq)
		_update_preview(sq)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked := UILayout.square_at(event.position)
		if clicked.x >= 0:
			_on_tile_clicked(clicked)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		# Right-click cancels the card or basic-action selection.
		_clear_basic_selection()
		if selected_card != "":
			selected_card = ""
			preview.clear()
		_refresh()

## While a card is selected, hovering a legal target simulates playing it and
## resolving the whole turn, so the preview always equals the real outcome.
func _update_preview(sq: Vector2i) -> void:
	if selected_card == "" or state.phase != Types.Phase.CHAOS or sq.x < 0:
		preview.clear()
		return
	var card := CardDefs.card_by_id(selected_card)
	var legal := false
	for target in Cards.valid_targets(state, card, state.upgraded.has(selected_card)):
		if target == sq:
			legal = true
			break
	if not legal:
		preview.clear()
		return

	var probe := Cards.play_card(state, selected_card, sq)
	if probe == state:
		preview.clear()
		return
	probe = Turn.end_turn(probe)
	var guard := 0
	while probe.phase == Types.Phase.RESOLUTION and guard < 64:
		probe = Turn.resolve_next(probe)
		guard += 1
	preview.show_preview(_build_preview_report(state, probe))

## Compares the live state with the simulated final state: per-piece damage,
## deaths and the squares a collision shielded.
func _build_preview_report(live: GameState, final: GameState) -> Dictionary:
	var per_piece: Array = []
	for entity in live.entities:
		var survivor := Board.entity_by_id(final.entities, entity.id)
		var damage_taken := 0
		if survivor != null:
			damage_taken = entity.hp - survivor.hp
		else:
			damage_taken = entity.hp
		var final_square := survivor.square if survivor != null else Vector2i(-1, -1)
		per_piece.append({
			"entity_id": entity.id,
			"damage_taken": damage_taken,
			"dies": survivor == null,
			"final_square": final_square,
		})
	var shielded: Array[Vector2i] = []
	for event in final.resolution_log:
		if event.collision != null:
			for intent in live.intents:
				if intent.id == event.intent_id:
					var found := false
					for sq in intent.path:
						if found:
							shielded.append(sq)
						if sq == event.collision.stop:
							found = true
					break
	return {"per_piece": per_piece, "shielded": shielded}

func _on_card_clicked(instance_id: String) -> void:
	if state.phase != Types.Phase.CHAOS:
		return
	Sfx.play("click")
	selected_card = "" if selected_card == instance_id else instance_id
	if selected_card != "":
		_clear_basic_selection()
	_refresh()

func _on_tile_clicked(sq: Vector2i) -> void:
	if state.phase != Types.Phase.CHAOS:
		return
	# Card targeting takes priority over the basic actions.
	if selected_card != "":
		var next_state := Actions.apply_action(state, {"type": Types.ActionType.PLAY_CARD, "card_id": selected_card, "target": sq})
		if next_state != state:
			state = next_state
			selected_card = ""
			preview.clear()
		_refresh()
		return
	_handle_basic_click(sq)

## Basic actions: click one of your pieces to select it, then a green square to
## walk there or a red square to attack it (cost: rules.basic_action_cost).
func _handle_basic_click(sq: Vector2i) -> void:
	if basic_entity_id != "":
		if basic_moves.has(sq):
			state = Actions.apply_action(state, {"type": Types.ActionType.BASIC_MOVE, "entity_id": basic_entity_id, "target": sq})
			_clear_basic_selection()
			_refresh()
			return
		if basic_attacks.has(sq):
			state = Actions.apply_action(state, {"type": Types.ActionType.BASIC_ATTACK, "entity_id": basic_entity_id, "target": sq})
			_clear_basic_selection()
			_refresh()
			return
		var clicked := Board.entity_at(state.entities, sq)
		if clicked == null or clicked.id != basic_entity_id:
			# Clicking anywhere else closes the selection.
			_clear_basic_selection()
			_refresh()
			return
	# Select one of your pieces (King or allies) for a basic action.
	var entity := Board.entity_at(state.entities, sq)
	if entity != null and entity.side == Types.Side.BLACK \
			and BasicActions.is_enabled(state) and state.authority >= BasicActions.cost(state):
		Sfx.play("click")
		basic_entity_id = entity.id
		basic_moves = BasicActions.move_targets(state, entity.id)
		basic_attacks = BasicActions.attack_targets(state, entity.id)
	_refresh()

func _clear_basic_selection() -> void:
	basic_entity_id = ""
	basic_moves = _empty_squares()
	basic_attacks = _empty_squares()

func _empty_squares() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	return out

func _on_pile_clicked(which: String) -> void:
	if which == "draw":
		pile_overlay.open("Draw pile", state.draw_pile)
	else:
		pile_overlay.open("Discard pile", state.discard_pile)

func _on_end_turn() -> void:
	if state.phase != Types.Phase.CHAOS:
		return
	Sfx.play("click")
	selected_card = ""
	preview.clear()
	state = Actions.apply_action(state, {"type": Types.ActionType.END_TURN})
	_refresh()
	_step_resolution()

func _step_resolution() -> void:
	if state.phase != Types.Phase.RESOLUTION:
		_after_resolution()
		return
	await get_tree().create_timer(RESOLVE_STEP_SECONDS).timeout
	if not is_inside_tree():
		return
	state = Actions.apply_action(state, {"type": Types.ActionType.RESOLVE_NEXT})
	_refresh()
	if not state.resolution_log.is_empty():
		var last_event: ResolutionEvent = state.resolution_log[state.resolution_log.size() - 1]
		if not last_event.hits.is_empty():
			Sfx.play("hit")
	_step_resolution()

func _after_resolution() -> void:
	if state.phase == Types.Phase.BATTLE_WON or state.phase == Types.Phase.BATTLE_LOST:
		if RunStore.run != null and RunStore.run.phase == Types.RunPhase.BATTLE:
			# Hand the finished battle back to the run and move on.
			RunStore.set_run(Run.finish_battle(RunStore.run, state))
			await get_tree().create_timer(1.2).timeout
			if is_inside_tree():
				RunStore.navigate()
		return
	if state.phase == Types.Phase.INTENT:
		_open_chaos()

func _refresh() -> void:
	_sync_basic_selection()
	board.set_state(state)
	if selected_card != "":
		var card := CardDefs.card_by_id(selected_card)
		board.set_targets(Cards.valid_targets(state, card, state.upgraded.has(selected_card)))
	else:
		var empty: Array[Vector2i] = []
		board.set_targets(empty)
	hand.set_state(state, selected_card)
	hud.set_state(state)

## Keeps the basic-action selection consistent with the live state (recomputes
## the targets, drops the selection when the piece died or the turn moved on)
## and updates the HUD hint.
func _sync_basic_selection() -> void:
	if basic_entity_id != "":
		var entity := Board.entity_by_id(state.entities, basic_entity_id)
		if entity == null or entity.side != Types.Side.BLACK or state.phase != Types.Phase.CHAOS:
			_clear_basic_selection()
		else:
			basic_moves = BasicActions.move_targets(state, basic_entity_id)
			basic_attacks = BasicActions.attack_targets(state, basic_entity_id)
	board.set_basic_selection(basic_entity_id, basic_moves, basic_attacks)
	hud.set_hint(_basic_hint())

func _basic_hint() -> String:
	if state.phase != Types.Phase.CHAOS or not BasicActions.is_enabled(state):
		return ""
	if basic_entity_id != "":
		return "Green: move | Red: attack | Right-click to cancel"
	if state.authority < BasicActions.cost(state):
		return "Basic actions cost %d Authority" % BasicActions.cost(state)
	return "Click one of your pieces to move/attack it (cost %d Authority)" % BasicActions.cost(state)

# --- Dev autoplay -----------------------------------------------------------

func _make_auto_button() -> void:
	_auto_button = Button.new()
	_auto_button.text = "Auto: OFF"
	# Top-right of the HUD panel, under the Menu button.
	_auto_button.position = Vector2(1100, 80)
	_auto_button.size = Vector2(140, 36)
	_auto_button.pressed.connect(_toggle_autoplay)
	add_child(_auto_button)

func _toggle_autoplay() -> void:
	autoplay_on = not autoplay_on
	_auto_button.text = "Auto: ON" if autoplay_on else "Auto: OFF"
	Sfx.play("click")
	if autoplay_on and not _autoplay_running:
		_autoplay_loop()

## Drives the player side while Auto is on: plays a card or ends the turn, then
## lets the normal resolution stepping run. Dev tool, not an AI opponent.
func _autoplay_loop() -> void:
	_autoplay_running = true
	while autoplay_on and is_inside_tree() and state != null \
			and state.phase != Types.Phase.BATTLE_WON and state.phase != Types.Phase.BATTLE_LOST:
		await get_tree().create_timer(0.4).timeout
		if not autoplay_on or not is_inside_tree():
			break
		if state.phase != Types.Phase.CHAOS:
			continue
		var action := Autoplay.pick_action(state)
		if action.is_empty():
			continue
		var next_state := Actions.apply_action(state, action)
		if next_state == state:
			continue
		state = next_state
		selected_card = ""
		preview.clear()
		_refresh()
		if action["type"] == Types.ActionType.END_TURN:
			_step_resolution()
	_autoplay_running = false

func _make_menu_button() -> void:
	add_child(UIKit.make_menu_button(_go_to_menu, Vector2(1100, 36), Vector2(140, 36)))

## Leaves for the title screen, persisting the live battle so Continue
## resumes exactly here (even mid-resolution).
func _go_to_menu() -> void:
	Sfx.play("click")
	autoplay_on = false
	if RunStore.run != null and RunStore.run.phase == Types.RunPhase.BATTLE:
		RunStore.run.battle = state
		RunStore.set_run(RunStore.run)
	RunStore.go_to_menu()
