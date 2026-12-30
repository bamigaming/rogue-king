extends GutTest
## Run flow tests: map -> battle -> reward -> rest -> treasure -> boss.

func _create_run() -> RunState:
	return Run.create_run(424242)

func _autoplay_battle(battle: GameState, play_for_win: bool) -> GameState:
	# Drives the battle to a verdict. When play_for_win is true one White piece
	# is removed per turn (as if the player's cards had slain it), so the Black
	# King survives and the battle is won.
	var guard := 0
	while battle.phase != Types.Phase.BATTLE_WON and battle.phase != Types.Phase.BATTLE_LOST and guard < 400:
		guard += 1
		match battle.phase:
			Types.Phase.INTENT:
				battle = Actions.apply_action(battle, {"type": Types.ActionType.LOCK_INTENTS})
				battle = Actions.apply_action(battle, {"type": Types.ActionType.BEGIN_CHAOS})
			Types.Phase.CHAOS:
				if play_for_win:
					var whites := Entities.enemies_of(battle.entities, Types.Side.BLACK)
					if not whites.is_empty():
						var victim: Entity = whites[0]
						var result := Resolution.damage(battle.entities, victim.id, 99)
						battle.entities = result["entities"]
				battle = Actions.apply_action(battle, {"type": Types.ActionType.END_TURN})
			Types.Phase.RESOLUTION:
				battle = Actions.apply_action(battle, {"type": Types.ActionType.RESOLVE_NEXT})
			_:
				break
	return battle

func test_create_run_starts_on_the_map_with_the_starter_deck() -> void:
	var run := _create_run()
	assert_eq(run.phase, Types.RunPhase.MAP)
	assert_eq(run.deck.size(), 18)
	assert_eq(run.king_hp, Config.KING_START_HP)
	assert_eq(run.relics.size(), 0)
	assert_eq(run.map.rows.size(), Config.MAP_FLOORS + 1)
	assert_eq(run.current_node_id, "")

func test_enter_node_starts_a_battle() -> void:
	var run := _create_run()
	var first := Run.reachable_nodes(run)[0]
	var entered := Run.enter_node(run, first.id)
	assert_eq(entered.phase, Types.RunPhase.BATTLE)
	assert_true(entered.battle != null)
	assert_eq(entered.current_node_id, first.id)
	assert_true(entered.visited.has(first.id))

func test_enter_node_rejects_unreachable_nodes() -> void:
	var run := _create_run()
	var boss: MapNode = run.map.rows[Config.MAP_FLOORS][0]
	var rejected := Run.enter_node(run, boss.id)
	assert_eq(rejected, run, "the boss is not reachable from floor 1")

func test_won_battle_leads_to_a_reward() -> void:
	var run := _create_run()
	var first := Run.reachable_nodes(run)[0]
	var entered := Run.enter_node(run, first.id)
	var finished := _autoplay_battle(entered.battle, true)
	assert_eq(finished.phase, Types.Phase.BATTLE_WON, "removing the White pieces wins the battle")

	var done := Run.finish_battle(entered, finished)
	assert_eq(done.phase, Types.RunPhase.REWARD)
	assert_eq(done.reward.size(), 3)
	assert_eq(done.battles_won, 1)
	assert_true(done.king_hp > 0, "the King survives a won battle")

	var chosen := Run.choose_reward(done, done.reward[0])
	assert_eq(chosen.phase, Types.RunPhase.MAP)
	assert_eq(chosen.deck.size(), 19, "the chosen card joins the deck")
	assert_eq(chosen.battle, null)

func test_losing_the_battle_ends_the_run() -> void:
	var run := _create_run()
	var first := Run.reachable_nodes(run)[0]
	var entered := Run.enter_node(run, first.id)
	var finished := _autoplay_battle(entered.battle, false)
	if finished.phase != Types.Phase.BATTLE_LOST:
		pending("passive play did not lose this seed's battle")
		return
	var done := Run.finish_battle(entered, finished)
	assert_eq(done.phase, Types.RunPhase.DEFEAT)
	assert_eq(done.king_hp, 0)
	assert_true(done.defeat_cause != "")

