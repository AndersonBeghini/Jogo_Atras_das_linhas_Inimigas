extends ArticoFase
## Operação Lente Fria — ártico, dia. 160×100 tiles.
## Sudoeste: inserção. Norte: estação de pesquisa (o alvo da foto) entre duas cabanas.
## Nordeste: helicóptero. Estradas de neve batida cortam o mapa: andar nelas apaga o rastro.

const STATION := Vector2(80, 28)


func _build_level() -> void:
	def = load("res://data/missions/artico_1.tres")
	ambient = Color(0.94, 0.97, 1.0)
	var rng := snow_field(7101)
	_compound()
	_roads()
	ice(Vector2i(36, 46), 10, 6)
	ice(Vector2i(122, 82), 8, 5)
	rocks(rng, [Vector2i(24, 72), Vector2i(50, 30), Vector2i(112, 40), Vector2i(132, 70), Vector2i(60, 80),
		Vector2i(100, 90), Vector2i(140, 32), Vector2i(20, 20), Vector2i(46, 10)])

	add_marker("Insercao", _px(14, 88))
	add_extraction(_px(146, 8))
	add_photo_target("Estacao", _px(STATION.x, STATION.y))

	_enemies_layout()
	for p in [Vector2(72, 14), Vector2(76, 13), Vector2(84, 14), Vector2(88, 13)]:
		add_mine(_px(p.x, p.y))
	pine_grove(rng, Rect2i(4, 64, 40, 32), 40)
	pine_grove(rng, Rect2i(100, 62, 54, 34), 40)
	pine_grove(rng, Rect2i(4, 4, 56, 38), 45)
	pine_grove(rng, Rect2i(106, 22, 40, 34), 30)


func _compound() -> void:
	paint_rect(Rect2i(64, 20, 32, 16), Terreno.PISO)
	paint_rect(Rect2i(68, 22, 6, 4), Terreno.CONCRETO)
	paint_rect(Rect2i(87, 22, 6, 4), Terreno.CONCRETO)
	paint([Vector2i(64, 20), Vector2i(95, 20), Vector2i(64, 35), Vector2i(95, 35)], Terreno.SACOS)


func _roads() -> void:
	road(Vector2i(80, 36), Vector2i(80, 99))
	road(Vector2i(4, 60), Vector2i(155, 60))
	road(Vector2i(4, 86), Vector2i(80, 86))
	road(Vector2i(96, 14), Vector2i(154, 14))
	road(Vector2i(150, 14), Vector2i(150, 60))


func _enemies_layout() -> void:
	# sentinelas (8) em volta da estação e nos cruzamentos
	add_enemy(_px(80, 38), Vector2.DOWN)
	add_enemy(_px(66, 30), Vector2.LEFT)
	add_enemy(_px(94, 30), Vector2.RIGHT)
	add_enemy(_px(80, 18), Vector2.UP)
	add_enemy(_px(40, 62), Vector2.RIGHT)
	add_enemy(_px(122, 62), Vector2.LEFT)
	add_enemy(_px(60, 44), Vector2.DOWN)
	add_enemy(_px(104, 24), Vector2.RIGHT)
	# patrulhas (4) na neve aberta
	add_enemy(_px(30, 74), Vector2.RIGHT, "patrol", PackedVector2Array([_px(30, 74), _px(56, 74)]))
	add_enemy(_px(100, 50), Vector2.RIGHT, "patrol", PackedVector2Array([_px(100, 50), _px(130, 50)]))
	add_enemy(_px(70, 8), Vector2.RIGHT, "patrol", PackedVector2Array([_px(66, 8), _px(100, 8)]))
	add_enemy(_px(140, 40), Vector2.DOWN, "patrol", PackedVector2Array([_px(140, 40), _px(140, 56)]))
	# torre vigiando o sul da estação
	add_tower(_px(98, 40), Vector2(-1, 1).normalized())
