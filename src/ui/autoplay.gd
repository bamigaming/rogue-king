class_name Autoplay
## Dev helper: picks the next player action for the current Chaos phase.
## Pure logic over GameState with no Node dependency, so it is unit-testable
## headless. Strategy: play the first affordable card that has a legal target,
## otherwise end the turn. It is a smoke test driver, not an AI opponent.

static func pick_action(state: GameState) -> Dictionary:
	if state == null or state.phase != Types.Phase.CHAOS:
		return {}
	for instance_id in state.hand:
		var card := CardDefs.card_by_id(instance_id)
		var upgraded: bool = state.upgraded.has(instance_id)
		var stats := CardDefs.card_stats(card, upgraded)
		if _cost(state, stats) > state.authority:
			continue
		var targets := Cards.valid_targets(state, card, upgraded)
		if targets.is_empty():
			continue
		return {
			"type": Types.ActionType.PLAY_CARD,
			"card_id": instance_id,
			"target": targets[0],
		}
	return {"type": Types.ActionType.END_TURN}

## Card cost including the Grave Sigil first-card discount (mirrors play_card).
static func _cost(state: GameState, stats: Dictionary) -> int:
	var discount := 1 if (Relics.has_relic(state.relics, Types.RelicId.GRAVE_SIGIL) and state.cards_played == 0) else 0
	return maxi(0, int(stats["cost"]) - discount)