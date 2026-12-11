extends GutTest
## Relevo 3/4 dos tiles sólidos: máscara de vizinhos e coordenadas no atlas.


func test_relief_mask():
	assert_eq(Terreno.relief_mask(false, false, false, false), 0)
	assert_eq(Terreno.relief_mask(true, false, false, false), 1)
	assert_eq(Terreno.relief_mask(false, true, true, true), 14)


func test_relief_atlas():
	assert_eq(Terreno.relief_atlas(Terreno.CONCRETO, 5), Vector2i(5, 1))


func test_relief_materials_have_height():
	for mat in Terreno.RELEVO:
		assert_gt(int(Terreno.ALTURA[mat]), 0)
	# todo sólido tem altura, menos a água (plana)
	var com_altura := Terreno.SOLIDOS.filter(func(m): return m != Terreno.AGUA)
	assert_eq(Terreno.RELEVO, com_altura)


func test_water_blocks_walk_not_sight():
	assert_true(Terreno.SOLIDOS.has(Terreno.AGUA))
	assert_false(Terreno.OPACOS.has(Terreno.AGUA))
	assert_false(Terreno.RELEVO.has(Terreno.AGUA))


func test_ruins_have_relief():
	assert_true(Terreno.RELEVO.has(Terreno.RUINA))
	assert_true(Terreno.OPACOS.has(Terreno.RUINA))
	assert_eq(Terreno.relief_atlas(Terreno.RUINA, 0).y, 3)
	assert_eq(int(Terreno.ALTURA[Terreno.RUINA]), 18)


func test_snow_tiles():
	assert_gte(Terreno.ROWS, 3)
	assert_true(Terreno.marks_footprints(Terreno.NEVE))
	assert_true(Terreno.marks_footprints(Terreno.NEVE2))
	for t in [Terreno.NEVE_PISADA, Terreno.GELO, Terreno.ROCHA_NEVE, Terreno.ESTRADA, Terreno.TRINCHEIRA, Terreno.AREIA, Terreno.CONCRETO]:
		assert_false(Terreno.marks_footprints(t), "não marca: %s" % t)
	assert_true(Terreno.ROCHA_NEVE in Terreno.SOLIDOS and Terreno.ROCHA_NEVE in Terreno.OPACOS)
	assert_eq(Terreno.RELEVO.back(), Terreno.ROCHA_NEVE)
	assert_eq(int(Terreno.ALTURA[Terreno.ROCHA_NEVE]), 12)
	assert_false(Terreno.GELO in Terreno.SOLIDOS)
	assert_false(Terreno.NEVE_PISADA in Terreno.SOLIDOS)


func test_objective_enum_values():
	assert_eq(MissionDef.Objective.DESTROY, 1)
	assert_eq(MissionDef.Objective.RESCUE, 3)
	assert_eq(MissionDef.Objective.PHOTO, 4)
	assert_eq(MissionDef.new().footprint_life_s, 40.0)


func test_forest_tiles():
	assert_eq(Terreno.ROWS, 4)
	for t in [Terreno.MATA, Terreno.MATA2, Terreno.RIO, Terreno.VAU, Terreno.PONTE]:
		assert_false(t in Terreno.SOLIDOS)
		assert_false(t in Terreno.OPACOS)
		assert_false(Terreno.marks_footprints(t))
	assert_true(Terreno.is_canopy(Terreno.MATA) and Terreno.is_canopy(Terreno.MATA2))
	assert_false(Terreno.is_canopy(Terreno.GRAMA))
	assert_true(Terreno.is_river(Terreno.RIO))
	assert_false(Terreno.is_river(Terreno.VAU) or Terreno.is_river(Terreno.AGUA))
	assert_true(Terreno.AGUA in Terreno.SOLIDOS)


func test_atlas_at_sem_terreno():
	assert_eq(Terreno.atlas_at(null, Vector2.ZERO), Vector2i(-1, -1))
