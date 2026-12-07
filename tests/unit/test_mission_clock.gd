extends GutTest

func test_counts_down_and_expires():
	var c := MissionClock.new(10.0)
	c.running = true
	c.tick(4.0)
	assert_almost_eq(c.remaining(), 6.0, 0.001)
	assert_almost_eq(c.elapsed_ratio_left(), 0.6, 0.001)
	c.tick(7.0)
	assert_eq(c.remaining(), 0.0)
	assert_true(c.is_expired())

func test_paused_does_not_tick():
	var c := MissionClock.new(10.0)
	c.tick(5.0)
	assert_almost_eq(c.remaining(), 10.0, 0.001)

func test_no_limit_for_training():
	var c := MissionClock.new(0.0)
	c.running = true
	c.tick(9999.0)
	assert_false(c.is_expired())
	assert_eq(c.remaining(), INF)
