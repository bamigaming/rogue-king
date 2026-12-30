extends GutTest
## Charge Collision tests (Follow-up 2, Task 1): a slider interrupted by a
## Blocker stops before it, the blocker takes the hit once, the slider takes
## one recoil, and everything behind the blocker is safe.

## Builds a resolution-phase state with one locked intent for the actor.
func _state_with_intent(actor: Entity, extra_pieces: Array, intent: Intent) -> GameState:
	var pieces := [{"kind": actor.kind, "side": actor.side, "square": actor.square, "id": actor.id}]
	pieces.append_array(extra_pieces)
	pieces.append({"kind": Types.EntityKind.KING, "side": Types.Side.BLACK, "square": Vector2i(7, 7), "id": "b-king", "hp": 3})
	var state := TestHelpers.make_state(pieces)
	for piece in pieces:
		if piece["id"] == actor.id:
			var found := Board.entity_by_id(state.entities, actor.id)
			if actor.buff != null:
				found.buff = actor.buff.clone()
	state.phase = Types.Phase.RESOLUTION
	state.intents = [intent]
	return state

func _rook_intent(path: Array[Vector2i]) -> Intent:
	var intent := Intent.new()
	intent.id = "intent-w-rook"
	intent.piece_id = "w-rook"
	intent.from_square = path[0]
	intent.target_square = path[path.size() - 1]
	intent.kind = Types.IntentKind.ATTACK
	intent.path = path
	intent.damage = Config.BASE_DAMAGE
	return intent

func _straight_path(from_x: int, y: int, to_x: int) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	for x in range(from_x, to_x + 1):
		path.append(Vector2i(x, y))
	return path

func test_blocker_mid_path_stops_the_charge_with_recoil() -> void:
	var rook := Entity.new()
	rook.id = "w-rook"
	rook.side = Types.Side.WHITE
	rook.kind = Types.EntityKind.ROOK
	rook.square = Vector2i(0, 3)
	var intent := _rook_intent(_straight_path(0, 3, 4))
	var state := _state_with_intent(rook, [
		{"kind": Types.EntityKind.PAWN, "side": Types.Side.BLACK, "square": Vector2i(2, 3), "id": "b-pawn"},
	], intent)

	var result := Turn.resolve_next(state)
	var event: ResolutionEvent = result.resolution_log[0]
	assert_true(event.collision != null, "the charge was interrupted")
	assert_eq(event.collision.stop, Vector2i(1, 3), "the slider stops on the last free square")

	var slider := Board.entity_by_id(result.entities, "w-rook")
	var blocker := Board.entity_by_id(result.entities, "b-pawn")
	assert_eq(slider.square, Vector2i(1, 3), "the slider moved to the stop square")
	assert_null(blocker, "the blocker took the hit and died (1 HP pawn)")
	assert_eq(slider.hp, Config.PIECE_HP[Types.EntityKind.ROOK] - Config.COLLISION_RECOIL_DAMAGE, "the slider takes collision recoil once")

func test_squares_behind_the_blocker_are_safe() -> void:
	var rook := Entity.new()
	rook.id = "w-rook"
	rook.side = Types.Side.WHITE
	rook.kind = Types.EntityKind.ROOK
	rook.square = Vector2i(0, 3)
	var intent := _rook_intent(_straight_path(0, 3, 5))
	# A tough blocker (Rook, 5 HP) survives the hit; a second piece stands behind it.
	var state := _state_with_intent(rook, [
		{"kind": Types.EntityKind.ROOK, "side": Types.Side.BLACK, "square": Vector2i(2, 3), "id": "b-blocker"},
		{"kind": Types.EntityKind.PAWN, "side": Types.Side.BLACK, "square": Vector2i(4, 3), "id": "b-behind"},
	], intent)

	var result := Turn.resolve_next(state)
	var event: ResolutionEvent = result.resolution_log[0]
	assert_true(event.collision != null)
	assert_eq(event.hits.size(), 2, "one hit for the blocker, one recoil for the slider")
	for hit in event.hits:
		assert_ne(hit.entity_id, "b-behind", "the piece behind the blocker is untouched")
	assert_eq(Board.entity_by_id(result.entities, "b-behind").hp, Config.PIECE_HP[Types.EntityKind.PAWN])

