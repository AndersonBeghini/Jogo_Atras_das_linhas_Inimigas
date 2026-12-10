extends GutTest

func test_defaults_fit_exactly():
	for cap in [12, 14, 18]:
		var l := Loadout.default_for(cap)
		assert_eq(l.used_capacity(), cap, str(cap))
		assert_true(l.fits(cap))

func test_over_capacity():
	var l := Loadout.default_for(12)
	l.counts[&"rockets"] += 1
	assert_false(l.fits(12))

func test_to_inventory():
	var inv := Loadout.default_for(12).to_inventory()
	assert_eq(inv.rifle_ammo, 120)
	assert_eq(inv.grenades, 2)
	assert_eq(inv.time_bombs, 1)
	assert_eq(inv.rockets, 1)
	assert_eq(inv.medkits, 1)

func test_warning_without_bomb():
	var l := Loadout.default_for(12)
	assert_eq(l.warnings(MissionDef.Objective.DESTROY), [] as Array[String])
	l.counts[&"time_bombs"] = 0
	assert_eq(l.warnings(MissionDef.Objective.DESTROY), [Textos.WARN_NO_BOMB] as Array[String])
	assert_eq(l.warnings(MissionDef.Objective.NONE), [] as Array[String])


func test_warns_when_fewer_bombs_than_needed():
	var l := Loadout.default_for(12)
	l.counts[&"time_bombs"] = 1
	assert_true(l.warnings(MissionDef.Objective.DESTROY, 2).has(Textos.WARN_FEW_BOMBS % 2))
	l.counts[&"time_bombs"] = 2
	assert_eq(l.warnings(MissionDef.Objective.DESTROY, 2).size(), 0)


func test_brasa_negra_needs_two_bombs():
	assert_eq(MissionCatalog.get_def("deserto_4").bombs_needed, 2)
	assert_eq(MissionCatalog.get_def("deserto_1").bombs_needed, 1)


func test_photo_has_no_bomb_warning():
	var l := Loadout.default_for(12)
	l.counts[&"time_bombs"] = 0
	assert_eq(l.warnings(MissionDef.Objective.PHOTO), [] as Array[String])
