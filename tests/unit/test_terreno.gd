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
	assert_eq(Terreno.RELEVO, Terreno.SOLIDOS)
