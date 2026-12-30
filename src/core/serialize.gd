class_name Serialize
## JSON (de)serialization for the whole run (Section 8). Kept in one place so
## the data classes stay plain holders; Vector2i becomes [x, y].

static func vec2_out(v: Vector2i) -> Array:
	return [v.x, v.y]

static func vec2_in(data: Variant) -> Vector2i:
	return Vector2i(int(data[0]), int(data[1]))

static func buff_out(buff: Buff) -> Dictionary:
	return {"id": buff.id, "turns_left": buff.turns_left}

static func buff_in(data: Variant) -> Buff:
	return Buff.new(int(data["id"]), int(data["turns_left"]))

static func entity_out(entity: Entity) -> Dictionary:
	var out := {
		"id": entity.id, "side": entity.side, "kind": entity.kind,
		"square": vec2_out(entity.square), "hp": entity.hp, "max_hp": entity.max_hp,
		"summoned": entity.summoned,
	}
	out["buff"] = buff_out(entity.buff) if entity.buff != null else null
	return out

static func entity_in(data: Variant) -> Entity:
	var entity := Entity.new()
	entity.id = data["id"]
	entity.side = int(data["side"])
	entity.kind = int(data["kind"])
	entity.square = vec2_in(data["square"])
	entity.hp = int(data["hp"])
	entity.max_hp = int(data["max_hp"])
	entity.summoned = bool(data["summoned"])
	entity.buff = buff_in(data["buff"]) if data["buff"] != null else null
	return entity

static func intent_out(intent: Intent) -> Dictionary:
	var path: Array = []
	for sq in intent.path:
		path.append(vec2_out(sq))
	return {
		"id": intent.id, "piece_id": intent.piece_id,
		"from": vec2_out(intent.from_square), "target": vec2_out(intent.target_square),
		"kind": intent.kind, "path": path, "damage": intent.damage,
	}

static func intent_in(data: Variant) -> Intent:
	var intent := Intent.new()
	intent.id = data["id"]
	intent.piece_id = data["piece_id"]
	intent.from_square = vec2_in(data["from"])
	intent.target_square = vec2_in(data["target"])
	intent.kind = int(data["kind"])
	for sq in data["path"]:
		intent.path.append(vec2_in(sq))
	intent.damage = int(data["damage"])
	return intent

static func ally_action_out(action: AllyAction) -> Dictionary:
	return {
		"entity_id": action.entity_id, "from": vec2_out(action.from_square),
		"target": vec2_out(action.target_square), "damage": action.damage,
	}

static func ally_action_in(data: Variant) -> AllyAction:
	return AllyAction.new(data["entity_id"], vec2_in(data["from"]), vec2_in(data["target"]), int(data["damage"]))

static func bridge_out(bridge: Bridge) -> Dictionary:
	return {"square": vec2_out(bridge.square), "turns_left": bridge.turns_left}

static func bridge_in(data: Variant) -> Bridge:
	return Bridge.new(vec2_in(data["square"]), int(data["turns_left"]))

static func fire_tile_out(tile: FireTile) -> Dictionary:
	return {"square": vec2_out(tile.square), "turns_left": tile.turns_left}

static func fire_tile_in(data: Variant) -> FireTile:
	return FireTile.new(vec2_in(data["square"]), int(data["turns_left"]))

static func hit_out(hit: Hit) -> Dictionary:
	return {"entity_id": hit.entity_id, "damage": hit.damage, "hp_after": hit.hp_after, "source": hit.source}

static func hit_in(data: Variant) -> Hit:
	return Hit.new(data["entity_id"], int(data["damage"]), int(data["hp_after"]), int(data["source"]))

static func collision_out(collision: CollisionInfo) -> Dictionary:
	return {"blocker_id": collision.blocker_id, "stop": vec2_out(collision.stop)}

static func collision_in(data: Variant) -> CollisionInfo:
	return CollisionInfo.new(data["blocker_id"], vec2_in(data["stop"]))

static func resolution_event_out(event: ResolutionEvent) -> Dictionary:
	var hits: Array = []
	for hit in event.hits:
		hits.append(hit_out(hit))
	return {
		"intent_id": event.intent_id, "piece_id": event.piece_id, "outcome": event.outcome,
		"target": vec2_out(event.target), "hits": hits, "reason": event.reason,
		"collision": collision_out(event.collision) if event.collision != null else null,
	}

static func resolution_event_in(data: Variant) -> ResolutionEvent:
	var event := ResolutionEvent.new()
	event.intent_id = data["intent_id"]
	event.piece_id = data["piece_id"]
	event.outcome = int(data["outcome"])
	event.target = vec2_in(data["target"])
	for hit_data in data["hits"]:
		event.hits.append(hit_in(hit_data))
	event.reason = int(data["reason"])
	event.collision = collision_in(data["collision"]) if data["collision"] != null else null
	return event

static func rules_out(rules: RulesConfig) -> Dictionary:
	return rules.to_dict()

static func rules_in(data: Variant) -> RulesConfig:
	return RulesConfig.from_dict(data)

