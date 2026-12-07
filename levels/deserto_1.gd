extends MissionController
## Operação Vento Seco — deserto, entardecer. 160×100 tiles.
## Sul: inserção. Centro-norte: antena de radar cercada de arame. Extremo norte: helicóptero.
## Rotas: trincheiras a oeste, dunas e arbustos a leste, caminho direto minado no meio.

const W := 160
const H := 100


func _build_level() -> void:
	def = load("res://data/missions/deserto_1.tres")
	ambient = Color(1.0, 0.86, 0.74)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4211
	var t := make_terrain(Vector2i(W, H), Terreno.AREIA)
	# variação da areia
	for y in H:
		for x in W:
			var n := sin(x * 0.21) * cos(y * 0.17) + sin((x + y) * 0.07)
			if n > 0.9:
				t.set_cell(Vector2i(x, y), 0, Terreno.AREIA_ESCURA)
			elif rng.randf() < 0.35:
				t.set_cell(Vector2i(x, y), 0, Terreno.AREIA2)
	# dunas a leste
	for y in range(45, 96):
		for x in range(100, 152):
			if fmod(x * 0.5 + sin(y * 0.3) * 3.0, 9.0) < 1.2:
				t.set_cell(Vector2i(x, y), 0, Terreno.DUNA)
	_trenches()
	_rocks(rng)
	_radar_compound()
	_road()

	add_marker("Insercao", _px(80, 93))
	add_extraction(_px(80, 4))
	add_objective("Antena", _px(80, 40))

	_enemies_layout()
	_mines()
	_bushes(rng)


func _px(x: float, y: float) -> Vector2:
	return Vector2(x * 16.0 + 8.0, y * 16.0 + 8.0)


func _trenches() -> void:
	# rota oeste: sobe do sul até perto do complexo do radar, com abrigos laterais
	var cells: Array = []
	for y in range(52, 92):
		cells.append(Vector2i(22 + int(sin(y * 0.25) * 2.0), y))
	for x in range(22, 46):
		cells.append(Vector2i(x, 52))
	for y in range(44, 53):
		cells.append(Vector2i(45, y))
	for x in range(45, 68):
		cells.append(Vector2i(x, 44))
	for y in range(70, 78):
		cells.append(Vector2i(30, y))
	paint(cells, Terreno.TRINCHEIRA)


func _rocks(rng: RandomNumberGenerator) -> void:
	var clusters := [
		Vector2i(34, 80), Vector2i(58, 84), Vector2i(64, 72), Vector2i(96, 82), Vector2i(116, 88),
		Vector2i(40, 62), Vector2i(98, 60), Vector2i(130, 52), Vector2i(26, 36), Vector2i(56, 30),
		Vector2i(106, 30), Vector2i(132, 24), Vector2i(40, 14), Vector2i(118, 12), Vector2i(66, 8),
		Vector2i(140, 70), Vector2i(12, 60), Vector2i(150, 40),
	]
	for c in clusters:
		for i in 6:
			var p: Vector2i = c + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-1, 1))
			paint([p], Terreno.ROCHA)
	# cristas longas que obrigam a contornar
	for x in range(50, 64):
		paint([Vector2i(x, 58)], Terreno.ROCHA)
	for x in range(96, 110):
		paint([Vector2i(x, 54)], Terreno.ROCHA)


func _radar_compound() -> void:
	paint_rect(Rect2i(74, 34, 13, 13), Terreno.PISO)
	# prédios de concreto (sólidos e opacos)
	paint_rect(Rect2i(70, 30, 3, 4), Terreno.CONCRETO)
	paint_rect(Rect2i(88, 30, 3, 4), Terreno.CONCRETO)
	paint_rect(Rect2i(88, 46, 4, 2), Terreno.CONCRETO)
	# sacos de areia nas quinas
	paint([Vector2i(73, 33), Vector2i(87, 33), Vector2i(73, 47), Vector2i(87, 47)], Terreno.SACOS)
	# cerca de arame farpado em volta da antena (passa, mas devagar e fazendo barulho)
	add_wire(_px(80, 35.5) - Vector2(0, 8), Vector2(160, 16))
	add_wire(_px(80, 45.5) - Vector2(0, 8), Vector2(160, 16))
	add_wire(_px(75, 40.5) - Vector2(8, 8), Vector2(16, 144))
	add_wire(_px(85, 40.5) - Vector2(-8, 8), Vector2(16, 144))


func _road() -> void:
	for y in range(6, 34):
		paint([Vector2i(79, y), Vector2i(80, y)], Terreno.ESTRADA)
	for x in range(81, 140):
		paint([Vector2i(x, 20)], Terreno.ESTRADA)


func _enemies_layout() -> void:
	# sentinelas (6)
	add_enemy(_px(80, 58), Vector2.DOWN)
	add_enemy(_px(40, 66), Vector2.RIGHT)
	add_enemy(_px(122, 64), Vector2.LEFT)
	add_enemy(_px(66, 38), Vector2.LEFT)
	add_enemy(_px(95, 38), Vector2.RIGHT)
	add_enemy(_px(80, 14), Vector2.DOWN)
	# patrulhas (3)
	add_enemy(_px(80, 10), Vector2.DOWN, "patrol", PackedVector2Array([_px(80, 10), _px(80, 31)]))
	add_enemy(_px(32, 70), Vector2.RIGHT, "patrol", PackedVector2Array([_px(32, 70), _px(47, 70), _px(47, 49)]))
	add_enemy(_px(112, 76), Vector2.RIGHT, "patrol", PackedVector2Array([_px(112, 76), _px(134, 62), _px(112, 50)]))
	# torres de vigia (2)
	add_tower(_px(52, 40), Vector2.DOWN)
	add_tower(_px(112, 40), Vector2.DOWN)
	# ninhos de metralhadora (2) e bunker (1)
	add_nest(_px(68, 52), Vector2(-0.4, 1).normalized())
	add_nest(_px(92, 25), Vector2.DOWN)
	add_bunker(_px(80, 50), Vector2.DOWN)


func _mines() -> void:
	# campo minado no caminho mais curto (meio)
	var pts := [
		Vector2(75, 64), Vector2(78, 66), Vector2(81, 64), Vector2(84, 66),
		Vector2(76, 69), Vector2(79, 71), Vector2(83, 69), Vector2(86, 71),
	]
	for p in pts:
		add_mine(_px(p.x, p.y))


func _bushes(rng: RandomNumberGenerator) -> void:
	# corredor de arbustos na rota leste
	var path := [Vector2(128, 90), Vector2(124, 80), Vector2(118, 70), Vector2(110, 62), Vector2(104, 52), Vector2(96, 46)]
	for i in path.size() - 1:
		for k in 5:
			var p: Vector2 = path[i].lerp(path[i + 1], k / 5.0) + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1, 1))
			add_bush(_px(p.x, p.y))
	# arbustos espalhados
	for i in 40:
		var p := Vector2(rng.randf_range(4, 156), rng.randf_range(4, 96))
		if p.distance_to(Vector2(80, 40)) < 10.0:
			continue
		add_bush(_px(p.x, p.y))
	# alguns perto da extração e da inserção
	for p in [Vector2(74, 8), Vector2(86, 9), Vector2(70, 90), Vector2(90, 88)]:
		add_bush(_px(p.x, p.y))