func test_blocker_on_the_final_square_is_just_the_target() -> void:
	var rook := Entity.new()
	rook.id = "w-rook"
	rook.side = Types.Side.WHITE
	rook.kind = Types.EntityKind.ROOK
	rook.square = Vector2i(0, 3)
	var intent := _rook_intent(_straight_path(0, 3, 3))
	var state := _state_with_intent(rook, [
		{"kind": Types.EntityKind.PAWN, "side": Types.Side.BLACK, "square": Vector2i(3, 3), "id": "b-pawn"},
	], intent)

	var result := Turn.resolve_next(state)
	var event: ResolutionEvent = result.resolution_log[0]
	assert_null(event.collision, "a blocker on the final square is the target, not a collision")
	assert_eq(event.hits.size(), 1, "only the target is hit — no recoil")
	assert_eq(Board.entity_by_id(result.entities, "w-rook").hp, Config.PIECE_HP[Types.EntityKind.ROOK])
	assert_null(Board.entity_by_id(result.entities, "b-pawn"), "the 1 HP pawn dies to the strike")

func test_pact_of_wind_ploughs_through_without_recoil() -> void:
	var rook := Entity.new()
	rook.id = "w-rook"
	rook.side = Types.Side.WHITE
	rook.kind = Types.EntityKind.ROOK
	rook.square = Vector2i(0, 3)
	rook.buff = Buff.new(Types.BuffId.PACT_OF_WIND, -1)
	var intent := _rook_intent(_straight_path(0, 3, 5))
	var state := _state_with_intent(rook, [
		{"kind": Types.EntityKind.PAWN, "side": Types.Side.BLACK, "square": Vector2i(2, 3), "id": "b-first"},
		{"kind": Types.EntityKind.PAWN, "side": Types.Side.BLACK, "square": Vector2i(4, 3), "id": "b-second"},
	], intent)

	var result := Turn.resolve_next(state)
	var event: ResolutionEvent = result.resolution_log[0]
	assert_null(event.collision, "Pact of Wind is never interrupted")
	assert_eq(event.hits.size(), 2, "everything on the path is hit once")
	assert_eq(Board.entity_by_id(result.entities, "w-rook").hp, Config.PIECE_HP[Types.EntityKind.ROOK], "no recoil")
	assert_null(Board.entity_by_id(result.entities, "b-first"))
	assert_null(Board.entity_by_id(result.entities, "b-second"))

func test_abyss_on_the_path_cancels_without_recoil() -> void:
	var rook := Entity.new()
	rook.id = "w-rook"
	rook.side = Types.Side.WHITE
	rook.kind = Types.EntityKind.ROOK
	rook.square = Vector2i(0, 3)
	var intent := _rook_intent(_straight_path(0, 3, 4))
	var state := _state_with_intent(rook, [], intent)
	state.board = Board.with_tile(state.board, Vector2i(2, 3), Types.TileKind.ABYSS)

	var result := Turn.resolve_next(state)
	var event: ResolutionEvent = result.resolution_log[0]
	assert_eq(event.outcome, Types.ResolutionOutcome.CANCELLED)
	assert_eq(event.reason, Types.CancelReason.PATH_BLOCKED)
	assert_eq(event.hits.size(), 0, "no damage, no recoil")
	assert_eq(Board.entity_by_id(result.entities, "w-rook").hp, Config.PIECE_HP[Types.EntityKind.ROOK])
	assert_eq(Board.entity_by_id(result.entities, "w-rook").square, Vector2i(0, 3), "the slider never moved")


