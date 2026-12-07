extends MissionController
## Campo de Treinamento: estações em sequência, da esquerda para a direita, sem tempo.

const W := 60
const H := 40

var _checkpoint := Vector2.ZERO


func _build_level() -> void:
	def = load("res://data/missions/treino.tres")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var t := make_terrain(Vector2i(W, H), Terreno.GRAMA)
	for y in H:
		for x in W:
			if rng.randf() < 0.3:
				t.set_cell(Vector2i(x, y), 0, Terreno.GRAMA2)
	# moldura de rochas
	for x in W:
		paint([Vector2i(x, 0), Vector2i(x, H - 1)], Terreno.ROCHA)
	for y in H:
		paint([Vector2i(0, y), Vector2i(W - 1, y)], Terreno.ROCHA)
	# trilha de terra ligando as estações
	for x in range(2, 58):
		paint([Vector2i(x, 30)], Terreno.TERRA)

	add_marker("Insercao", _px(4, 30))
	_checkpoint = _px(4, 30)

	# 1. Movimento e posturas
	add_sign(_px(6, 27), "Setas/WASD movem. Shift troca postura: andar, correr, rastejar.")
	# 2. Esconderijo: arbustos + trincheira e um guarda que só "marca"
	add_sign(_px(14, 27), "Rastejando você quase some. Na trincheira, rastejando, ninguém te vê nem te acerta.")
	paint_rect(Rect2i(16, 22, 2, 14), Terreno.TRINCHEIRA)
	for y in [20, 23, 26, 33, 36]:
		add_bush(_px(19.5, y))
	var guard := add_enemy(_px(24, 30), Vector2.LEFT)
	guard.training = true
	guard.scan = true
	add_trigger(Rect2(_px(12, 20), Vector2(32, 300)), func(_p): _checkpoint = _px(13, 30))
	# 3. Tiro nos alvos
	add_trigger(Rect2(_px(27, 20), Vector2(32, 300)), func(_p): _checkpoint = _px(28, 30))
	add_sign(_px(29, 27), "Espaço atira para onde você está virado. Derrube os alvos.")
	for y in [24, 27, 33, 36]:
		add_training_target(_px(34, y))
	# 4. Granada no ninho e explosivo no bunker (inertes)
	add_sign(_px(38, 27), "E/Q escolhem o item; Ctrl usa. Granada no ninho, explosivo de tempo no bunker. Afaste-se!")
	var n := add_nest(_px(42, 23), Vector2.DOWN)
	n.inert = true
	var b := add_bunker(_px(42, 36), Vector2.UP)
	b.inert = true
	# 5. Cápsula e kit médico
	add_sign(_px(48, 27), "Pegue a cápsula de suprimentos. Depois cuide do ferimento com o kit médico.")
	spawn_pod(PodKit.Kit.MEDICO, _px(50, 33), false)
	add_trigger(Rect2(_px(50, 20), Vector2(16, 300)), func(p: Player):
		_checkpoint = _px(50, 30)
		if not p.wounds.is_wounded():
			p.wounds.take_hit()
			p.hit.emit()
			if hud:
				hud.show_message("Você está ferido: fica mais lento. Selecione o kit médico e use.", 5.0))
	# 6. Extração
	add_sign(_px(54, 27), "Fique 1 segundo no helicóptero para ser resgatado.")
	add_extraction(_px(57, 30))


func _ready() -> void:
	super()
	for g in get_tree().get_nodes_in_group("enemy"):
		if g is SoldierEnemy and g.training:
			g.spotted.connect(_on_spotted)


func _on_spotted() -> void:
	if hud:
		hud.show_message("O guarda te viu! Volte e tente de novo, rastejando pela trincheira.", 4.0)
	player.global_position = _checkpoint


func _px(x: float, y: float) -> Vector2:
	return Vector2(x * 16.0 + 8.0, y * 16.0 + 8.0)
