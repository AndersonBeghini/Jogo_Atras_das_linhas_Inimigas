extends ArticoFase
## Operação Agulha Verde — ártico, fim de tarde. 160×100 tiles.
## Pinheiral fechado em quase todo o mapa. Leste: acampamento em clareira de neve batida,
## com barracas e a cela do cientista. Centro: lago congelado (rota sem rastro, mas exposta),
## ligado à inserção por um riacho congelado. Sudoeste: inserção. Noroeste: helicóptero.

const CELL := Vector2(116, 40)
## Laço do jipe em volta do acampamento (tiles).
const RING := [Vector2(94.5, 22.5), Vector2(131.5, 22.5), Vector2(131.5, 50.5), Vector2(94.5, 50.5)]


func _build_level() -> void:
	def = load("res://data/missions/artico_3.tres")
	ambient = Color(0.9, 0.88, 0.95)
	var rng := snow_field(7303)
	ice(Vector2i(64, 62), 18, 10)
	frozen_creek([Vector2(8, 82), Vector2(24, 78), Vector2(40, 70), Vector2(48, 66)])
	frozen_creek([Vector2(80, 56), Vector2(90, 48), Vector2(96, 44)])
	_camp()
	_roads()
	rocks(rng, [Vector2i(30, 50), Vector2i(50, 86), Vector2i(92, 84), Vector2i(142, 18), Vector2i(148, 72),
		Vector2i(20, 30), Vector2i(70, 12), Vector2i(40, 20)])

	add_marker("Insercao", _px(10, 92))
	add_extraction(_px(12, 8))
	add_cell(_px(CELL.x, CELL.y), 1, "res://assets/sprites/soldados/cientista.png")
	add_tent(_px(104, 32))
	add_tent(_px(122, 30))
	add_tent(_px(104, 44))

	_enemies_layout()
	for p in [Vector2(30, 14), Vector2(33, 12), Vector2(36, 15), Vector2(27, 17)]:
		add_mine(_px(p.x, p.y))
	# pinheiral fechado
	pine_grove(rng, Rect2i(2, 2, 92, 46), 110)
	pine_grove(rng, Rect2i(2, 48, 44, 50), 50)
	pine_grove(rng, Rect2i(84, 52, 74, 46), 60)
	pine_grove(rng, Rect2i(134, 2, 24, 50), 30)


func _camp() -> void:
	paint_rect(Rect2i(98, 26, 30, 22), Terreno.NEVE_PISADA)
	paint([Vector2i(110, 36), Vector2i(111, 36), Vector2i(124, 44), Vector2i(125, 44)], Terreno.SACOS)


func _roads() -> void:
	road(Vector2i(94, 22), Vector2i(132, 22))
	road(Vector2i(94, 50), Vector2i(132, 50))
	road(Vector2i(94, 22), Vector2i(94, 51))
	road(Vector2i(131, 22), Vector2i(131, 51))
	# estrada de abastecimento vindo do sul
	road(Vector2i(112, 51), Vector2i(112, 99))


func _enemies_layout() -> void:
	# sentinelas (7) no acampamento e nas margens do lago
	add_enemy(_px(CELL.x, CELL.y + 5), Vector2.DOWN)
	add_enemy(_px(126, 36), Vector2.RIGHT)
	add_enemy(_px(100, 38), Vector2.LEFT)
	add_enemy(_px(114, 28), Vector2.UP)
	add_enemy(_px(86, 40), Vector2.LEFT)
	add_enemy(_px(70, 30), Vector2.DOWN)
	add_enemy(_px(40, 42), Vector2.RIGHT)
	# patrulhas (4): uma atravessa o lago
	add_enemy(_px(52, 60), Vector2.RIGHT, "patrol", PackedVector2Array([_px(52, 60), _px(76, 64)]))
	add_enemy(_px(30, 26), Vector2.RIGHT, "patrol", PackedVector2Array([_px(30, 26), _px(60, 24)]))
	add_enemy(_px(140, 60), Vector2.DOWN, "patrol", PackedVector2Array([_px(140, 60), _px(140, 84)]))
	add_enemy(_px(84, 76), Vector2.DOWN, "patrol", PackedVector2Array([_px(84, 76), _px(84, 92)]))
	# torre no canto do acampamento e ninho de frente para a estrada do sul
	add_tower(_px(97, 25), Vector2(-1, 1).normalized())
	add_nest(_px(114, 48), Vector2.DOWN)
	add_jeep(loop_px(RING, 0))
