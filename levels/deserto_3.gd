extends MissionController
## Operação Portão de Pedra — deserto, entardecer. 160×100 tiles.
## Sudeste: inserção. Centro: ruínas de pedra com a cela dos prisioneiros no pátio.
## Noroeste: helicóptero. Um jipe roda pela estrada em volta do lado leste das ruínas.
## Rotas: trincheiras do sudeste até as ruínas; pela volta, arbustos e rochas a oeste.

const W := 160
const H := 100
const CELL := Vector2(86, 48)
## Laço do jipe (tiles): sobe a estrada que corta as ruínas e volta pelo leste.
const JEEP_LOOP := [Vector2(78.5, 20), Vector2(78.5, 74), Vector2(130.5, 74), Vector2(130.5, 20)]


func _build_level() -> void:
	def = load("res://data/missions/deserto_3.tres")
	ambient = Color(1.0, 0.86, 0.74)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5303
	var t := make_terrain(Vector2i(W, H), Terreno.AREIA)
	for y in H:
		for x in W:
			var n := sin(x * 0.17) * cos(y * 0.21) + sin((x + y) * 0.05)
			if n > 0.9:
				t.set_cell(Vector2i(x, y), 0, Terreno.AREIA_ESCURA)
			elif rng.randf() < 0.35:
				t.set_cell(Vector2i(x, y), 0, Terreno.AREIA2)
	_ruins(rng)
	_roads()
	_trenches()
	_rocks(rng)

	add_marker("Insercao", _px(140, 92))
	add_extraction(_px(14, 8))
	add_cell(_px(CELL.x, CELL.y), 2)

	_enemies_layout()
	_mines()
	_bushes(rng)


func _px(x: float, y: float) -> Vector2:
	return Vector2(x * 16.0 + 8.0, y * 16.0 + 8.0)


func _wall(from: Vector2i, to: Vector2i, gaps: Array, rng: RandomNumberGenerator) -> void:
	var d := (to - from).sign()
	var c := from
	while true:
		var open := false
		for g in gaps:
			if (d.x != 0 and c.x >= g.x and c.x <= g.y) or (d.y != 0 and c.y >= g.x and c.y <= g.y):
				open = true
		# pedaços desmoronados
		if not open and rng.randf() > 0.12:
			paint([c], Terreno.RUINA)
		if c == to:
			break
		c += d


func _ruins(rng: RandomNumberGenerator) -> void:
	paint_rect(Rect2i(57, 29, 47, 35), Terreno.AREIA_ESCURA)
	# muralha externa com portões
	_wall(Vector2i(56, 28), Vector2i(104, 28), [Vector2i(66, 69), Vector2i(77, 80), Vector2i(94, 96)], rng)
	_wall(Vector2i(56, 64), Vector2i(104, 64), [Vector2i(62, 65), Vector2i(77, 80), Vector2i(92, 95)], rng)
	_wall(Vector2i(56, 28), Vector2i(56, 64), [Vector2i(40, 44)], rng)
	_wall(Vector2i(104, 28), Vector2i(104, 64), [Vector2i(50, 54)], rng)
	# salas internas
	_wall(Vector2i(66, 34), Vector2i(66, 46), [Vector2i(39, 41)], rng)
	_wall(Vector2i(60, 54), Vector2i(74, 54), [Vector2i(67, 69)], rng)
	_wall(Vector2i(84, 38), Vector2i(100, 38), [Vector2i(90, 93)], rng)
	_wall(Vector2i(96, 42), Vector2i(96, 58), [Vector2i(48, 51)], rng)
	# colunas soltas
	for p in [Vector2i(70, 58), Vector2i(92, 44), Vector2i(92, 56), Vector2i(62, 36), Vector2i(100, 60)]:
		paint([p], Terreno.RUINA)


func _roads() -> void:
	for y in range(0, H):
		paint([Vector2i(78, y), Vector2i(79, y)], Terreno.ESTRADA)
	for x in range(79, 132):
		paint([Vector2i(x, 20), Vector2i(x, 74)], Terreno.ESTRADA)
	for y in range(20, 75):
		paint([Vector2i(130, y), Vector2i(131, y)], Terreno.ESTRADA)


