class_name GameState
extends RefCounted
## The complete battle state (port of the GameState interface in types.ts).
## Every change goes through Actions.apply_action(), which clones the state,
## mutates the clone, and re-checks the invariants — never mutates in place.

var seed_value := 0
## Current position of the seeded RNG (invariant 12).
var rng_state := 0
var turn := 1
var phase: int = Types.Phase.INTENT
## 64 tiles, indexed by y * Config.BOARD_SIZE + x, values are Types.TileKind.
var board: Array[int] = []
## Temporary Construct bridges and how many turns they have left.
var bridges: Array[Bridge] = []
## Squares burning from a Fire Mark trail.
var fire: Array[FireTile] = []
var entities: Array[Entity] = []
var intents: Array[Intent] = []
## What each Summoned ally will do in Phase 3, planned when the turn ends.
var ally_actions: Array[AllyAction] = []
var authority := 0
## Relics active for this battle (Section 8), values are Types.RelicId.
var relics: Array[int] = []
## Instance ids of upgraded cards in the deck.
var upgraded: Array[String] = []
## How many cards have been played this turn (for Grave Sigil).
var cards_played := 0
var draw_pile: Array[String] = []
var hand: Array[String] = []
var discard_pile: Array[String] = []
var exhausted: Array[String] = []
## Total number of cards in the deck; invariant 10 checks conservation against it.
var deck_size := 0
## How many Intents of the current resolution have already been applied.
var resolution_index := 0
## Events produced by the current resolution, in order.
var resolution_log: Array[ResolutionEvent] = []
## What killed the Black King, e.g. "a white rook"; "" while it lives.
var king_slain_by := ""
## Tunable rules for this battle (Admin Settings); never null after creation.
var rules := RulesConfig.new()
## Human-readable battle log, newest last.
var log: Array[String] = []

## Deep copy: mutating the clone never touches the original.
func clone() -> GameState:
	var copy := GameState.new()
	copy.seed_value = seed_value
	copy.rng_state = rng_state
	copy.turn = turn
	copy.phase = phase
	copy.board = board.duplicate()
	var bridges_copy: Array[Bridge] = []
	for bridge in bridges:
		bridges_copy.append(bridge.clone())
	copy.bridges = bridges_copy
	var fire_copy: Array[FireTile] = []
	for tile in fire:
		fire_copy.append(tile.clone())
	copy.fire = fire_copy
	var entities_copy: Array[Entity] = []
	for entity in entities:
		entities_copy.append(entity.clone())
	copy.entities = entities_copy
	var intents_copy: Array[Intent] = []
	for intent in intents:
		intents_copy.append(intent.clone())
	copy.intents = intents_copy
	var ally_copy: Array[AllyAction] = []
	for action in ally_actions:
		ally_copy.append(action.clone())
	copy.ally_actions = ally_copy
	copy.authority = authority
	copy.relics = relics.duplicate()
	copy.upgraded = upgraded.duplicate()
	copy.cards_played = cards_played
	copy.draw_pile = draw_pile.duplicate()
	copy.hand = hand.duplicate()
	copy.discard_pile = discard_pile.duplicate()
	copy.exhausted = exhausted.duplicate()
	copy.deck_size = deck_size
	copy.resolution_index = resolution_index
	var events_copy: Array[ResolutionEvent] = []
	for event in resolution_log:
		events_copy.append(event.clone())
	copy.resolution_log = events_copy
	copy.king_slain_by = king_slain_by
	copy.rules = rules.clone()
	copy.log = log.duplicate()
	return copy
