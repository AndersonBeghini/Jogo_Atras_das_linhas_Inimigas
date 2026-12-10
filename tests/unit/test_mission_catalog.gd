extends GutTest

func test_unlocks():
	var d1 := MissionCatalog.get_def("deserto_1")
	assert_true(MissionCatalog.is_unlocked(d1, {}))
	var d2 := MissionDef.new()
	d2.id = "deserto_2"
	d2.theater = "deserto"
	d2.index = 2
	assert_false(MissionCatalog.is_unlocked(d2, {}))
	assert_true(MissionCatalog.is_unlocked(d2, {"deserto_1": true}))

func test_training_always_unlocked():
	assert_true(MissionCatalog.is_unlocked(MissionCatalog.get_def("treino"), {}))

func test_slots_show_coming_soon():
	var s := MissionCatalog.slots_for("deserto")
	assert_eq(s.size(), 4)
	# deserto e ártico completos; floresta ainda "em breve"
	for d in s:
		assert_not_null(d)
	assert_eq(MissionCatalog.slots_for("artico").filter(func(x): return x != null).size(), 4)
	assert_eq(MissionCatalog.slots_for("floresta").filter(func(x): return x != null).size(), 0)

func test_desert_1_values():
	var d := MissionCatalog.get_def("deserto_1")
	assert_eq(d.time_limit_s, 480.0)
	assert_eq(d.base_points, 500)
	assert_eq(d.objective_type, MissionDef.Objective.DESTROY)
	assert_eq(d.scene_path, "res://levels/deserto_1.tscn")
	assert_eq(d.title, "Operação Vento Seco")

func test_unknown_id_is_null():
	assert_null(MissionCatalog.get_def("nao_existe"))

func test_theater_ids():
	var t := MissionCatalog.theater_ids()
	assert_eq(t["deserto"], ["deserto_1", "deserto_2", "deserto_3", "deserto_4"])

func test_objective_enum_keeps_destroy_value():
	assert_eq(MissionDef.Objective.DESTROY, 1)
	assert_eq(MissionDef.Objective.COLLECT, 2)
	assert_eq(MissionDef.Objective.RESCUE, 3)

func test_existing_missions_default_vision_mult():
	assert_almost_eq(MissionCatalog.get_def("deserto_1").vision_mult, 1.0, 0.001)
