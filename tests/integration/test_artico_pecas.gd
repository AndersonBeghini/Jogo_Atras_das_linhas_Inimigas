extends GutTest

const Fase := preload("res://tests/integration/missao_objetivos.gd")
const JOGADOR := Vector2(80, 560)

var m: MissionController


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	Input.action_release(&"move_right")


func _make(build: Callable, snow := false) -> void:
	m = Fase.new()
	m.objective = MissionDef.Objective.NONE
	m.fill = Terreno.NEVE
	m.build = build
	if snow:
		m.snowfall = true
	m.skip_parachute = true
	add_child_autofree(m)
	await wait_physics_frames(2)


func test_pinheiro_bloqueia_e_cobre():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_pine(JOGADOR + Vector2(30, 0))))
	assert_not_null(out[0])
	Input.action_press(&"move_right")
	await wait_seconds(1.0)
	Input.action_release(&"move_right")
	assert_lt(m.player.global_position.x, JOGADOR.x + 30.0, "o tronco não deixa passar")
	await wait_physics_frames(2)
	assert_true(m.player.in_bush, "colado no pinheiro, conta como coberto")


func test_pinheiro_longe_de_mina():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		lvl.add_mine(Vector2(400, 300))
		out.append(lvl.add_pine(Vector2(410, 300)))
		out.append(lvl.add_pine(Vector2(440, 300))))
	assert_null(out[0], "pinheiro a menos de 24 px da mina não entra")
	assert_not_null(out[1])


func test_cela_com_cientista():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_cell(Vector2(400, 300), 1, "res://assets/sprites/soldados/cientista.png")))
	var c: PrisonCell = out[0]
	assert_eq(c.prisoners.size(), 1)
	assert_eq(c.prisoners[0].sheet, "res://assets/sprites/soldados/cientista.png")


func test_nevasca_cria_particulas():
	await _make(Callable(), true)
	var ps := m.find_children("*", "CPUParticles2D", true, false)
	assert_eq(ps.size(), 1)
	assert_true((ps[0] as CPUParticles2D).emitting)


func test_sem_nevasca_sem_particulas():
	await _make(Callable())
	assert_eq(m.find_children("*", "CPUParticles2D", true, false).size(), 0)


func test_alvos_novos():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_objective("G", Vector2(400, 300), &"gerador"))
		out.append(lvl.add_objective("A", Vector2(600, 300), &"aviao_pista")))
	for o in out:
		var t: ObjectiveTarget = o
		t.take_damage(&"rocket")
		assert_false(t.is_destroyed)
		t.take_damage(&"time_bomb")
		assert_true(t.is_destroyed)


func test_nevasca_continua_com_o_soldado_a_bordo():
	await _make(Callable(), true)
	var p: CPUParticles2D = m.find_children("*", "CPUParticles2D", true, false)[0]
	m.player.set_airborne(true)
	await wait_physics_frames(2)
	assert_true(p.is_visible_in_tree(), "a bordo do avião a nevasca continua na tela")


func test_aviao_em_escala():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_objective("A", Vector2(600, 300), &"aviao_pista"))
		out.append(lvl.add_objective("G", Vector2(400, 300), &"gerador")))
	var aviao: ObjectiveTarget = out[0]
	var spr: Sprite2D = aviao.find_children("*", "Sprite2D", false, false)[0]
	assert_eq((spr.texture as AtlasTexture).region.size, Vector2(160, 128))
	assert_gte(aviao.hit_extent, 56.0, "explosivo encostado na asa também conta")
	# o gerador continua na moldura antiga
	var g: ObjectiveTarget = out[1]
	var gs: Sprite2D = g.find_children("*", "Sprite2D", false, false)[0]
	assert_eq((gs.texture as AtlasTexture).region.size, Vector2(32, 40))
