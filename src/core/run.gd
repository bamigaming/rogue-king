class_name Run
## The roguelike run (Section 8): a branching map, battle rewards, rest sites,
## treasure chests and relics. Everything here is pure data so a run can be
## serialized for save/load.

static func create_run(seed_value: int, rules: RulesConfig = null) -> RunState:
	var rng := Rng.new(seed_value)
	# The map is generated from the same seeded stream, so a given seed always
	# produces the same map and the same later rewards (invariant 12).
	var run := RunState.new()
	run.seed_value = rng.seed_value
	run.rng_state = rng.state
	run.deck.assign(CardDefs.STARTER_DECK)
	run.map = MapGen.build_map(seed_value)
	if rules != null:
		run.rules = rules.clone()
	run.log.append("A new run begins.")
	return run

## Nodes the player may enter next: the first floor, or the edges from here.
static func reachable_nodes(run: RunState) -> Array[MapNode]:
	var out: Array[MapNode] = []
	if run.current_node_id == "":
		var first_row: Array[MapNode] = run.map.rows[0]
		for node in first_row:
			out.append(node)
		return out
	for edge in run.map.edges:
		if edge.from_id == run.current_node_id:
			var node := run.map.node_by_id(edge.to_id)
			if node != null:
				out.append(node)
	return out

static func enter_node(run: RunState, node_id: String) -> RunState:
	if run.phase != Types.RunPhase.MAP:
		_illegal("enter-node is only legal on the map, not phase %d" % run.phase)
		return run
	var node := run.map.node_by_id(node_id)
	if node == null:
		_illegal("Unknown map node: %s" % node_id)
		return run
	var reachable := false
	for candidate in reachable_nodes(run):
		if candidate.id == node_id:
			reachable = true
			break
	if not reachable:
		_illegal("%s is not reachable from here" % node_id)
		return run

	var next_run := run.clone()
	next_run.current_node_id = node_id
	next_run.visited.append(node_id)

	if node.type == Types.NodeType.REST:
		next_run.phase = Types.RunPhase.REST
		next_run.rest_action = Types.RestAction.NONE
		next_run.log.append("You reach a campfire.")
		return next_run

	if node.type == Types.NodeType.TREASURE:
		return _open_treasure(next_run)

	next_run.phase = Types.RunPhase.BATTLE
	next_run.battle = _create_battle_for_node(run, node)
	next_run.log.append("Battle: %s." % _node_kind_name(node.type))
	return next_run

static func _node_kind_name(type: int) -> String:
	match type:
		Types.NodeType.ELITE:
			return "elite"
		Types.NodeType.BOSS:
			return "boss"
	return "normal"

static func _create_battle_for_node(run: RunState, node: MapNode) -> GameState:
	var kind := _node_kind_name(node.type)
	var pick_rng := Rng.new(run.seed_value + node.row * 31 + node.column * 7)
	var encounter: Dictionary = pick_rng.pick_one(Encounters.encounters_of_kind(kind))
	return Battle.create_battle(encounter["id"], run.seed_value + node.row * 31 + node.column, {
		"deck": run.deck,
		"upgraded": run.upgraded,
		"king_hp": run.king_hp,
		"relics": run.relics,
		"rules": run.rules,
	})

static func _open_treasure(run: RunState) -> RunState:
	var rng := Rng.new(run.seed_value, run.rng_state)
	var available: Array[Dictionary] = []
	for relic in Relics.RELICS:
		if not run.relics.has(relic["id"]):
			available.append(relic)

	if not available.is_empty():
		var picked: Dictionary = rng.pick_one(available)
		run.rng_state = rng.state
		run.relics.append(picked["id"])
		run.phase = Types.RunPhase.TREASURE
		run.treasure = {"kind": "relic", "id": picked["id"]}
		run.log.append("Treasure: %s." % picked["name"])
		return run

	var card: Dictionary = rng.pick_one(CardDefs.CARD_DEFS)
	var instance_id := _next_instance_id(run.deck, card["id"])
	run.rng_state = rng.state
	run.deck.append(instance_id)
	run.phase = Types.RunPhase.TREASURE
	run.treasure = {"kind": "card", "id": instance_id}
	run.log.append("Treasure: %s." % card["name"])
	return run

static func leave_treasure(run: RunState) -> RunState:
	if run.phase != Types.RunPhase.TREASURE:
		_illegal("leave-treasure is only legal in a treasure room, not phase %d" % run.phase)
		return run
	var next_run := run.clone()
	next_run.phase = Types.RunPhase.MAP
	next_run.treasure = {"kind": ""}
	return next_run

