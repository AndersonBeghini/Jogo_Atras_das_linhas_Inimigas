extends MissionController
## Operação Brasa Negra — deserto, noite. 160×100 tiles.
## Norte: inserção. Centro: depósito de combustível cercado de arame, com três tanques.
## Sul: helicóptero, atrás de um campo minado. Dois jipes rodam pela estrada em volta do depósito.
## Rotas: trincheira a oeste até o depósito; a leste, dunas e arbustos.

const W := 160
const H := 100
## Depósito (tiles): retângulo do piso.
const DEPOT := Rect2i(64, 38, 33, 19)
## Estrada em volta do depósito (tiles), percorrida pelos jipes.
const RING := [Vector2(54.5, 30.5), Vector2(106.5, 30.5), Vector2(106.5, 64.5), Vector2(54.5, 64.5)]


func _build_level() -> void:
	def = load("res://data/missions/deserto_4.tres")
	ambient = Color(0.35, 0.38, 0.55)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5404
	var t := make_terrain(Vector2i(W, H), Terreno.AREIA)
	for y in H:
		for x in W:
			var n := sin(x * 0.23) * cos(y * 0.15) + sin((x + y) * 0.08)
			if n > 0.9:
				t.set_cell(Vector2i(x, y), 0, Terreno.AREIA_ESCURA)
			elif rng.randf() < 0.35:
				t.set_cell(Vector2i(x, y), 0, Terreno.AREIA2)
	for y in range(10, 90):
		for x in range(116, 156):
			if fmod(x * 0.5 + sin(y * 0.31) * 3.0, 9.0) < 1.2:
				t.set_cell(Vector2i(x, y), 0, Terreno.DUNA)
	_depot()
	_roads()
	_trenches()
	_rocks(rng)

	add_marker("Insercao", _px(80, 6))
	add_extraction(_px(80, 94))
	# dois tanques juntos (um explosivo bem colocado pega os dois) e um separado
	add_objective("Tanque1", _px(72, 46), &"tanque")
	add_objective("Tanque2", _px(74, 46), &"tanque")
	add_objective("Tanque3", _px(88, 50), &"tanque")

	_enemies_layout()
	_mines()
	_bushes(rng)


func _px(x: float, y: float) -> Vector2:
	return Vector2(x * 16.0 + 8.0, y * 16.0 + 8.0)


func _depot() -> void:
	paint_rect(DEPOT, Terreno.PISO)
	# prédios de concreto e sacos de areia
	paint_rect(Rect2i(66, 40, 4, 3), Terreno.CONCRETO)
	paint_rect(Rect2i(90, 40, 5, 3), Terreno.CONCRETO)
	paint_rect(Rect2i(80, 52, 4, 3), Terreno.CONCRETO)
	paint([Vector2i(64, 38), Vector2i(96, 38), Vector2i(64, 56), Vector2i(96, 56), Vector2i(79, 47), Vector2i(80, 47)], Terreno.SACOS)
	# cerca de arame em volta (uma fila de tiles fora do piso), com portão ao norte e ao sul (x 79–81)
	var x0 := DEPOT.position.x - 1
	var x1 := DEPOT.end.x
	var y0 := DEPOT.position.y - 1
	var y1 := DEPOT.end.y
	for y in [y0, y1]:
		_wire_tiles(Rect2i(x0, y, 79 - x0, 1))
		_wire_tiles(Rect2i(82, y, x1 + 1 - 82, 1))
	_wire_tiles(Rect2i(x0, y0 + 1, 1, y1 - y0 - 1))
	_wire_tiles(Rect2i(x1, y0 + 1, 1, y1 - y0 - 1))


## Arame cobrindo um retângulo de tiles (add_wire recebe o centro em pixels).
func _wire_tiles(r: Rect2i) -> void:
	var px_rect := Rect2(Vector2(r.position) * 16.0, Vector2(r.size) * 16.0)
	add_wire(px_rect.get_center(), px_rect.size)


func _roads() -> void:
	for x in range(54, 108):
		paint([Vector2i(x, 30), Vector2i(x, 31), Vector2i(x, 64), Vector2i(x, 65)], Terreno.ESTRADA)
	for y in range(30, 66):
		paint([Vector2i(54, y), Vector2i(55, y), Vector2i(106, y), Vector2i(107, y)], Terreno.ESTRADA)
	# entrada norte e saída sul
	for y in range(0, 30):
		paint([Vector2i(80, y), Vector2i(81, y)], Terreno.ESTRADA)
	for y in range(66, 82):
		paint([Vector2i(80, y), Vector2i(81, y)], Terreno.ESTRADA)


