extends FlorestaFase
## Operação Fogo no Rio — floresta, noite. 160×100 tiles.
## Oeste: um vilarejo com civis na estrada e a mata fechada ao sul. Um rio corta o mapa;
## a estrada o atravessa por uma ponte vigiada (comum, não explode) e há um vau ao sul.
## Leste: o depósito de combustível com três tanques, bunker, ninhos e torres.
## Sudoeste: inserção. Sudeste: helicóptero.


func _build_level() -> void:
	def = load("res://data/missions/floresta_4.tres")
	ambient = Color(0.35, 0.38, 0.55)
	var rng := grass_field(9401)
	dirt_road(Vector2i(4, 30), Vector2i(150, 30))
	dirt_road(Vector2i(40, 32), Vector2i(40, 95))
	dirt_road(Vector2i(132, 44), Vector2i(132, 90))
	river([Vector2(104, 0), Vector2(100, 30), Vector2(106, 60), Vector2(102, 99)])
	plain_bridge(Rect2i(94, 30, 14, 2))
	ford(Rect2i(96, 78, 16, 4))
	_depot()
	village(Rect2i(30, 16, 20, 10), [Vector2(33, 16), Vector2(39, 16), Vector2(45, 16), Vector2(33, 29), Vector2(45, 29)])

	add_marker("Insercao", _px(6, 95))
	add_extraction(_px(150, 92))
	add_objective("Tanque1", _px(124, 20), &"tanque_combustivel")
	add_objective("Tanque2", _px(140, 20), &"tanque_combustivel")
	add_objective("Tanque3", _px(132, 37), &"tanque_combustivel")

	_civilians()
	_enemies_layout()
	for p in [Vector2(126, 54), Vector2(130, 56), Vector2(140, 55)]:
		add_mine(_px(p.x, p.y))
	forest(Rect2i(14, 40, 76, 52), rng)
	bushes(rng, Rect2i(4, 4, 90, 34), 30)
	bushes(rng, Rect2i(110, 46, 46, 50), 30)
	bushes(rng, Rect2i(4, 40, 10, 50), 8)


## Depósito: piso cercado por sacos de areia, com entradas a oeste (estrada), norte e sul.
func _depot() -> void:
	paint_rect(Rect2i(116, 14, 34, 30), Terreno.PISO)
	for x in range(116, 150):
		if x < 129 or x > 135:
			paint([Vector2i(x, 14), Vector2i(x, 43)], Terreno.SACOS)
	for y in range(14, 44):
		if y < 28 or y > 33:
			paint([Vector2i(116, y)], Terreno.SACOS)
		paint([Vector2i(149, y)], Terreno.SACOS)


func _civilians() -> void:
	var routes := [
		[Vector2(528, 280), Vector2(528, 400)],
		[Vector2(600, 300), Vector2(780, 300)],
		[Vector2(720, 280), Vector2(720, 400)],
		[Vector2(640, 380), Vector2(560, 350), Vector2(700, 350)],
	]
	var sheets := ["res://assets/sprites/soldados/civil_a.png", "res://assets/sprites/soldados/civil_b.png"]
	for i in routes.size():
		var r := PackedVector2Array(routes[i])
		add_civilian(r[0], r, sheets[i % 2])


func _enemies_layout() -> void:
	# depósito
	add_bunker(_px(120, 25), Vector2.LEFT)
	add_nest(_px(114, 35), Vector2.LEFT)
	add_nest(_px(146, 38), Vector2.DOWN)
	add_tower(_px(146, 11), Vector2(-1, 1).normalized())
	add_tower(_px(112, 50), Vector2.LEFT)
	add_enemy(_px(128, 27), Vector2.LEFT)
	add_enemy(_px(138, 28), Vector2.RIGHT)
	add_enemy(_px(132, 41), Vector2.DOWN)
	add_enemy(_px(110, 27), Vector2.LEFT)
	add_jeep(PackedVector2Array([_px(110, 8), _px(155, 8), _px(155, 48), _px(110, 48)]))
	# margem leste e vau
	add_enemy(_px(110, 58), Vector2.DOWN, "patrol", PackedVector2Array([_px(110, 58), _px(110, 90)]))
	add_enemy(_px(114, 82), Vector2.LEFT)
	# vilarejo e estrada oeste
	add_enemy(_px(52, 22), Vector2.LEFT)
	add_enemy(_px(28, 20), Vector2.RIGHT)
	add_enemy(_px(88, 28), Vector2.RIGHT)
	add_enemy(_px(8, 31), Vector2.RIGHT, "patrol", PackedVector2Array([Vector2(128, 496), Vector2(1440, 496)]))
	add_jeep(PackedVector2Array([Vector2(328, 496), Vector2(1400, 496)]))
	# mata
	add_enemy(_px(30, 60), Vector2.RIGHT, "patrol", PackedVector2Array([_px(30, 60), _px(60, 60)]))
	add_enemy(_px(70, 50), Vector2.DOWN, "patrol", PackedVector2Array([_px(70, 50), _px(70, 85)]))
	add_enemy(_px(52, 76), Vector2.LEFT)
	add_enemy(_px(80, 90), Vector2.UP)
	add_enemy(_px(24, 86), Vector2.RIGHT)
