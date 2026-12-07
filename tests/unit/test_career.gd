extends GutTest

func test_name_validation():
	assert_eq(Career.validate_name("   ", []), Textos.ERR_NAME_EMPTY)
	assert_eq(Career.validate_name("x".repeat(21), []), Textos.ERR_NAME_LONG)
	assert_eq(Career.validate_name("x".repeat(20), []), "")
	var c := Career.new()
	c.name = "Silva"
	assert_eq(Career.validate_name(" silva ", [c]), Textos.ERR_NAME_TAKEN)
	c.status = Career.Status.KIA
	assert_eq(Career.validate_name("Silva", [c]), "")

func test_success_and_death():
	var c := Career.new()
	c.begin_mission("deserto_1")
	assert_eq(c.in_progress_mission, "deserto_1")
	c.apply_result("deserto_1", MissionOutcome.Result.SUCCESS, 850, ["fantasma"] as Array[String])
	assert_eq(c.points, 850)
	assert_true(c.completed.has("deserto_1"))
	assert_eq(c.in_progress_mission, "")
	assert_eq(c.rank(), "Soldado")
	c.apply_result("deserto_2", MissionOutcome.Result.KIA, 0, [] as Array[String])
	assert_eq(c.status, Career.Status.KIA)

func test_mia_ends_career():
	var c := Career.new()
	c.apply_result("deserto_1", MissionOutcome.Result.MIA, 0, [] as Array[String])
	assert_eq(c.status, Career.Status.MIA)

func test_medals_not_duplicated():
	var c := Career.new()
	c.apply_result("deserto_1", MissionOutcome.Result.SUCCESS, 1, ["fantasma"] as Array[String])
	c.apply_result("deserto_1", MissionOutcome.Result.SUCCESS, 1, ["fantasma"] as Array[String])
	assert_eq(c.medals.size(), 1)

func test_failure_keeps_career():
	var c := Career.new()
	c.apply_result("deserto_1", MissionOutcome.Result.FAIL_NO_OBJECTIVE, 0, [] as Array[String])
	assert_eq(c.status, Career.Status.ACTIVE)
	assert_eq(c.points, 0)
	assert_eq(c.missions_flown, 1)
	assert_false(c.completed.has("deserto_1"))

func test_roundtrip():
	var c := Career.new()
	c.name = "Ana"
	c.level = Difficulty.Level.SOLDADO
	c.points = 10
	c.medals = ["fantasma"] as Array[String]
	c.completed = {"deserto_1": true}
	c.status = Career.Status.MIA
	var d := Career.from_dict(c.to_dict())
	assert_eq(d.name, "Ana")
	assert_eq(d.level, Difficulty.Level.SOLDADO)
	assert_eq(d.points, 10)
	assert_eq(d.medals, c.medals)
	assert_true(d.completed.has("deserto_1"))
	assert_eq(d.status, Career.Status.MIA)


func test_revive_restores_active_and_counts():
	var c := Career.new()
	c.points = 300
	c.apply_result("deserto_1", MissionOutcome.Result.KIA, 0, [] as Array[String])
	assert_false(c.is_active())
	c.revive()
	assert_true(c.is_active())
	assert_eq(c.revives, 1)
	assert_eq(c.points, 300, "pontos ficam")
	c.apply_result("deserto_1", MissionOutcome.Result.MIA, 0, [] as Array[String])
	c.revive()
	assert_eq(c.revives, 2)
	assert_eq(Career.from_dict(c.to_dict()).revives, 2, "salva o número de vezes")
