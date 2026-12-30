class_name Resolution
## Phase 3: resolving one locked Intent (Section 3, Phase 3 and Section 10).
##
## The target square never moves (invariant 8). An Intent is cancelled when its
## actor died or was displaced, or when the line it needs is now blocked.
##
## Charge Collision (Follow-up 2, Task 1): a slider (Rook/Bishop/Queen) charging
## along its locked path is interrupted by the first Entity standing on the path
## before the final square. The charge stops on the last free square before the
## Blocker, the Blocker takes the attack damage once, and the slider takes
## COLLISION_RECOIL_DAMAGE once. Squares behind the Blocker are safe. A Blocker
## on the final square is simply the target: damage, no recoil. A Pact of Wind
## slider is never interrupted: everything on its path is hit, no recoil.

## Returns {"state": GameState, "event": ResolutionEvent}.
static func resolve_intent(state: GameState, intent: Intent) -> Dictionary:
	var actor := Board.entity_by_id(state.entities, intent.piece_id)
	if actor == null:
		return _cancelled(state, intent, Types.CancelReason.ACTOR_DEAD)
	if actor.square != intent.from_square:
		return _cancelled(state, intent, Types.CancelReason.ACTOR_DISPLACED)
	if intent.kind == Types.IntentKind.ATTACK:
		return _resolve_attack(state, actor, intent)
	return _walk(state, actor, intent)

static func _resolve_attack(state: GameState, actor: Entity, intent: Intent) -> Dictionary:
	var charges: bool = Pieces.piece_def(actor.kind)["charge_collision"] and intent.path.size() > 1
	var pact := Buffs.has_buff(actor, Types.BuffId.PACT_OF_WIND)

	# Pact of Wind sliders plough through: everything on the path is hit once,
	# nothing interrupts the charge and there is no recoil.
	if charges and pact:
		return _charge_through(state, actor, intent)

	if charges:
		var block := _find_blocker(state, actor, intent)
		if block["kind"] == "abyss":
			# Existing rule: the slider stops before the Abyss, the attack on the
			# final square is cancelled, and there is no recoil.
			return _cancelled(state, intent, Types.CancelReason.PATH_BLOCKED)
		if block["kind"] == "blocker":
			return _collide(state, actor, intent, block["entity"], block["square"])
		return _strike(state, actor, intent)

	if _is_path_blocked(state, actor, intent):
		return _cancelled(state, intent, Types.CancelReason.PATH_BLOCKED)
	return _strike(state, actor, intent)

## Block kinds: "clear", "abyss", or "blocker" (with "entity" and "square").
static func _find_blocker(state: GameState, actor: Entity, intent: Intent) -> Dictionary:
	var flies := Chess.can_cross_abyss(actor)
	var last_index := intent.path.size() - 2
	for i in range(0, last_index + 1):
		var sq: Vector2i = intent.path[i]
		if Board.is_abyss(state.board, sq) and not flies:
			return {"kind": "abyss"}
		var occupant := Board.entity_at(state.entities, sq)
		if occupant != null and occupant.id != actor.id:
			return {"kind": "blocker", "entity": occupant, "square": sq}
	return {"kind": "clear"}

## A strike needs a clear line. The target square itself is excluded: it is
## normally occupied, which is the whole point of the attack. Only used by
## pieces without the charge flag (Knights, Pawns, Kings, mercenaries).
static func _is_path_blocked(state: GameState, actor: Entity, intent: Intent) -> bool:
	return _find_blocker(state, actor, intent)["kind"] != "clear"

## Every entity on the target square takes damage, friend or foe (Section 10).
static func _strike(state: GameState, actor: Entity, intent: Intent) -> Dictionary:
	var target := Board.entity_at(state.entities, intent.target_square)
	if target == null:
		return {"state": state, "event": _event(intent, actor.id, Types.ResolutionOutcome.STRUCK, intent.target_square, [], null)}

	var dealt := _deal_attack_damage(state, target, intent.damage, actor)
	return {"state": dealt["state"], "event": _event(intent, actor.id, Types.ResolutionOutcome.STRUCK, intent.target_square, dealt["hits"], null)}