func _trenches() -> void:
	var cells: Array = []
	for y in range(8, 48):
		cells.append(Vector2i(40 + int(sin(y * 0.22) * 2.0), y))
	for x in range(40, 53):
		cells.append(Vector2i(x, 48))
	for y in range(48, 80):
		cells.append(Vector2i(34, y))
	for x in range(34, 41):
		cells.append(Vector2i(x, 48))
	paint(cells, Terreno.TRINCHEIRA)


func _rocks(rng: RandomNumberGenerator) -> void:
	var clusters := [
		Vector2i(20, 20), Vector2i(26, 60), Vector2i(14, 84), Vector2i(60, 12), Vector2i(100, 14),
		Vector2i(130, 20), Vector2i(140, 50), Vector2i(124, 80), Vector2i(60, 84), Vector2i(100, 84),
		Vector2i(48, 72), Vector2i(112, 44),
	]
	for c in clusters:
		for i in 6:
			paint([c + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-1, 1))], Terreno.ROCHA)


func _ring_route(start: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in RING.size():
		var p: Vector2 = RING[(start + i) % RING.size()]
		pts.append(_px(p.x, p.y))
	return pts


func _enemies_layout() -> void:
	# sentinelas (6)
	add_enemy(_px(80, 36), Vector2.UP)
	add_enemy(_px(80, 58), Vector2.DOWN)
	add_enemy(_px(70, 49), Vector2.LEFT)
	add_enemy(_px(92, 46), Vector2.RIGHT)
	add_enemy(_px(80, 20), Vector2.UP)
	add_enemy(_px(80, 72), Vector2.DOWN)
	# patrulhas (6)
	add_enemy(_px(30, 20), Vector2.DOWN, "patrol", PackedVector2Array([_px(30, 20), _px(30, 44)]))
	add_enemy(_px(120, 30), Vector2.DOWN, "patrol", PackedVector2Array([_px(120, 30), _px(124, 60)]))
	add_enemy(_px(60, 76), Vector2.RIGHT, "patrol", PackedVector2Array([_px(60, 76), _px(74, 76)]))
	add_enemy(_px(100, 76), Vector2.LEFT, "patrol", PackedVector2Array([_px(100, 76), _px(88, 76)]))
	add_enemy(_px(66, 22), Vector2.RIGHT, "patrol", PackedVector2Array([_px(66, 22), _px(96, 22)]))
	add_enemy(_px(70, 56), Vector2.RIGHT, "patrol", PackedVector2Array([_px(70, 56), _px(94, 56)]))
	# torres (2)
	add_tower(_px(58, 34), Vector2(1, 1).normalized())
	add_tower(_px(103, 60), Vector2(-1, -1).normalized())
	# ninhos (2) e bunkers (2)
	add_nest(_px(61, 46), Vector2.LEFT)
	add_nest(_px(100, 50), Vector2.RIGHT)
	add_bunker(_px(80, 27), Vector2.UP)
	add_bunker(_px(80, 68), Vector2.DOWN)
	# jipes (2) na estrada em volta do depósito, em lados opostos
	add_jeep(_ring_route(0))
	add_jeep(_ring_route(2))


func _mines() -> void:
	# campo minado entre o depósito e o helicóptero; a estrada do meio também tem minas
	for y in range(78, 88, 3):
		for x in range(66, 96, 4):
			add_mine(_px(x + (y % 2) * 2, y))


func _bushes(rng: RandomNumberGenerator) -> void:
	var path := [Vector2(126, 8), Vector2(120, 24), Vector2(114, 40), Vector2(112, 56), Vector2(116, 72), Vector2(104, 90)]
	for i in path.size() - 1:
		for k in 5:
			var p: Vector2 = path[i].lerp(path[i + 1], k / 5.0) + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1, 1))
			add_bush(_px(p.x, p.y))
	for i in 34:
		var p := Vector2(rng.randf_range(4, 156), rng.randf_range(4, 96))
		if Rect2(52, 28, 58, 40).has_point(p):
			continue
		add_bush(_px(p.x, p.y))
	for p in [Vector2(72, 92), Vector2(88, 93), Vector2(70, 6), Vector2(90, 8)]:
		add_bush(_px(p.x, p.y))
