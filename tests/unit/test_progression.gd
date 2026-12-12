extends GutTest

func test_ranks():
	assert_eq(Progression.rank_for(0), "Recruta")
	assert_eq(Progression.rank_for(499), "Recruta")
	assert_eq(Progression.rank_for(500), "Soldado")
	assert_eq(Progression.rank_for(99999), "Capitão")

func test_rank_index_and_next():
	assert_eq(Progression.rank_index(0), 0)
	assert_eq(Progression.rank_index(10385), 5, "1º Sargento")
	assert_eq(Progression.rank_index(10500), 6, "Subtenente")
	assert_eq(Progression.rank_index(99999), Progression.RANKS.size() - 1)
	assert_eq(Progression.next_rank_points(10385), 10500)
	assert_eq(Progression.next_rank_points(99999), -1, "Capitão é o último posto")
	assert_eq(Progression.MEDAL_ORDER.size(), Progression.MEDAL_NAMES.size())
	for m in Progression.MEDAL_ORDER:
		assert_true(Progression.MEDAL_NAMES.has(m), m)

func test_points():
	# 500*1.5 + 500*0.5*0.4 = 850
	assert_eq(Progression.mission_points(500, Difficulty.Level.VETERANO, 0.4, false), 850)
	assert_eq(Progression.mission_points(500, Difficulty.Level.VETERANO, 0.4, true), 425)
	assert_eq(Progression.mission_points(500, Difficulty.Level.RECRUTA, 0.0, false), 250)
	assert_eq(Progression.mission_points(500, Difficulty.Level.SOLDADO, 7.0, false), 750)

func test_medals():
	var m := Progression.medals_for(
		{"hits_taken": 0, "alarm_raised": false, "mission_id": "deserto_1", "theater": "deserto"},
		{"deserto_1": true}, {"deserto": ["deserto_1", "deserto_2"]})
	assert_eq(m, ["sem_ferimentos", "fantasma"] as Array[String])

func test_theater_medal():
	var m := Progression.medals_for(
		{"hits_taken": 1, "alarm_raised": true, "mission_id": "deserto_2", "theater": "deserto"},
		{"deserto_1": true, "deserto_2": true}, {"deserto": ["deserto_1", "deserto_2"]})
	assert_eq(m, ["cenario_deserto"] as Array[String])


func test_civilian_penalty():
	var full := Progression.mission_points(1000, 1, 0.0, false)
	assert_eq(Progression.mission_points(1000, 1, 0.0, false, 0), full)
	assert_eq(Progression.mission_points(1000, 1, 0.0, false, 1), roundi(full * 0.75))
	assert_eq(Progression.mission_points(1000, 1, 0.0, false, 4), 0)
	assert_eq(Progression.mission_points(1000, 1, 0.0, false, 7), 0)
	assert_eq(Progression.mission_points(1000, 1, 0.0, true, 1), roundi(full * 0.75) / 2)
