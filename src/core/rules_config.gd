class_name RulesConfig
extends RefCounted
## Tunable rules for balance playtesting, edited in the Admin Settings screen.
## A copy lives in the RunState (the whole run plays by these rules) and in
## every battle GameState, so a mid-run change stays deterministic and the
## save file always round-trips the exact rules a run was played with.
##
## Defaults mirror the original design: leftover cards stay in the hand when
## the turn ends, 3 Authority per turn, no basic actions.

## true: all leftover hand cards move to the discard pile when the turn ends
## (classic deckbuilder cycling). false: leftover cards stay in the hand.
var discard_hand_at_end_turn := false

## Authority granted at the start of every Chaos phase (overrides
## Config.AUTHORITY_PER_TURN when a RulesConfig is attached to the state).
var authority_per_turn := Config.AUTHORITY_PER_TURN

## Basic chess actions (move / attack) for the Black side, paid in Authority.
var basic_actions_enabled := true

## Authority cost of one basic move or basic attack.
var basic_action_cost := 1

func clone() -> RulesConfig:
	var copy := RulesConfig.new()
	copy.discard_hand_at_end_turn = discard_hand_at_end_turn
	copy.authority_per_turn = authority_per_turn
	copy.basic_actions_enabled = basic_actions_enabled
	copy.basic_action_cost = basic_action_cost
	return copy

func to_dict() -> Dictionary:
	return {
		"discard_hand_at_end_turn": discard_hand_at_end_turn,
		"authority_per_turn": authority_per_turn,
		"basic_actions_enabled": basic_actions_enabled,
		"basic_action_cost": basic_action_cost,
	}

## Tolerant reader: missing keys fall back to the defaults, so older saves
## (and the admin defaults) load without migration.
static func from_dict(data: Variant) -> RulesConfig:
	var rules := RulesConfig.new()
	if data == null or not (data is Dictionary):
		return rules
	rules.discard_hand_at_end_turn = bool(data.get("discard_hand_at_end_turn", rules.discard_hand_at_end_turn))
	rules.authority_per_turn = int(data.get("authority_per_turn", rules.authority_per_turn))
	rules.basic_actions_enabled = bool(data.get("basic_actions_enabled", rules.basic_actions_enabled))
	rules.basic_action_cost = int(data.get("basic_action_cost", rules.basic_action_cost))
	return rules
