extends MissionController
## Operação Água Funda — deserto, dia. 160×100 tiles.
## Sudoeste: inserção. Centro: oásis com água e palmeiras, contornado por uma estrada.
## Norte do oásis: acampamento de tendas; a pasta está na tenda do meio. Nordeste: helicóptero.
## Rotas: arbustos e rochas pelo oeste; a estrada em volta da água é a rota rápida e vigiada.

const W := 160
const H := 100
## Oásis: centro e raios (em tiles) da água.
const OASIS := Vector2(80, 54)
const WATER_R := Vector2(13, 8)
const ROAD_R := Vector2(22, 15)
const MAIN_TENT := Vector2(80, 33)


func _build_level() -> void:
	def = load("res://data/missions/deserto_2.tres")
	ambient = Color(1.0, 0.95, 0.85)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5202
	var t := make_terrain(Vector2i(W, H), Terreno.AREIA)
	for y in H:
		for x in W:
			var n := sin(x * 0.19) * cos(y * 0.23) + sin((x - y) * 0.06)
			if n > 0.95:
				t.set_cell(Vector2i(x, y), 0, Terreno.AREIA_ESCURA)
			elif rng.randf() < 0.35:
				t.set_cell(Vector2i(x, y), 0, Terreno.AREIA2)
	# dunas a leste e a oeste da inserção
	for y in range(60, 98):
		for x in range(110, 156):
			if fmod(x * 0.5 + sin(y * 0.27) * 3.0, 9.0) < 1.2:
				t.set_cell(Vector2i(x, y), 0, Terreno.DUNA)
	_oasis()
	_roads()
	_camp()
	_rocks(rng)

	add_marker("Insercao", _px(24, 92))
	add_extraction(_px(146, 8))
	add_collect(_px(MAIN_TENT.x, MAIN_TENT.y) + Vector2(0, -8))

	_enemies_layout()
	_mines()
	_palms()
	_bushes(rng)


func _px(x: float, y: float) -> Vector2:
	return Vector2(x * 16.0 + 8.0, y * 16.0 + 8.0)


## Distância normalizada ao centro do oásis numa elipse de raios r.
func _ell(x: int, y: int, r: Vector2) -> float:
	var dx := (x - OASIS.x) / r.x
	var dy := (y - OASIS.y) / r.y
	return sqrt(dx * dx + dy * dy)


func _oasis() -> void:
	var t := terrain()
	for y in range(int(OASIS.y - ROAD_R.y), int(OASIS.y + ROAD_R.y) + 1):
		for x in range(int(OASIS.x - ROAD_R.x), int(OASIS.x + ROAD_R.x) + 1):
			var d := _ell(x, y, WATER_R)
			if d <= 1.0:
				t.set_cell(Vector2i(x, y), 0, Terreno.AGUA)
			elif _ell(x, y, WATER_R + Vector2(4, 3)) <= 1.0:
				t.set_cell(Vector2i(x, y), 0, Terreno.GRAMA if (x + y) % 3 else Terreno.GRAMA2)


func _roads() -> void:
	var t := terrain()
	# anel em volta do oásis
	for y in range(int(OASIS.y - ROAD_R.y) - 1, int(OASIS.y + ROAD_R.y) + 2):
		for x in range(int(OASIS.x - ROAD_R.x) - 1, int(OASIS.x + ROAD_R.x) + 2):
			var d := _ell(x, y, ROAD_R)
			if d >= 0.94 and d <= 1.04:
				t.set_cell(Vector2i(x, y), 0, Terreno.ESTRADA)
	# do anel para o leste e para o norte (acampamento)
	for x in range(int(OASIS.x + ROAD_R.x), W):
		paint([Vector2i(x, int(OASIS.y))], Terreno.ESTRADA)
	for y in range(18, int(OASIS.y - ROAD_R.y) + 1):
		paint([Vector2i(80, y), Vector2i(81, y)], Terreno.ESTRADA)


func _camp() -> void:
	paint_rect(Rect2i(62, 22, 36, 14), Terreno.TERRA)
	for x in range(62, 98):
		paint([Vector2i(x, 36)], Terreno.ESTRADA)
	add_tent(_px(MAIN_TENT.x, MAIN_TENT.y))
	add_tent(_px(68, 27))
	add_tent(_px(92, 27))
	add_tent(_px(68, 33))
	add_tent(_px(92, 33))
	# depósito de concreto atrás das tendas (sólido e opaco)
	paint_rect(Rect2i(76, 22, 8, 3), Terreno.CONCRETO)
	paint([Vector2i(62, 22), Vector2i(97, 22), Vector2i(62, 35), Vector2i(97, 35)], Terreno.SACOS)


