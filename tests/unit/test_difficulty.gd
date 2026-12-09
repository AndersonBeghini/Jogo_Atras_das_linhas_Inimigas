extends GutTest

func test_time_limit():
	assert_almost_eq(Difficulty.time_limit(480.0, Difficulty.Level.RECRUTA), 720.0, 0.01)
	assert_almost_eq(Difficulty.time_limit(480.0, Difficulty.Level.SOLDADO), 576.0, 0.01)
	assert_almost_eq(Difficulty.time_limit(480.0, Difficulty.Level.VETERANO), 480.0, 0.01)

func test_vision():
	assert_almost_eq(Difficulty.vision_range(200.0, Difficulty.Level.RECRUTA), 140.0, 0.01)
	assert_almost_eq(Difficulty.vision_range(200.0, Difficulty.Level.SOLDADO), 170.0, 0.01)
	assert_almost_eq(Difficulty.vision_range(200.0, Difficulty.Level.VETERANO), 200.0, 0.01)

func test_enemy_skill():
	assert_almost_eq(Difficulty.enemy_accuracy(Difficulty.Level.RECRUTA), 0.35, 0.001)
	assert_almost_eq(Difficulty.enemy_accuracy(Difficulty.Level.VETERANO), 0.75, 0.001)
	assert_almost_eq(Difficulty.enemy_reaction_s(Difficulty.Level.SOLDADO), 0.8, 0.001)

func test_hits_and_capacity():
	assert_eq(Difficulty.hits_to_die(Difficulty.Level.RECRUTA), 4)
	assert_eq(Difficulty.hits_to_die(Difficulty.Level.SOLDADO), 3)
	assert_eq(Difficulty.hits_to_die(Difficulty.Level.VETERANO), 3)
	assert_eq(Difficulty.carry_capacity(Difficulty.Level.SOLDADO), 14)
	assert_eq(Difficulty.carry_capacity(Difficulty.Level.RECRUTA), 18)

func test_points_multiplier():
	assert_almost_eq(Difficulty.points_multiplier(Difficulty.Level.VETERANO), 1.5, 0.001)

func test_names():
	assert_eq(Difficulty.display_name(Difficulty.Level.VETERANO), "Veterano")
	assert_eq(Difficulty.display_name(Difficulty.Level.RECRUTA), "Recruta")

func test_vision_range_mission_mult():
	assert_almost_eq(Difficulty.vision_range(200.0, Difficulty.Level.VETERANO, 0.7), 140.0, 0.01)
	assert_almost_eq(Difficulty.vision_range(200.0, Difficulty.Level.RECRUTA, 0.7), 98.0, 0.01)
