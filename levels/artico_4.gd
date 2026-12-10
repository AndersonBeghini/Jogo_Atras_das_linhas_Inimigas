extends ArticoFase
## Operação Véu Branco — ártico, noite com nevasca. 160×100 tiles.
## Centro: base cercada por muro de concreto, com portões nos quatro lados e três geradores
## (dois juntos, um afastado). Dois jipes rodam pela estrada em volta do muro.
## Norte: inserção. Sul: helicóptero, depois de um campo minado.
## Rotas: trincheira a oeste até o portão oeste; a leste, pinheiral e rochas.

const BASE := Rect2i(56, 34, 49, 29)
const RING := [Vector2(50.5, 28.5), Vector2(109.5, 28.5), Vector2(109.5, 67.5), Vector2(50.5, 67.5)]


func _build_level() -> void:
	def = load("res://data/missions/artico_4.tres")
	ambient = Color(0.32, 0.36, 0.52)
	snowfall = true
	var rng := snow_field(7404)
	_base()
	_roads()
	_trenches()
	rocks(rng, [Vector2i(20, 62), Vector2i(140, 30), Vector2i(132, 88), Vector2i(30, 90), Vector2i(148, 60),
		Vector2i(10, 30), Vector2i(124, 12)])

	add_marker("Insercao", _px(80, 6))
	add_extraction(_px(80, 94))
	# dois geradores juntos (um explosivo bem colocado pega os dois) e um afastado
	add_objective("Gerador1", _px(70, 46), &"gerador")
	add_objective("Gerador2", _px(72, 46), &"gerador")
	add_objective("Gerador3", _px(94, 55), &"gerador")

	_enemies_layout()
	for p in [Vector2(72, 86), Vector2(75, 88), Vector2(78, 85), Vector2(82, 88), Vector2(85, 85), Vector2(88, 88), Vector2(69, 89), Vector2(91, 90)]:
		add_mine(_px(p.x, p.y))
	pine_grove(rng, Rect2i(112, 4, 46, 92), 60)
	pine_grove(rng, Rect2i(2, 52, 46, 46), 40)
	pine_grove(rng, Rect2i(26, 2, 22, 24), 14)
	pine_grove(rng, Rect2i(56, 72, 48, 10), 10)


func _base() -> void:
	paint_rect(BASE, Terreno.PISO)
	var walls: Array = []
	for x in range(BASE.position.x, BASE.end.x):
		if x < 78 or x > 81:  # portões norte e sul
			walls.append(Vector2i(x, BASE.position.y))
			walls.append(Vector2i(x, BASE.end.y - 1))
	for y in range(BASE.position.y, BASE.end.y):
		if y < 46 or y > 49:  # portões oeste e leste
			walls.append(Vector2i(BASE.position.x, y))
			walls.append(Vector2i(BASE.end.x - 1, y))
	paint(walls, Terreno.CONCRETO)
	# depósitos e sacos de areia por dentro
	paint_rect(Rect2i(86, 38, 8, 4), Terreno.CONCRETO)
	paint_rect(Rect2i(62, 54, 6, 4), Terreno.CONCRETO)
	paint([Vector2i(72, 37), Vector2i(88, 59)], Terreno.SACOS)


func _roads() -> void:
	road(Vector2i(50, 28), Vector2i(110, 28))
	road(Vector2i(50, 67), Vector2i(110, 67))
	road(Vector2i(50, 28), Vector2i(50, 68))
	road(Vector2i(109, 28), Vector2i(109, 68))
	road(Vector2i(79, 10), Vector2i(79, 28))
	road(Vector2i(79, 68), Vector2i(79, 80))


func _trenches() -> void:
	var cells: Array = []
	for y in range(8, 48):
		cells.append(Vector2i(20 + int(sin(y * 0.25) * 1.5), y))
	for x in range(21, 49):
		cells.append(Vector2i(x, 47))
	paint(cells, Terreno.TRINCHEIRA)


func _enemies_layout() -> void:
	# sentinelas (6)
	add_enemy(_px(80, 40), Vector2.UP)
	add_enemy(_px(66, 50), Vector2.DOWN)
	add_enemy(_px(90, 44), Vector2.RIGHT)
	add_enemy(_px(80, 72), Vector2.DOWN)
	add_enemy(_px(40, 50), Vector2.LEFT)
	add_enemy(_px(122, 48), Vector2.RIGHT)
	# patrulhas (4)
	add_enemy(_px(30, 20), Vector2.RIGHT, "patrol", PackedVector2Array([_px(30, 20), _px(46, 20)]))
	add_enemy(_px(96, 16), Vector2.RIGHT, "patrol", PackedVector2Array([_px(96, 16), _px(130, 16)]))
	add_enemy(_px(30, 76), Vector2.RIGHT, "patrol", PackedVector2Array([_px(30, 76), _px(60, 78)]))
	add_enemy(_px(100, 78), Vector2.RIGHT, "patrol", PackedVector2Array([_px(100, 78), _px(130, 76)]))
	# bunkers de frente para os portões norte e sul, ninhos nos portões oeste e leste
	add_bunker(_px(84, 37), Vector2.UP)
	add_bunker(_px(75, 60), Vector2.DOWN)
	add_nest(_px(59, 48), Vector2.LEFT)
	add_nest(_px(101, 48), Vector2.RIGHT)
	# torres em cantos opostos, fora do muro
	add_tower(_px(54, 32), Vector2(1, 1).normalized())
	add_tower(_px(106, 64), Vector2(-1, -1).normalized())
	add_jeep(loop_px(RING, 0))
	add_jeep(loop_px(RING, 2))
