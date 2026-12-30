class_name Rng
extends RefCounted
## Seeded, pure random number generator (invariant 12) — a faithful GDScript port
## of mulberry32 from src/core/rng.ts, so the same seed produces the exact same
## sequence as the original prototype. The current state lives inside GameState,
## and Math.random()-style globals are never used.

const _MASK32 := 0xFFFFFFFF
const _GOLDEN := 0x6D2B79F5

var seed_value: int
var state: int

## p_state < 0 means "start fresh from the seed"; otherwise it restores a
## previously captured position (GameState.rng_state).
func _init(p_seed: int, p_state: int = -1) -> void:
	seed_value = p_seed & _MASK32
	if p_state < 0:
		state = seed_value
	else:
		state = p_state & _MASK32

func clone() -> Rng:
	return Rng.new(seed_value, state)

## Raw 32-bit mulberry32 output — the exact integer the float is derived from.
func next_raw() -> int:
	state = (state + _GOLDEN) & _MASK32
	var t := state
	t = _imul32(t ^ (t >> 15), t | 1)
	t = (t ^ ((t + _imul32(t ^ (t >> 7), t | 61)) & _MASK32)) & _MASK32
	return (t ^ (t >> 14)) & _MASK32

## Uniform float in [0, 1) — mulberry32, bit-identical to the TypeScript port.
func next_float() -> float:
	return float(next_raw()) / 4294967296.0

## Uniform integer in [0, max_exclusive).
func next_int(max_exclusive: int) -> int:
	assert(max_exclusive > 0, "nextInt requires a positive integer bound, received %d" % max_exclusive)
	return int(next_float() * float(max_exclusive))

## Fisher-Yates shuffle; returns a new array, the input is untouched.
func shuffle(items: Array) -> Array:
	var out := items.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := next_int(i + 1)
		var a = out[i]
		var b = out[j]
		out[i] = b
		out[j] = a
	return out

## Picks one element; fails on an empty list so callers never get a silent null.
func pick_one(items: Array) -> Variant:
	assert(not items.is_empty(), "pick_one requires a non-empty list")
	return items[next_int(items.size())]

func _imul32(a: int, b: int) -> int:
	# Math.imul equivalent: low 32 bits of the full 64-bit product.
	return (a * b) & _MASK32
