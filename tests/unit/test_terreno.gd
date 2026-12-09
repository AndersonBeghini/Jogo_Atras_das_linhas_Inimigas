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
