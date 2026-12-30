extends GutTest
## Mirrors tests/rng.test.ts from the prototype. The GDScript port implements
## the same mulberry32 generator, so the sequences are bit-identical to the
## TypeScript game for the same seed.

func _take(seed_value: int, count: int) -> Array:
	var rng := Rng.new(seed_value)
	var values: Array = []
	for i in count:
		values.append(rng.next_float())
	return values

func test_produces_an_identical_sequence_for_the_same_seed() -> void:
	assert_eq(_take(1234, 32), _take(1234, 32))

func test_produces_a_different_sequence_for_a_different_seed() -> void:
	assert_ne(_take(1234, 32), _take(9999, 32))

func test_stays_inside_zero_to_one() -> void:
	var values := _take(7, 500)
	assert_true(values.min() >= 0.0)
	assert_true(values.max() < 1.0)

func test_next_int_returns_integers_inside_the_bound() -> void:
	var rng := Rng.new(2026)
	for i in 200:
		assert_between(rng.next_int(6), 0, 5)

func test_shuffle_is_a_deterministic_permutation() -> void:
	var source: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
	var first := Rng.new(555).shuffle(source)
	var second := Rng.new(555).shuffle(source)
	assert_eq(first, second)
	assert_eq(first.size(), source.size())
	var sorted := first.duplicate()
	sorted.sort()
	assert_eq(sorted, source)
	# The input array is untouched.
	assert_eq(source, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10])

func test_state_restore_replays_the_sequence() -> void:
	var rng := Rng.new(42)
	rng.next_float()
	rng.next_int(10)
	var saved_state := rng.state
	var expected := rng.next_float()
	var restored := Rng.new(rng.seed_value, saved_state)
	assert_eq(restored.next_float(), expected)

func test_pick_one_returns_a_member() -> void:
	var items: Array = ["a", "b", "c"]
	var picked = Rng.new(3).pick_one(items)
	assert_has(items, picked)

func test_matches_the_prototypes_mulberry32_bit_for_bit() -> void:
	# Raw 32-bit outputs of the TypeScript mulberry32 (src/core/rng.ts),
	# captured via Node. Comparing the exact integers proves the port is
	# bit-identical; comparing parsed float literals would not (a decimal
	# literal can land one ulp away from the exact k / 2^32 value).
	var rng := Rng.new(1234)
	var expected: Array = [
		314799534,
		3021131492,
		3877737075,
		4168477787,
		175938938,
	]
	for value in expected:
		assert_eq(rng.next_raw(), value)

func test_state_restore_matches_the_prototype() -> void:
	# Third raw output of seed 42, captured from the TypeScript implementation
	# after two draws — proves GameState.rng_state round-trips like the original.
	var rng := Rng.new(42)
	rng.next_raw()
	rng.next_raw()
	assert_eq(rng.next_raw(), 3661312704)