## The charge ploughs through every piece on its path (Pact of Wind).
static func _charge_through(state: GameState, actor: Entity, intent: Intent) -> Dictionary:
	var hits: Array[Hit] = []
	var damaged := {}
	var entities := state.entities
	var king_slain_by: Variant = state.king_slain_by

	for sq in intent.path:
		var victim := Board.entity_at(entities, sq)
		if victim == null or victim.id == actor.id or damaged.has(victim.id):
			continue
		damaged[victim.id] = true
		var probe := state.clone()
		probe.entities = entities
		var dealt := _deal_attack_damage(probe, victim, intent.damage, actor)
		entities = dealt["state"].entities
		king_slain_by = dealt["state"].king_slain_by
		for hit in dealt["hits"]:
			hits.append(hit)

	var next_state := state.clone()
	next_state.entities = entities
	next_state.king_slain_by = king_slain_by
	return {"state": next_state, "event": _event(intent, actor.id, Types.ResolutionOutcome.STRUCK, intent.target_square, hits, null)}

## The charge is interrupted: the slider stops on the last free square before
## the Blocker (it does not move at all when the Blocker is on s1), the Blocker
## takes the attack damage once and the slider takes collision recoil once.
## Squares behind the Blocker are not hit by this Intent.
static func _collide(state: GameState, actor: Entity, intent: Intent, blocker: Entity, blocker_square: Vector2i) -> Dictionary:
	var index := -1
	for i in range(intent.path.size()):
		if intent.path[i] == blocker_square:
			index = i
			break
	var stop: Vector2i = intent.path[index - 1] if index > 0 else actor.square

	# The slider stops on the last free square before the Blocker.
	var entities: Array[Entity] = []
	for entity in state.entities:
		if entity.id == actor.id:
			var moved := entity.clone()
			moved.square = stop
			entities.append(moved)
		else:
			entities.append(entity)

	var probe := state.clone()
	probe.entities = entities
	var blocker_hit := _deal_attack_damage(probe, blocker, intent.damage, actor)
	entities = blocker_hit["state"].entities
	var hits: Array[Hit] = []
	for hit in blocker_hit["hits"]:
		hits.append(hit)

	# Collision recoil: source type COLLISION, never triggers reflect Relics.
	var recoil := damage(entities, actor.id, Config.COLLISION_RECOIL_DAMAGE, Types.DamageSource.COLLISION)
	entities = recoil["entities"]
	hits.append(recoil["hit"])

	var collision := CollisionInfo.new()
	collision.blocker_id = blocker.id
	collision.stop = stop
	var next_state := state.clone()
	next_state.entities = entities
	next_state.king_slain_by = blocker_hit["state"].king_slain_by
	return {"state": next_state, "event": _event(intent, actor.id, Types.ResolutionOutcome.STRUCK, blocker_square, hits, collision)}

## A single direct attack outside the intent resolution — used by the basic
## actions. Same damage, King-slain marking and Thorn Mail reflect as a
## resolved attack Intent.
static func direct_attack(state: GameState, attacker: Entity, victim: Entity) -> Dictionary:
	return _deal_attack_damage(state, victim, Config.BASE_DAMAGE, attacker)

