extends GutTest

const Fase := preload("res://tests/integration/missao_objetivos.gd")
const JOGADOR := Vector2(80, 560)

var m: MissionController
var alvo: PhotoTarget


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func _make(pos: Vector2, extra: Callable = Callable(), obj := MissionDef.Objective.PHOTO) -> void:
	m = Fase.new()
	m.objective = obj
	var out := []
	m.build = func(lvl: MissionController) -> void:
		if obj == MissionDef.Objective.PHOTO:
			out.append(lvl.add_photo_target("Estacao", pos))
		if extra.is_valid():
			extra.call(lvl)
	m.skip_parachute = true
	add_child_autofree(m)
	await wait_physics_frames(2)
	alvo = out[0] if out.size() > 0 else null
	m.player.facing = Vector2.RIGHT


func test_foto_de_perto_cumpre():
	await _make(JOGADOR + Vector2(60, 0))
	assert_eq(m.player.selected_item, &"camera")
	assert_true(m.player.take_photo())
	assert_true(alvo.is_destroyed)
	assert_true(m.objective_done)


func test_usar_item_com_a_camera_fotografa():
	await _make(JOGADOR + Vector2(60, 0))
	m.player.use_selected()
	assert_true(m.objective_done)


func test_foto_longe_falha():
	await _make(JOGADOR + Vector2(120, 0))
	watch_signals(m.player)
	assert_false(m.player.take_photo())
	assert_signal_emitted(m.player, "photo_missed")
	assert_false(m.objective_done)


func test_foto_de_costas_falha():
	await _make(JOGADOR + Vector2(-40, 0))
	assert_false(m.player.take_photo())


func test_foto_atras_de_rocha_falha():
	await _make(JOGADOR + Vector2(60, 0), func(lvl: MissionController) -> void:
		lvl.paint_rect(Rect2i(6, 33, 1, 4), Terreno.ROCHA))
	assert_false(m.player.take_photo())


func test_foto_faz_ruido():
	var out := []
	await _make(JOGADOR + Vector2(60, 0), func(lvl: MissionController) -> void:
		out.append(lvl.add_enemy(JOGADOR + Vector2(30, 40), Vector2.DOWN)))
	var g: SoldierEnemy = out[0]
	g.scan = false
	assert_eq(g.state, SoldierEnemy.State.SENTRY)
	m.player.take_photo()
	assert_eq(g.state, SoldierEnemy.State.INVESTIGATE)


func test_foto_repetida_nao_conta():
	await _make(JOGADOR + Vector2(60, 0))
	watch_signals(alvo)
	assert_true(m.player.take_photo())
	assert_false(m.player.take_photo())
	assert_signal_emit_count(alvo, "destroyed", 1)
	assert_eq(m.objectives_left(), 0)


func test_a_bordo_nao_fotografa():
	await _make(JOGADOR + Vector2(60, 0))
	m.player.set_airborne(true)
	watch_signals(m.player)
	assert_false(m.player.take_photo())
	assert_signal_not_emitted(m.player, "photo_missed")
	assert_false(alvo.is_destroyed)


func test_camera_so_em_photo():
	await _make(Vector2.ZERO, Callable(), MissionDef.Objective.DESTROY)
	assert_false(m.player.has_camera)
	assert_false(m.player.item_cycle().has(&"camera"))
	for i in 10:
		m.player.cycle_item(1)
		assert_ne(m.player.selected_item, &"camera")
	assert_false(m.hud._item_labels.has(&"camera"))


func test_hud_mostra_camera():
	await _make(JOGADOR + Vector2(60, 0))
	await wait_physics_frames(2)
	var l: Label = m.hud._item_labels[&"camera"]
	assert_eq(l.text, "Câmera")


func test_morto_nao_fotografa():
	await _make(JOGADOR + Vector2(60, 0))
	m.player.wounds.total_hits_taken = 0
	while not m.player.is_dead():
		m.player.apply_explosion(1)
	watch_signals(m.player)
	assert_false(m.player.take_photo())
	assert_signal_not_emitted(m.player, "photo_missed")
	assert_false(alvo.is_destroyed)
