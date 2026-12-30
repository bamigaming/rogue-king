class_name Battle
## Builds a battle GameState from encounter data. This is the only place that
## turns content into a live board.

## options: deck (Array[String]), upgraded (Array[String]), king_hp (int),
## relics (Array[int]) — mirroring the TypeScript BattleOptions.
static func create_battle(encounter_id: String, seed_value: int, options: Dictionary = {}) -> GameState:
	var encounter := Encounters.encounter_by_id(encounter_id)

	var board := Board.create_board()
	for abyss_square in encounter["abyss"]:
		board = Board.with_tile(board, abyss_square, Types.TileKind.ABYSS)

	var king_hp: int = options.get("king_hp", Config.KING_START_HP)
	var relics: Array[int] = []
	for relic in options.get("relics", []):
		relics.append(relic)
	var upgraded: Array[String] = []
	for instance_id in options.get("upgraded", []):
		upgraded.append(instance_id)
	var deck: Array[String] = []
	for instance_id in options.get("deck", CardDefs.STARTER_DECK):
		deck.append(instance_id)
	var rules: RulesConfig = options["rules"].clone() if options.get("rules") is RulesConfig else RulesConfig.new()

	var entities: Array[Entity] = []
	var index := 0
	for placement in encounter["placements"]:
		var is_player_king: bool = placement["side"] == Types.Side.BLACK and placement["kind"] == Types.EntityKind.KING
		var entity_options := {"id": "%s-%s-%d" % [Types.side_name(placement["side"]), Types.kind_name(placement["kind"]), index]}
		if is_player_king:
			entity_options["hp"] = king_hp
		entities.append(Entities.create_entity(placement["kind"], placement["side"], placement["square"], entity_options))
		index += 1

	# Hollow Queen: begin the battle with a free Black Pawn next to the King.
	if Relics.has_relic(relics, Types.RelicId.HOLLOW_QUEEN):
		var king := Entities.player_king(entities)
		if king != null:
			var spot := _free_adjacent(board, entities, king.square)
			if spot.x >= 0:
				entities.append(Entities.create_entity(Types.EntityKind.PAWN, Types.Side.BLACK, spot, {"id": "relic-pawn", "summoned": true}))

	var rng := Rng.new(seed_value)
	var shuffled: Array = rng.shuffle(deck)

	var state := GameState.new()
	state.seed_value = rng.seed_value
	state.rng_state = rng.state
	state.turn = 1
	state.phase = Types.Phase.INTENT
	state.board = board
	state.entities = entities
	state.relics = relics
	state.upgraded = upgraded
	state.draw_pile.assign(shuffled)
	state.deck_size = deck.size()
	state.rules = rules
	state.log.append("Battle started: %s (seed %d)." % [encounter["name"], rng.seed_value])

	Invariants.assert_invariants(state)
	return state

## Returns the first free adjacent square, or Vector2i(-1, -1) when none.
static func _free_adjacent(board: Array[int], entities: Array[Entity], from: Vector2i) -> Vector2i:
	for step_dir in Board.KING_STEPS:
		var sq: Vector2i = from + step_dir
		if not Board.in_bounds(sq) or Board.is_abyss(board, sq) or Board.entity_at(entities, sq) != null:
			continue
		return sq
	return Vector2i(-1, -1)