## Walks the map upward, winning every battle, until the wanted node type or
## the boss is reached. Returns the run in its latest phase.
func _walk_until(run: RunState, wanted: int) -> RunState:
	var walk := run
	for step in range(Config.MAP_FLOORS + 1):
		if walk.phase == wanted:
			return walk
		var options := Run.reachable_nodes(walk)
		if options.is_empty():
			break
		var target: MapNode = options[0]
		for option in options:
			if option.type == wanted:
				target = option
				break
		walk = Run.enter_node(walk, target.id)
		if walk.phase == wanted:
			return walk
		if walk.phase == Types.RunPhase.BATTLE:
			var finished := _autoplay_battle(walk.battle, true)
			walk = Run.finish_battle(walk, finished)
			if walk.phase == Types.RunPhase.REWARD:
				walk = Run.choose_reward(walk, walk.reward[0])
		elif walk.phase == Types.RunPhase.REST:
			walk = Run.choose_rest(walk, Types.RestAction.HEAL)
		elif walk.phase == Types.RunPhase.TREASURE:
			walk = Run.leave_treasure(walk)
	return walk

func test_rest_site_heals_the_king() -> void:
	var walk := _walk_until(_create_run(), Types.RunPhase.REST)
	assert_eq(walk.phase, Types.RunPhase.REST, "a rest site was reached on the way up")
	var healed := Run.choose_rest(walk, Types.RestAction.HEAL)
	assert_eq(healed.phase, Types.RunPhase.MAP)
	assert_eq(healed.king_hp, mini(Config.KING_START_HP, walk.king_hp + 1))

func test_rest_site_can_upgrade_a_card() -> void:
	var walk := _walk_until(_create_run(), Types.RunPhase.REST)
	var upgraded := Run.choose_rest(walk, Types.RestAction.UPGRADE)
	assert_eq(upgraded.phase, Types.RunPhase.REST, "the upgrade waits for a card choice")
	var done := Run.choose_rest_card(upgraded, upgraded.deck[0])
	assert_eq(done.phase, Types.RunPhase.MAP)
	assert_eq(done.upgraded.size(), 1)

func test_treasure_grants_a_relic() -> void:
	var walk := _walk_until(_create_run(), Types.RunPhase.TREASURE)
	assert_eq(walk.phase, Types.RunPhase.TREASURE, "a treasure was reached on the way up")
	assert_eq(walk.relics.size(), 1, "the treasure held a relic")
	var left := Run.leave_treasure(walk)
	assert_eq(left.phase, Types.RunPhase.MAP)

func test_beating_the_boss_wins_the_run() -> void:
	var walk := _create_run()
	var reached_boss := false
	for step in range(Config.MAP_FLOORS + 1):
		var options := Run.reachable_nodes(walk)
		var target: MapNode = options[0]
		for option in options:
			if option.type == Types.NodeType.BOSS:
				target = option
				break
		walk = Run.enter_node(walk, target.id)
		if walk.phase == Types.RunPhase.BATTLE:
			var finished := _autoplay_battle(walk.battle, true)
			walk = Run.finish_battle(walk, finished)
			if walk.phase == Types.RunPhase.REWARD:
				walk = Run.choose_reward(walk, walk.reward[0])
			if walk.phase == Types.RunPhase.VICTORY:
				reached_boss = true
				break
		elif walk.phase == Types.RunPhase.REST:
			walk = Run.choose_rest(walk, Types.RestAction.HEAL)
		elif walk.phase == Types.RunPhase.TREASURE:
			walk = Run.leave_treasure(walk)
	assert_true(reached_boss, "beating every fight and the boss wins the run")
	assert_eq(walk.phase, Types.RunPhase.VICTORY)

func test_run_clone_is_deep() -> void:
	var run := _create_run()
	var copy := run.clone()
	copy.deck.append("scout#1")
	copy.king_hp = 1
	assert_eq(run.deck.size(), 18)
	assert_ne(run.king_hp, 1)


