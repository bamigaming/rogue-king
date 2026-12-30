extends GutTest
## Save/load round-trip tests (port of tests/storage behaviour).

func test_save_and_load_round_trips_a_fresh_run() -> void:
	var run := Run.create_run(999)
	Storage.clear_run()
	assert_true(Storage.save_run(run))
	assert_true(Storage.has_save())
	var loaded := Storage.load_run()
	assert_true(loaded != null)
	assert_eq(loaded.seed_value, run.seed_value)
	assert_eq(loaded.rng_state, run.rng_state)
	assert_eq(loaded.deck, run.deck)
	assert_eq(loaded.king_hp, run.king_hp)
	assert_eq(loaded.phase, run.phase)
	assert_eq(loaded.map.rows.size(), run.map.rows.size())
	assert_eq(loaded.map.edges.size(), run.map.edges.size())
	Storage.clear_run()
	assert_false(Storage.has_save())

func test_save_and_load_round_trips_a_mid_battle_run() -> void:
	var run := Run.create_run(999)
	var first := Run.reachable_nodes(run)[0]
	var entered := Run.enter_node(run, first.id)
	# Advance the battle a little so there is real state to preserve.
	var battle := Actions.apply_action(entered.battle, {"type": Types.ActionType.LOCK_INTENTS})
	battle = Actions.apply_action(battle, {"type": Types.ActionType.BEGIN_CHAOS})
	entered.battle = battle

	Storage.clear_run()
	assert_true(Storage.save_run(entered))
	var loaded := Storage.load_run()
	assert_true(loaded != null)
	assert_eq(loaded.phase, Types.RunPhase.BATTLE)
	assert_true(loaded.battle != null)
	assert_eq(loaded.battle.phase, Types.Phase.CHAOS)
	assert_eq(loaded.battle.hand, battle.hand)
	assert_eq(loaded.battle.entities.size(), battle.entities.size())
	var live_king := Entities.player_king(loaded.battle.entities)
	assert_true(live_king != null)
	assert_eq(live_king.square, Vector2i(4, 7))
	# The loaded battle continues exactly where it was: the RNG state matches.
	assert_eq(loaded.battle.rng_state, battle.rng_state)
	Storage.clear_run()

func test_load_without_a_save_returns_null() -> void:
	Storage.clear_run()
	assert_null(Storage.load_run())

func test_corrupt_save_returns_null() -> void:
	Storage.clear_run()
	var file := FileAccess.open(Storage.SAVE_PATH, FileAccess.WRITE)
	file.store_string("{not valid json")
	file.close()
	assert_null(Storage.load_run())
	Storage.clear_run()

func test_wrong_version_save_is_discarded() -> void:
	Storage.clear_run()
	var file := FileAccess.open(Storage.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 999, "run": {}}))
	file.close()
	assert_null(Storage.load_run())
	Storage.clear_run()
