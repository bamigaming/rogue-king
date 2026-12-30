class_name RunState
extends RefCounted
## The complete roguelike run (port of the RunState interface in types.ts).
## Pure data: everything here can be serialized for save/load (Section 8).

var seed_value := 0
var rng_state := 0
var deck: Array[String] = []
var upgraded: Array[String] = []
var relics: Array[int] = []
var king_hp := Config.KING_START_HP
var map := RunMap.new()
var current_node_id := ""
var visited: Array[String] = []
var phase: int = Types.RunPhase.MAP
var reward: Array[String] = []
var rest_action: int = Types.RestAction.NONE
## {"kind": "relic"|"card", "id": int|String} or {"kind": ""} when absent.
var treasure := {"kind": ""}
var battle: GameState = null
## Tunable rules for the whole run (Admin Settings), copied into every battle.
var rules := RulesConfig.new()
var battles_won := 0
var turns_played := 0
var defeat_cause := ""
var log: Array[String] = []

func clone() -> RunState:
	var copy := RunState.new()
	copy.seed_value = seed_value
	copy.rng_state = rng_state
	copy.deck = deck.duplicate()
	copy.upgraded = upgraded.duplicate()
	copy.relics = relics.duplicate()
	copy.king_hp = king_hp
	copy.map = map.clone()
	copy.current_node_id = current_node_id
	copy.visited = visited.duplicate()
	copy.phase = phase
	copy.reward = reward.duplicate()
	copy.rest_action = rest_action
	copy.treasure = treasure.duplicate()
	copy.battle = battle.clone() if battle != null else null
	copy.rules = rules.clone()
	copy.battles_won = battles_won
	copy.turns_played = turns_played
	copy.defeat_cause = defeat_cause
	copy.log = log.duplicate()
	return copy
