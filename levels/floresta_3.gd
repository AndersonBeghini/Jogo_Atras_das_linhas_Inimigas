extends FlorestaFase
## Operação Sino Calado — floresta, dia. 160×100 tiles.
## Um vilarejo ocupado no meio do campo: praça de terra, duas fileiras de casas e uma estrada
## em anel por onde passa um jipe. Os documentos estão na porta de uma casa da fileira norte.
## Civis andam pela praça e entre as casas. Sudoeste: inserção. Nordeste: helicóptero.

const CIVIS := ["res://assets/sprites/soldados/civil_a.png", "res://assets/sprites/soldados/civil_b.png"]


func _build_level() -> void:
	def = load("res://data/missions/floresta_3.tres")
	var rng := grass_field(9301)
	dirt_road(Vector2i(56, 34), Vector2i(104, 34))
	dirt_road(Vector2i(56, 72), Vector2i(104, 72))
	dirt_road(Vector2i(56, 34), Vector2i(56, 72))
	dirt_road(Vector2i(104, 34), Vector2i(104, 73))
	dirt_road(Vector2i(4, 52), Vector2i(55, 52))
	dirt_road(Vector2i(80, 74), Vector2i(80, 95))
	village(Rect2i(66, 44, 28, 14), [Vector2(69, 44), Vector2(75, 44), Vector2(81, 44), Vector2(87, 44),
		Vector2(69, 63), Vector2(75, 63), Vector2(81, 63), Vector2(87, 63)])
	# hortas
	paint_rect(Rect2i(60, 76, 8, 5), Terreno.TERRA)
	paint_rect(Rect2i(96, 24, 8, 5), Terreno.TERRA)

	add_marker("Insercao", _px(12, 90))
	add_extraction(_px(148, 10))
	add_collect(Vector2(1296, 724))

	_civilians()
	_enemies_layout()
	for p in [Vector2(130, 60), Vector2(134, 63), Vector2(126, 64)]:
		add_mine(_px(p.x, p.y))
	bushes(rng, Rect2i(58, 74, 12, 8), 8)
	bushes(rng, Rect2i(94, 22, 12, 8), 8)
	bushes(rng, Rect2i(4, 4, 50, 92), 45)
	bushes(rng, Rect2i(108, 4, 48, 92), 40)
	bushes(rng, Rect2i(58, 36, 46, 36), 10)


func _civilians() -> void:
	var routes := [
		[Vector2(1104, 722), Vector2(1104, 880)],
		[Vector2(1200, 722), Vector2(1392, 722)],
		[Vector2(1152, 1030), Vector2(1152, 900)],
		[Vector2(1344, 1030), Vector2(1344, 900)],
		[Vector2(1150, 800), Vector2(1440, 800)],
		[Vector2(1250, 880), Vector2(1250, 760), Vector2(1420, 760)],
	]
	for i in routes.size():
		var r := PackedVector2Array(routes[i])
		add_civilian(r[0], r, CIVIS[i % 2])


func _enemies_layout() -> void:
	# guardas nas ruas do vilarejo
	add_enemy(_px(64, 50), Vector2.RIGHT)
	add_enemy(_px(96, 50), Vector2.LEFT)
	add_enemy(_px(80, 59), Vector2.DOWN)
	add_enemy(_px(62, 40), Vector2.UP)
	add_enemy(_px(98, 66), Vector2.DOWN)
	# o jipe roda pela estrada em anel
	add_jeep(PackedVector2Array([Vector2(912, 560), Vector2(1680, 560), Vector2(1680, 1168), Vector2(912, 1168)]))
	# patrulhas por fora do anel
	add_enemy(_px(50, 30), Vector2.RIGHT, "patrol", PackedVector2Array([_px(50, 30), _px(110, 30)]))
	add_enemy(_px(50, 78), Vector2.RIGHT, "patrol", PackedVector2Array([_px(50, 78), _px(110, 78)]))
	add_enemy(_px(30, 58), Vector2.DOWN, "patrol", PackedVector2Array([_px(30, 58), _px(30, 82)]))
	# campo em volta
	add_tower(_px(40, 20), Vector2(1, 1).normalized())
	add_enemy(_px(120, 40), Vector2.LEFT)
	add_enemy(_px(132, 82), Vector2.LEFT)
	add_enemy(_px(20, 40), Vector2.DOWN)
	add_enemy(_px(140, 24), Vector2.DOWN)