## Applies attack damage to a victim and handles the two attack-only side
## effects: marking what killed the King, and Thorn Mail's reflect when the
## victim is the King. Collision recoil bypasses this helper entirely.
static func _deal_attack_damage(state: GameState, victim: Entity, amount: int, attacker: Entity) -> Dictionary:
	var damaged := damage(state.entities, victim.id, amount, Types.DamageSource.ATTACK)
	var entities: Array[Entity] = damaged["entities"]
	var hits: Array[Hit] = [damaged["hit"]]
	var king_slain_by: Variant = state.king_slain_by
	if _is_king(victim) and damaged["hit"].hp_after == 0:
		king_slain_by = "a %s %s" % [Types.side_name(attacker.side), Types.kind_name(attacker.kind)]

	# Thorn Mail: the King reflects 1 damage back at its attacker.
	if _is_king(victim) and Relics.has_relic(state.relics, Types.RelicId.THORN_MAIL):
		var attacker_entity := Board.entity_by_id(entities, attacker.id)
		if attacker_entity != null:
			var reflected := damage(entities, attacker.id, 1, Types.DamageSource.ATTACK)
			entities = reflected["entities"]
			hits.append(reflected["hit"])

	var next_state := state.clone()
	next_state.entities = entities
	next_state.king_slain_by = king_slain_by
	return {"state": next_state, "hits": hits, "king_slain_by": king_slain_by}

## Walks the path and stops before the first obstruction (Section 10).
static func _walk(state: GameState, actor: Entity, intent: Intent) -> Dictionary:
	var flies := Chess.can_cross_abyss(actor)
	var pact := Buffs.has_buff(actor, Types.BuffId.PACT_OF_WIND)
	var destination := actor.square
	var entered: Array[Vector2i] = []

	for sq in intent.path:
		if Board.is_abyss(state.board, sq) and not flies:
			break
		if Board.entity_at(state.entities, sq) != null:
			# Pact of Wind walks through other pieces but never stops on one.
			if not pact:
				break
			continue
		destination = sq
		entered.append(sq)

	if destination == actor.square:
		return _cancelled(state, intent, Types.CancelReason.PATH_BLOCKED)

	var entities: Array[Entity] = []
	for entity in state.entities:
		if entity.id == actor.id:
			var moved := entity.clone()
			moved.square = destination
			entities.append(moved)
		else:
			entities.append(entity)
	var next_state := state.clone()
	next_state.entities = entities
	if Buffs.has_buff(actor, Types.BuffId.FIRE_MARK):
		next_state = Buffs.add_fire(next_state, entered)

	return {"state": next_state, "event": _event(intent, actor.id, Types.ResolutionOutcome.MOVED, destination, [], null)}

static func _cancelled(state: GameState, intent: Intent, reason: int) -> Dictionary:
	var event := _event(intent, intent.piece_id, Types.ResolutionOutcome.CANCELLED, intent.target_square, [], null)
	event.reason = reason
	return {"state": state, "event": event}

## Builds a ResolutionEvent; `collision` is set only by interrupted charges.
static func _event(intent: Intent, piece_id: String, outcome: int, target: Vector2i, hits: Array, collision: CollisionInfo) -> ResolutionEvent:
	var event := ResolutionEvent.new()
	event.intent_id = intent.id
	event.piece_id = piece_id
	event.outcome = outcome
	event.target = target
	var typed: Array[Hit] = []
	for hit in hits:
		typed.append(hit)
	event.hits = typed
	event.collision = collision
	return event

static func _is_king(entity: Entity) -> bool:
	return entity.side == Types.Side.BLACK and entity.kind == Types.EntityKind.KING

## Applies damage and removes the entity immediately when its HP reaches 0.
## The source is recorded on the Hit; collision recoil never triggers reflect
## Relics because only _deal_attack_damage implements the reflect.
## Returns {"entities": Array[Entity], "hit": Hit}.
static func damage(entities: Array[Entity], entity_id: String, amount: int, source: int = Types.DamageSource.ATTACK) -> Dictionary:
	var target := Board.entity_by_id(entities, entity_id)
	assert(target != null, "damage: no entity with id %s" % entity_id)
	var hp_after := maxi(0, target.hp - amount)
	var out: Array[Entity] = []
	for entity in entities:
		if entity.id == entity_id:
			var copy := entity.clone()
			copy.hp = hp_after
			if hp_after > 0:
				out.append(copy)
		else:
			out.append(entity)
	var hit := Hit.new()
	hit.entity_id = entity_id
	hit.damage = amount
	hit.hp_after = hp_after
	hit.source = source
	return {"entities": out, "hit": hit}


