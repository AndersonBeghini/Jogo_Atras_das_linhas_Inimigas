extends FlorestaFase
## Operação Copa Escura — floresta, dia. 160×100 tiles.
## Mata fechada cobre quase todo o mapa. No meio, numa clareira, um acampamento com o piloto
## abatido preso numa cela. Trilhas de terra levam à clareira pelos quatro lados e um riacho
## corta a mata a oeste (com um vau na trilha). Sudoeste: inserção. Nordeste: helicóptero.

const CELL := Vector2(80, 48)


func _build_level() -> void:
	def = load("res://data/missions/floresta_2.tres")
	var rng := grass_field(9201)
	dirt_road(Vector2i(4, 50), Vector2i(67, 50))
	dirt_road(Vector2i(92, 50), Vector2i(155, 50))
	dirt_road(Vector2i(80, 4), Vector2i(80, 38))
	dirt_road(Vector2i(80, 62), Vector2i(80, 95))
	river([Vector2(40, 0), Vector2(36, 30), Vector2(42, 60), Vector2(38, 99)], 3)
	ford(Rect2i(32, 48, 14, 6))

	add_marker("Insercao", _px(4, 96))
	add_extraction(_px(154, 3))
	add_cell(_px(CELL.x, CELL.y), 1, "res://assets/sprites/soldados/piloto.png")
	add_tent(_px(72, 42))
	add_tent(_px(88, 42))
	add_tent(_px(72, 58))

	_enemies_layout()
	for p in [Vector2(64, 40), Vector2(96, 60), Vector2(66, 60)]:
		add_mine(_px(p.x, p.y))
	forest(Rect2i(8, 8, 60, 86), rng)
	forest(Rect2i(92, 8, 60, 86), rng)
	forest(Rect2i(68, 8, 24, 30), rng)
	forest(Rect2i(68, 62, 24, 32), rng)
	bushes(rng, Rect2i(68, 38, 24, 24), 10)
	bushes(rng, Rect2i(0, 94, 60, 6), 8)


func _enemies_layout() -> void:
	# acampamento na clareira
	add_enemy(_px(75, 47), Vector2.LEFT)
	add_enemy(_px(85, 47), Vector2.RIGHT)
	add_enemy(_px(80, 56), Vector2.DOWN)
	add_enemy(_px(84, 40), Vector2.UP)
	add_tower(_px(89, 58), Vector2(1, 1).normalized())
	# patrulhas nas trilhas (o vau é andável)
	add_enemy(_px(12, 50), Vector2.RIGHT, "patrol", PackedVector2Array([Vector2(200, 816), Vector2(1000, 816)]))
	add_enemy(_px(96, 50), Vector2.RIGHT, "patrol", PackedVector2Array([Vector2(1560, 816), Vector2(2400, 816)]))
	add_enemy(_px(80, 8), Vector2.DOWN, "patrol", PackedVector2Array([Vector2(1296, 140), Vector2(1296, 580)]))
	add_enemy(_px(80, 66), Vector2.DOWN, "patrol", PackedVector2Array([Vector2(1296, 1060), Vector2(1296, 1480)]))
	# patrulhas e sentinelas dentro da mata
	add_enemy(_px(46, 20), Vector2.RIGHT, "patrol", PackedVector2Array([_px(46, 20), _px(64, 20)]))
	add_enemy(_px(110, 24), Vector2.RIGHT, "patrol", PackedVector2Array([_px(110, 24), _px(140, 24)]))
	add_enemy(_px(110, 76), Vector2.RIGHT, "patrol", PackedVector2Array([_px(110, 76), _px(140, 76)]))
	add_enemy(_px(14, 70), Vector2.RIGHT, "patrol", PackedVector2Array([_px(14, 70), _px(30, 70)]))
	add_enemy(_px(52, 82), Vector2.LEFT)
	add_enemy(_px(122, 40), Vector2.DOWN)
	add_enemy(_px(132, 64), Vector2.LEFT)
	add_enemy(_px(24, 30), Vector2.RIGHT)
	add_enemy(_px(60, 90), Vector2.UP)
