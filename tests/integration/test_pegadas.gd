extends GutTest

const Fase := preload("res://tests/integration/missao_objetivos.gd")

var m: MissionController


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	for a in [&"move_right", &"move_left", &"move_up", &"move_down"]:
		Input.action_release(a)
	get_tree().paused = false


func _make(build: Callable = Callable(), life := 40.0) -> void:
	m = Fase.new()
	m.objective = MissionDef.Objective.NONE
	m.fill = Terreno.NEVE
	m.footprint_life = life
	m.build = build
	m.skip_parachute = true
	add_child_autofree(m)
	await wait_physics_frames(2)


func _layer() -> FootprintLayer:
	return FootprintLayer.find(get_tree())


func _walk(seconds: float, action := &"move_right") -> void:
	Input.action_press(action)
	await wait_seconds(seconds)
	Input.action_release(action)


func test_andar_na_neve_marca():
	await _make()
	await _walk(1.0)
	assert_gt(_layer().trail.entries().size(), 0)


func test_estrada_nao_marca():
	await _make(func(lvl: MissionController) -> void:
		lvl.paint_rect(Rect2i(0, 30, 60, 10), Terreno.NEVE_PISADA))
	await _walk(1.0)
	assert_eq(_layer().trail.entries().size(), 0)


func test_rastejar_marca_fraca():
	await _make()
	m.player.posture = Vision.Posture.CRAWL
	await _walk(1.5)
	var e := _layer().trail.entries()
	assert_gt(e.size(), 0)
	assert_true(e.all(func(x: Dictionary) -> bool: return x.faint))


func test_a_bordo_nao_marca():
	await _make()
	m.player.set_airborne(true)
	m.player.controls_enabled = true  # mesmo andando, fora do grupo "player" não marca
	await _walk(1.0)
	assert_eq(_layer().trail.entries().size(), 0)


func test_pausa_nao_envelhece():
	await _make()
	var antes := _layer().now
	get_tree().paused = true
	await wait_physics_frames(10)
	var depois := _layer().now
	get_tree().paused = false
	assert_eq(depois, antes)


func test_prisioneiro_marca():
	# o jogador anda na estrada (não marca); o prisioneiro vem pela neve até ele
	var out := []
	await _make(func(lvl: MissionController) -> void:
		lvl.paint_rect(Rect2i(0, 33, 60, 4), Terreno.NEVE_PISADA)
		out.append(lvl.add_cell(Vector2(400, 300), 1)))
	var cell: PrisonCell = out[0]
	cell._on_door(m.player)  # abre a cela como se o jogador chegasse à porta
	await _walk(2.0)
	var e := _layer().trail.entries()
	assert_gt(e.size(), 0)
	assert_true(e.all(func(x: Dictionary) -> bool: return x.pos.y < 528.0), "todas as marcas são do prisioneiro, fora da estrada")


func test_vida_da_missao():
	await _make(Callable(), 15.0)
	assert_eq(_layer().trail.life_s, 15.0)


func test_prisioneiro_correndo_nao_quebra_a_trilha():
	# preso longe do jogador: corre para alcançá-lo e as marcas seguidas ficam ligadas
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_cell(Vector2(700, 300), 1)))
	var p: Prisoner = out[0].prisoners[0]
	out[0]._on_door(m.player)  # abre a cela como se o jogador chegasse à porta
	await wait_seconds(3.0)
	var marks: Array = _layer().trail.entries().filter(func(x: Dictionary) -> bool: return x.source == p.get_instance_id())
	assert_gt(marks.size(), 3)
	for i in marks.size() - 1:
		assert_lt((marks[i].pos as Vector2).distance_to(marks[i + 1].pos), Pegadas.TRAIL_LINK_PX * 0.8, "passo %d" % i)


func test_marca_guarda_o_dono():
	await _make()
	await _walk(1.0)
	var e := _layer().trail.entries()
	assert_gt(e.size(), 0)
	assert_eq(e[0].source, m.player.get_instance_id())