func _trenches() -> void:
	var cells: Array = []
	# da inserção até o portão sul das ruínas
	for y in range(78, 92):
		cells.append(Vector2i(138 + int(sin(y * 0.3) * 1.5), y))
	for x in range(108, 139):
		cells.append(Vector2i(x, 78))
	for y in range(66, 79):
		cells.append(Vector2i(108, y))
	for x in range(94, 109):
		cells.append(Vector2i(x, 66))
	# a oeste das ruínas, na direção do helicóptero
	for y in range(22, 44):
		cells.append(Vector2i(46, y))
	for x in range(24, 47):
		cells.append(Vector2i(x, 22))
	paint(cells, Terreno.TRINCHEIRA)


func _rocks(rng: RandomNumberGenerator) -> void:
	var clusters := [
		Vector2i(30, 50), Vector2i(20, 70), Vector2i(40, 86), Vector2i(36, 12), Vector2i(60, 10),
		Vector2i(110, 10), Vector2i(146, 40), Vector2i(150, 64), Vector2i(116, 88), Vector2i(90, 88),
		Vector2i(14, 36), Vector2i(118, 50),
	]
	for c in clusters:
		for i in 6:
			paint([c + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-1, 1))], Terreno.ROCHA)


func _enemies_layout() -> void:
	# sentinelas (7)
	add_enemy(_px(CELL.x, CELL.y + 6), Vector2.DOWN)
	add_enemy(_px(72, 46), Vector2.RIGHT)
	add_enemy(_px(98, 34), Vector2.LEFT)
	add_enemy(_px(84, 68), Vector2.DOWN)
	add_enemy(_px(60, 24), Vector2.UP)
	add_enemy(_px(112, 50), Vector2.RIGHT)
	add_enemy(_px(50, 42), Vector2.LEFT)
	# patrulhas (5), fora das ruínas
	add_enemy(_px(40, 16), Vector2.RIGHT, "patrol", PackedVector2Array([_px(40, 16), _px(74, 16)]))
	add_enemy(_px(40, 80), Vector2.RIGHT, "patrol", PackedVector2Array([_px(40, 80), _px(74, 82)]))
	add_enemy(_px(140, 30), Vector2.DOWN, "patrol", PackedVector2Array([_px(140, 30), _px(142, 60)]))
	add_enemy(_px(30, 40), Vector2.DOWN, "patrol", PackedVector2Array([_px(30, 40), _px(36, 64)]))
	add_enemy(_px(20, 20), Vector2.RIGHT, "patrol", PackedVector2Array([_px(20, 20), _px(34, 14)]))
	# torres (2) em cantos opostos das ruínas
	add_tower(_px(52, 26), Vector2(1, 1).normalized())
	add_tower(_px(108, 67), Vector2(-1, -1).normalized())
	# ninho no pátio, de frente para a saída sul
	add_nest(_px(88, 59), Vector2.DOWN)
	# jipe de patrulha
	var route := PackedVector2Array()
	for p in JEEP_LOOP:
		route.append(_px(p.x, p.y))
	add_jeep(route)


func _mines() -> void:
	for p in [Vector2(118, 84), Vector2(121, 86), Vector2(124, 84), Vector2(120, 89), Vector2(124, 89), Vector2(127, 87)]:
		add_mine(_px(p.x, p.y))


func _bushes(rng: RandomNumberGenerator) -> void:
	var path := [Vector2(52, 60), Vector2(44, 52), Vector2(36, 40), Vector2(28, 28), Vector2(20, 14)]
	for i in path.size() - 1:
		for k in 5:
			var p: Vector2 = path[i].lerp(path[i + 1], k / 5.0) + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1, 1))
			add_bush(_px(p.x, p.y))
	for i in 36:
		var p := Vector2(rng.randf_range(4, 156), rng.randf_range(4, 96))
		if Rect2(54, 26, 52, 40).has_point(p):
			continue
		add_bush(_px(p.x, p.y))
	for p in [Vector2(134, 94), Vector2(146, 90), Vector2(8, 12), Vector2(22, 4)]:
		add_bush(_px(p.x, p.y))