## Called once the battle reaches battle-won or battle-lost.
static func finish_battle(run: RunState, battle: GameState) -> RunState:
	if run.phase != Types.RunPhase.BATTLE:
		_illegal("finish-battle is only legal during a battle, not phase %d" % run.phase)
		return run
	if battle.phase != Types.Phase.BATTLE_WON and battle.phase != Types.Phase.BATTLE_LOST:
		_illegal("finish-battle needs a finished battle")
		return run

	var king := Entities.player_king(battle.entities)
	var king_hp := king.hp if king != null else 0
	var node := run.map.node_by_id(run.current_node_id)
	var floor := (node.row if node != null else 0) + 1
	# Summary counters (Game Over / Victory screen).
	var turns_played := run.turns_played + battle.turn

	var next_run := run.clone()
	next_run.battle = battle
	next_run.turns_played = turns_played

	if battle.phase == Types.Phase.BATTLE_LOST:
		next_run.phase = Types.RunPhase.DEFEAT
		next_run.king_hp = 0
		next_run.defeat_cause = battle.king_slain_by if battle.king_slain_by != "" else "the White army"
		next_run.log.append("The Black King has fallen on Floor %d. The run ends." % floor)
		return next_run

	next_run.battles_won = run.battles_won + 1
	if Relics.has_relic(run.relics, Types.RelicId.IRON_CROWN):
		next_run.king_hp = mini(Config.KING_START_HP, king_hp + 1)
	else:
		next_run.king_hp = king_hp

	if node != null and node.type == Types.NodeType.BOSS:
		next_run.phase = Types.RunPhase.VICTORY
		next_run.log.append("The White King falls. The board is yours.")
		return next_run

	var rng := Rng.new(run.seed_value, run.rng_state)
	var card_ids: Array = []
	for card in CardDefs.CARD_DEFS:
		card_ids.append(card["id"])
	var shuffled: Array = rng.shuffle(card_ids)
	next_run.reward = []
	for i in range(3):
		next_run.reward.append(_next_instance_id(run.deck, shuffled[i]))
	next_run.rng_state = rng.state
	next_run.phase = Types.RunPhase.REWARD
	next_run.log.append("Victory. Choose a card.")
	return next_run

static func choose_reward(run: RunState, instance_id: String) -> RunState:
	if run.phase != Types.RunPhase.REWARD:
		_illegal("choose-reward is only legal after a battle, not phase %d" % run.phase)
		return run
	if instance_id != "" and not run.reward.has(instance_id):
		_illegal("%s is not one of the offered cards" % instance_id)
		return run

	var next_run := run.clone()
	next_run.phase = Types.RunPhase.MAP
	if instance_id != "":
		next_run.deck.append(instance_id)
		next_run.log.append("Added %s to the deck." % instance_id)
	else:
		next_run.log.append("Skipped the reward.")
	next_run.reward = []
	next_run.battle = null
	return next_run

static func choose_rest(run: RunState, action: int) -> RunState:
	if run.phase != Types.RunPhase.REST:
		_illegal("choose-rest is only legal at a campfire, not phase %d" % run.phase)
		return run

	var next_run := run.clone()
	if action == Types.RestAction.HEAL:
		next_run.phase = Types.RunPhase.MAP
		next_run.king_hp = mini(Config.KING_START_HP, run.king_hp + 1)
		next_run.rest_action = Types.RestAction.NONE
		next_run.log.append("The King rests and recovers 1 HP.")
		return next_run

	next_run.rest_action = action
	next_run.log.append("Choose a card to %s." % _rest_action_name(action))
	return next_run

static func choose_rest_card(run: RunState, instance_id: String) -> RunState:
	if run.phase != Types.RunPhase.REST or run.rest_action == Types.RestAction.NONE:
		_illegal("choose-rest-card needs a pending rest action")
		return run
	if not run.deck.has(instance_id):
		_illegal("%s is not in the deck" % instance_id)
		return run

	var next_run := run.clone()
	if run.rest_action == Types.RestAction.REMOVE:
		if run.deck.size() <= 1:
			_illegal("the deck cannot lose its last card")
			return run
		next_run.phase = Types.RunPhase.MAP
		next_run.deck.erase(instance_id)
		next_run.upgraded.erase(instance_id)
		next_run.rest_action = Types.RestAction.NONE
		next_run.log.append("Removed %s from the deck." % instance_id)
		return next_run

	if run.upgraded.has(instance_id):
		_illegal("%s is already upgraded" % instance_id)
		return run
	next_run.phase = Types.RunPhase.MAP
	next_run.upgraded.append(instance_id)
	next_run.rest_action = Types.RestAction.NONE
	next_run.log.append("Upgraded %s." % instance_id)
	return next_run

static func _rest_action_name(action: int) -> String:
	match action:
		Types.RestAction.REMOVE:
			return "remove"
		Types.RestAction.UPGRADE:
			return "upgrade"
	return "rest"

static func _next_instance_id(deck: Array[String], card_id: String) -> String:
	var index := 1
	while deck.has("%s#%d" % [card_id, index]):
		index += 1
	return "%s#%d" % [card_id, index]

static func _illegal(message: String) -> void:
	push_error("Run: %s" % message)