static func game_state_out(state: GameState) -> Dictionary:
	var entities: Array = []
	for entity in state.entities:
		entities.append(entity_out(entity))
	var intents: Array = []
	for intent in state.intents:
		intents.append(intent_out(intent))
	var ally_actions: Array = []
	for action in state.ally_actions:
		ally_actions.append(ally_action_out(action))
	var bridges: Array = []
	for bridge in state.bridges:
		bridges.append(bridge_out(bridge))
	var fire: Array = []
	for tile in state.fire:
		fire.append(fire_tile_out(tile))
	var events: Array = []
	for event in state.resolution_log:
		events.append(resolution_event_out(event))
	var board: Array = []
	for tile in state.board:
		board.append(tile)
	return {
		"seed": state.seed_value, "rng_state": state.rng_state, "turn": state.turn,
		"phase": state.phase, "board": board,
				"rules": rules_out(state.rules),
		"bridges": bridges, "fire": fire, "entities": entities,
		"intents": intents, "ally_actions": ally_actions,
		"authority": state.authority, "relics": state.relics, "upgraded": state.upgraded,
		"cards_played": state.cards_played,
		"draw_pile": state.draw_pile, "hand": state.hand, "discard_pile": state.discard_pile,
		"exhausted": state.exhausted, "deck_size": state.deck_size,
		"resolution_index": state.resolution_index, "resolution_log": events,
		"king_slain_by": state.king_slain_by, "log": state.log,
	}

static func game_state_in(data: Variant) -> GameState:
	var state := GameState.new()
	state.seed_value = int(data["seed"])
	state.rng_state = int(data["rng_state"])
	state.turn = int(data["turn"])
	state.phase = int(data["phase"])
	for tile in data["board"]:
		state.board.append(int(tile))
	for bridge_data in data["bridges"]:
		state.bridges.append(bridge_in(bridge_data))
	for fire_data in data["fire"]:
		state.fire.append(fire_tile_in(fire_data))
	for entity_data in data["entities"]:
		state.entities.append(entity_in(entity_data))
	for intent_data in data["intents"]:
		state.intents.append(intent_in(intent_data))
	for action_data in data["ally_actions"]:
		state.ally_actions.append(ally_action_in(action_data))
	state.authority = int(data["authority"])
	for relic in data["relics"]:
		state.relics.append(int(relic))
	for instance_id in data["upgraded"]:
		state.upgraded.append(instance_id)
	state.cards_played = int(data["cards_played"])
	state.rules = rules_in(data.get("rules", {}))
	for instance_id in data["draw_pile"]:
		state.draw_pile.append(instance_id)
	for instance_id in data["hand"]:
		state.hand.append(instance_id)
	for instance_id in data["discard_pile"]:
		state.discard_pile.append(instance_id)
	for instance_id in data["exhausted"]:
		state.exhausted.append(instance_id)
	state.deck_size = int(data["deck_size"])
	state.resolution_index = int(data["resolution_index"])
	for event_data in data["resolution_log"]:
		state.resolution_log.append(resolution_event_in(event_data))
	state.king_slain_by = data["king_slain_by"]
	for line in data["log"]:
		state.log.append(line)
	return state

static func map_node_out(node: MapNode) -> Dictionary:
	return {"id": node.id, "row": node.row, "column": node.column, "type": node.type}

static func map_node_in(data: Variant) -> MapNode:
	return MapNode.new(data["id"], int(data["row"]), int(data["column"]), int(data["type"]))

static func map_edge_out(edge: MapEdge) -> Dictionary:
	return {"from": edge.from_id, "to": edge.to_id}

static func map_edge_in(data: Variant) -> MapEdge:
	return MapEdge.new(data["from"], data["to"])

static func run_map_out(map: RunMap) -> Dictionary:
	var rows: Array = []
	for row in map.rows:
		var row_data: Array = []
		for node in row:
			row_data.append(map_node_out(node))
		rows.append(row_data)
	var edges: Array = []
	for edge in map.edges:
		edges.append(map_edge_out(edge))
	return {"rows": rows, "edges": edges}

static func run_map_in(data: Variant) -> RunMap:
	var map := RunMap.new()
	for row_data in data["rows"]:
		var row: Array[MapNode] = []
		for node_data in row_data:
			row.append(map_node_in(node_data))
		map.rows.append(row)
	for edge_data in data["edges"]:
		map.edges.append(map_edge_in(edge_data))
	return map

static func run_state_out(run: RunState) -> Dictionary:
	return {
		"seed": run.seed_value, "rng_state": run.rng_state,
		"deck": run.deck, "upgraded": run.upgraded, "relics": run.relics,
		"king_hp": run.king_hp, "map": run_map_out(run.map),
		"current_node_id": run.current_node_id, "visited": run.visited,
		"phase": run.phase, "reward": run.reward, "rest_action": run.rest_action,
		"treasure": run.treasure,
		"battle": game_state_out(run.battle) if run.battle != null else null,
		"rules": rules_out(run.rules),
		"battles_won": run.battles_won, "turns_played": run.turns_played,
		"defeat_cause": run.defeat_cause, "log": run.log,
	}

static func run_state_in(data: Variant) -> RunState:
	var run := RunState.new()
	run.seed_value = int(data["seed"])
	run.rng_state = int(data["rng_state"])
	for instance_id in data["deck"]:
		run.deck.append(instance_id)
	for instance_id in data["upgraded"]:
		run.upgraded.append(instance_id)
	for relic in data["relics"]:
		run.relics.append(int(relic))
	run.king_hp = int(data["king_hp"])
	run.map = run_map_in(data["map"])
	run.current_node_id = data["current_node_id"]
	for id in data["visited"]:
		run.visited.append(id)
	run.phase = int(data["phase"])
	for instance_id in data["reward"]:
		run.reward.append(instance_id)
	run.rest_action = int(data["rest_action"])
	run.treasure = data["treasure"]
	run.battle = game_state_in(data["battle"]) if data["battle"] != null else null
	run.rules = rules_in(data.get("rules", {}))
	run.battles_won = int(data["battles_won"])
	run.turns_played = int(data["turns_played"])
	run.defeat_cause = data["defeat_cause"]
	for line in data["log"]:
		run.log.append(line)
	return run

