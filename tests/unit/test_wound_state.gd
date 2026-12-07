extends GutTest

func test_veterano_two_hits_kill():
	var w := WoundState.new(2)
	w.take_hit()
	assert_true(w.is_wounded())
	assert_false(w.is_dead())
	assert_almost_eq(w.speed_factor(), 0.6, 0.001)
	w.take_hit()
	assert_true(w.is_dead())

func test_unhurt_speed_is_full():
	assert_almost_eq(WoundState.new(2).speed_factor(), 1.0, 0.001)

func test_medkit_heals_one():
	var w := WoundState.new(2)
	w.take_hit()
	assert_true(w.heal())
	assert_false(w.is_wounded())
	assert_false(w.heal())
	assert_eq(w.total_hits_taken, 1)

func test_recruta_three_hits():
	var w := WoundState.new(3)
	w.take_hit()
	w.take_hit()
	assert_false(w.is_dead())
	w.take_hit()
	assert_true(w.is_dead())

func test_dead_cannot_heal():
	var w := WoundState.new(2)
	w.take_hit()
	w.take_hit()
	assert_false(w.heal())
	assert_true(w.is_dead())
