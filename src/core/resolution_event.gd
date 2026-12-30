class_name ResolutionEvent
extends RefCounted
## The result of resolving a single Intent, used for the step-by-step animation.

var intent_id: String
var piece_id: String
var outcome: int = Types.ResolutionOutcome.STRUCK
## Where the strike landed, or where the piece actually ended up.
var target := Vector2i.ZERO
var hits: Array[Hit] = []
## Why the Intent was cancelled; Types.CancelReason.NONE when it was not.
var reason: int = Types.CancelReason.NONE
## Set when a slider charge was interrupted by a Blocker.
var collision: CollisionInfo = null

func clone() -> ResolutionEvent:
	var copy := ResolutionEvent.new()
	copy.intent_id = intent_id
	copy.piece_id = piece_id
	copy.outcome = outcome
	copy.target = target
	var hits_copy: Array[Hit] = []
	for hit in hits:
		hits_copy.append(hit.clone())
	copy.hits = hits_copy
	copy.reason = reason
	copy.collision = collision.clone() if collision != null else null
	return copy
