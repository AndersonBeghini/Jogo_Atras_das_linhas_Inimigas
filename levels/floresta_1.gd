extends FlorestaFase
## Operação Correnteza — floresta, dia. 160×100 tiles.
## Um rio corta o mapa de norte a sul. A estrada de terra o atravessa por uma ponte de
## madeira vigiada (ninho em cada cabeceira) e um jipe patrulha pelos dois lados.
## Oeste: inserção. Leste: helicóptero. Ao sul, um vau raso e exposto; em qualquer trecho dá
## para atravessar nadando.

const BRIDGE := Rect2i(77, 48, 6, 2)


func _build_level() -> void:
	def = load("res://data/missions/floresta_1.tres")
	var rng := grass_field(9101)
	dirt_road(Vector2i(4, 48), Vector2i(155, 48))
	dirt_road(Vector2i(130, 14), Vector2i(130, 48))
	river([Vector2(78, 0), Vector2(74, 24), Vector2(80, 40), Vector2(80, 58), Vector2(84, 80), Vector2(80, 99)])
	ford(Rect2i(74, 86, 16, 4))
	add_bridge(BRIDGE)
	paint_rect(Rect2i(24, 70, 3, 2), Terreno.ROCHA)
	paint_rect(Rect2i(112, 66, 2, 3), Terreno.ROCHA)
	paint_rect(Rect2i(46, 20, 3, 2), Terreno.ROCHA)

	add_marker("Insercao", _px(14, 82))
	add_extraction(_px(146, 12))

	_enemies_layout()
	for p in [Vector2(102, 30), Vector2(106, 33), Vector2(110, 29)]:
		add_mine(_px(p.x, p.y))
	bushes(rng, Rect2i(4, 4, 64, 92), 55)
	bushes(rng, Rect2i(90, 4, 66, 92), 50)


func _enemies_layout() -> void:
	# ninhos nas cabeceiras da ponte
	add_nest(_px(73, 45), Vector2.LEFT)
	add_nest(_px(87, 52), Vector2.RIGHT)
	# o jipe vai e volta pela estrada, passando pela ponte
	add_jeep(PackedVector2Array([Vector2(640, 784), Vector2(2080, 784)]))
	# sentinelas (7)
	add_enemy(_px(74, 52), Vector2.LEFT)
	add_enemy(_px(86, 45), Vector2.RIGHT)
	add_enemy(_px(72, 90), Vector2.RIGHT)
	add_enemy(_px(30, 40), Vector2.RIGHT)
	add_enemy(_px(112, 40), Vector2.DOWN)
	add_enemy(_px(128, 62), Vector2.LEFT)
	add_enemy(_px(138, 20), Vector2.LEFT)
	# patrulhas (3) nas margens e no campo
	add_enemy(_px(66, 8), Vector2.DOWN, "patrol", PackedVector2Array([_px(66, 8), _px(66, 44)]))
	add_enemy(_px(96, 56), Vector2.DOWN, "patrol", PackedVector2Array([_px(96, 56), _px(96, 92)]))
	add_enemy(_px(36, 66), Vector2.RIGHT, "patrol", PackedVector2Array([_px(36, 66), _px(62, 66)]))
	# torre vigiando o vau
	add_tower(_px(94, 82), Vector2(-1, 0.4).normalized())
