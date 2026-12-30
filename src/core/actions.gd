class_name Actions
## The single entry point for state changes (Section 13.2).
## Every action returns a brand new GameState and re-checks the invariants.
##
## An action is a Dictionary with a "type" key holding a Types.ActionType value:
##  - {"type": START_BATTLE, "encounter_id": String, "seed": int}
##  - {"type": LOCK_INTENTS}
##  - {"type": BEGIN_CHAOS}
##  - {"type": PLAY_CARD, "card_id": String, "target": Vector2i}
##  - {"type": BASIC_MOVE, "entity_id": String, "target": Vector2i}
##  - {"type": BASIC_ATTACK, "entity_id": String, "target": Vector2i}
##  - {"type": END_TURN}
##  - {"type": RESOLVE_NEXT}

## Reason the last illegal action was rejected (for debugging and tests).
static var last_error := ""

static func apply_action(state: GameState, action: Dictionary) -> GameState:
	last_error = ""
	match action["type"]:
		Types.ActionType.START_BATTLE:
			# Starting a battle replaces the whole state; the incoming state is unused.
			return Battle.create_battle(action["encounter_id"], action["seed"])
		Types.ActionType.LOCK_INTENTS:
			if state.phase != Types.Phase.INTENT:
				last_error = "lock-intents is only legal in the intent phase"
				return state
			var plan := IntentAI.plan_intents(state)
			var next_state := state.clone()
			next_state.intents = plan["intents"]
			next_state.rng_state = plan["rng"].state
			next_state.log.append("White locked %d intent(s)." % next_state.intents.size())
			Invariants.assert_invariants(next_state)
			return next_state
		Types.ActionType.BEGIN_CHAOS:
			return Turn.begin_chaos(state)
		Types.ActionType.PLAY_CARD:
			return Cards.play_card(state, action["card_id"], action["target"])
		Types.ActionType.BASIC_MOVE:
			return BasicActions.do_move(state, action["entity_id"], action["target"])
		Types.ActionType.BASIC_ATTACK:
			return BasicActions.do_attack(state, action["entity_id"], action["target"])
		Types.ActionType.END_TURN:
			return Turn.end_turn(state)
		Types.ActionType.RESOLVE_NEXT:
			return Turn.resolve_next(state)
	last_error = "unhandled action: %s" % str(action)
	return state
