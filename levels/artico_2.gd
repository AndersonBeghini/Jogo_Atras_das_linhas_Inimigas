extends ArticoFase
## Operação Asa Partida — ártico, dia. 160×100 tiles.
## Centro: pista de pouso (piso) com dois aviões estacionados, hangares ao norte.
## Uma estrada de neve batida contorna a pista; dois jipes rodam por ela.
## Sudoeste: inserção. Nordeste: helicóptero, atrás de um campo minado.

## Laço da estrada em volta da pista (tiles, no meio da estrada).
const RING := [Vector2(20.5, 28.5), Vector2(139.5, 28.5), Vector2(139.5, 58.5), Vector2(20.5, 58.5)]


func _build_level() -> void:
	def = load("res://data/missions/artico_2.tres")
	ambient = Color(0.92, 0.95, 1.0)
	var rng := snow_field(7202)
	_airfield()
	_roads()
	ice(Vector2i(34, 78), 9, 5)
	rocks(rng, [Vector2i(10, 32), Vector2i(30, 86), Vector2i(84, 80), Vector2i(120, 86), Vector2i(152, 72),
		Vector2i(60, 12), Vector2i(100, 10), Vector2i(10, 60)])

	add_marker("Insercao", _px(12, 90))
	add_extraction(_px(148, 6))
	add_objective("Aviao1", _px(66, 48), &"aviao_pista")
	add_objective("Aviao2", _px(98, 48), &"aviao_pista")

	_enemies_layout()
	for p in [Vector2(136, 14), Vector2(139, 16), Vector2(142, 13), Vector2(138, 19), Vector2(145, 18), Vector2(133, 17)]:
		add_mine(_px(p.x, p.y))
	pine_grove(rng, Rect2i(2, 62, 56, 34), 40)
	pine_grove(rng, Rect2i(64, 64, 92, 32), 45)
	pine_grove(rng, Rect2i(2, 2, 52, 24), 30)
	pine_grove(rng, Rect2i(104, 2, 26, 24), 18)


func _airfield() -> void:
	# pátio e pista de concreto liso (não marcam pegadas)
	paint_rect(Rect2i(36, 38, 90, 6), Terreno.PISO)
	paint_rect(Rect2i(24, 44, 112, 8), Terreno.PISO)
	# hangares e prédio de controle
	paint_rect(Rect2i(40, 32, 10, 6), Terreno.CONCRETO)
	paint_rect(Rect2i(110, 32, 10, 6), Terreno.CONCRETO)
	paint_rect(Rect2i(76, 34, 8, 4), Terreno.CONCRETO)
	paint([Vector2i(56, 42), Vector2i(57, 42), Vector2i(104, 42), Vector2i(105, 42)], Terreno.SACOS)


func _roads() -> void:
	road(Vector2i(20, 28), Vector2i(140, 28))
	road(Vector2i(20, 58), Vector2i(140, 58))
	road(Vector2i(20, 28), Vector2i(20, 59))
	road(Vector2i(139, 28), Vector2i(139, 59))
	# da inserção até a pista
	road(Vector2i(4, 90), Vector2i(60, 90))
	road(Vector2i(60, 60), Vector2i(60, 90))


func _enemies_layout() -> void:
	# sentinelas (8) em volta dos aviões e dos hangares
	add_enemy(_px(66, 54), Vector2.UP)
	add_enemy(_px(98, 54), Vector2.UP)
	add_enemy(_px(66, 42), Vector2.DOWN)
	add_enemy(_px(98, 42), Vector2.DOWN)
	add_enemy(_px(45, 40), Vector2.RIGHT)
	add_enemy(_px(115, 40), Vector2.LEFT)
	add_enemy(_px(80, 62), Vector2.DOWN)
	add_enemy(_px(130, 24), Vector2.UP)
	# patrulhas (4)
	add_enemy(_px(30, 70), Vector2.RIGHT, "patrol", PackedVector2Array([_px(30, 70), _px(52, 70)]))
	add_enemy(_px(90, 70), Vector2.RIGHT, "patrol", PackedVector2Array([_px(90, 70), _px(130, 70)]))
	add_enemy(_px(60, 20), Vector2.RIGHT, "patrol", PackedVector2Array([_px(60, 20), _px(100, 20)]))
	add_enemy(_px(148, 30), Vector2.DOWN, "patrol", PackedVector2Array([_px(148, 30), _px(148, 56)]))
	# torres: no pátio e no canto sudeste
	add_tower(_px(88, 40), Vector2(0, 1))
	add_tower(_px(130, 54), Vector2(-1, -1).normalized())
	# ninhos nas pontas da pista
	add_nest(_px(30, 48), Vector2.RIGHT)
	add_nest(_px(128, 48), Vector2.LEFT)
	add_nest(_px(60, 56), Vector2.DOWN)
	# dois jipes no laço, em lados opostos
	add_jeep(loop_px(RING, 0))
	add_jeep(loop_px(RING, 2))