func _rocks(rng: RandomNumberGenerator) -> void:
	var clusters := [
		Vector2i(14, 70), Vector2i(30, 62), Vector2i(20, 44), Vector2i(36, 34), Vector2i(46, 78),
		Vector2i(50, 18), Vector2i(116, 32), Vector2i(130, 44), Vector2i(124, 76), Vector2i(140, 26),
		Vector2i(108, 88), Vector2i(64, 90), Vector2i(10, 20), Vector2i(150, 60),
	]
	for c in clusters:
		for i in 6:
			paint([c + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-1, 1))], Terreno.ROCHA)
	# crista que separa a inserção da estrada sul
	for x in range(40, 56):
		paint([Vector2i(x, 84)], Terreno.ROCHA)


func _ring_points(start_deg: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := deg_to_rad(start_deg + i * 360.0 / n)
		pts.append(_px(OASIS.x + cos(a) * ROAD_R.x, OASIS.y + sin(a) * ROAD_R.y))
	return pts


func _enemies_layout() -> void:
	# sentinelas (6)
	add_enemy(_px(80, 38), Vector2.DOWN)
	add_enemy(_px(60, 30), Vector2.LEFT)
	add_enemy(_px(100, 30), Vector2.RIGHT)
	add_enemy(_px(80, 19), Vector2.UP)
	add_enemy(_px(80, 71), Vector2.DOWN)
	add_enemy(_px(54, 64), Vector2(-1, 0.5).normalized())
	# patrulhas (5): duas na estrada do oásis, em sentidos opostos do anel
	add_enemy(_ring_points(0, 8)[0], Vector2.DOWN, "patrol", _ring_points(0, 8))
	var back := _ring_points(180, 8)
	back.reverse()
	add_enemy(back[0], Vector2.UP, "patrol", back)
	add_enemy(_px(40, 70), Vector2.UP, "patrol", PackedVector2Array([_px(40, 70), _px(42, 50), _px(56, 42)]))
	add_enemy(_px(120, 40), Vector2.UP, "patrol", PackedVector2Array([_px(120, 40), _px(128, 22), _px(110, 16), _px(128, 22)]))
	add_enemy(_px(124, 12), Vector2.LEFT, "patrol", PackedVector2Array([_px(124, 12), _px(100, 14)]))
	# torre de vigia (1) ao lado do acampamento
	add_tower(_px(104, 38), Vector2(-1, 1).normalized())


func _mines() -> void:
	# pequeno campo minado no atalho entre a inserção e a estrada sul
	for p in [Vector2(60, 76), Vector2(63, 78), Vector2(66, 76), Vector2(61, 80), Vector2(65, 81), Vector2(68, 79)]:
		add_mine(_px(p.x, p.y))


func _palms() -> void:
	for i in 16:
		var a := i * TAU / 16.0 + 0.2
		var p := Vector2(OASIS.x + cos(a) * (WATER_R.x + 2.2), OASIS.y + sin(a) * (WATER_R.y + 1.6))
		add_palm(_px(p.x, p.y))
	for p in [Vector2(70, 40), Vector2(91, 41), Vector2(58, 50), Vector2(104, 58)]:
		add_palm(_px(p.x, p.y))


func _bushes(rng: RandomNumberGenerator) -> void:
	# corredor de arbustos pelo oeste, da inserção até o acampamento
	var path := [Vector2(26, 88), Vector2(28, 74), Vector2(34, 58), Vector2(44, 44), Vector2(56, 36), Vector2(62, 26)]
	for i in path.size() - 1:
		for k in 5:
			var p: Vector2 = path[i].lerp(path[i + 1], k / 5.0) + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1, 1))
			add_bush(_px(p.x, p.y))
	for i in 36:
		var p := Vector2(rng.randf_range(4, 156), rng.randf_range(4, 96))
		if _ell(int(p.x), int(p.y), ROAD_R) < 1.1 or Rect2(60, 20, 40, 18).has_point(p):
			continue
		add_bush(_px(p.x, p.y))
	for p in [Vector2(140, 12), Vector2(152, 10), Vector2(18, 90), Vector2(30, 94)]:
		add_bush(_px(p.x, p.y))
