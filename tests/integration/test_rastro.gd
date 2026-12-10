extends GutTest

const Fase := preload("res://tests/integration/missao_objetivos.gd")
const POSTO := Vector2(600, 200)

var m: MissionController
var g: SoldierEnemy


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func _make(extra: Callable = Callable(), life := 40.0, tower := false) -> void:
	m = Fase.new()
	m.objective = MissionDef.Objective.NONE
	m.fill = Terreno.NEVE
	m.footprint_life = life
	var out := []
	m.build = func(lvl: MissionController) -> void:
		if extra.is_valid():
			extra.call(lvl)
		out.append(lvl.add_tower(POSTO, Vector2.RIGHT) if tower else lvl.add_enemy(POSTO, Vector2.RIGHT))
	m.skip_parachute = true
	add_child_autofree(m)
	await wait_physics_frames(2)
	g = out[0]
	g.scan = false


func _stamp(pos: Vector2, dt := 0.0) -> int:
	var fp := FootprintLayer.find(get_tree())
	return fp.trail.add(pos, Vector2.RIGHT, fp.now + dt)


func test_ve_pegada_e_investiga():
	await _make()
	_stamp(POSTO + Vector2(80, 0))
	await wait_seconds(0.6)
	assert_eq(g.state, SoldierEnemy.State.INVESTIGATE)
	assert_gte(g.tracking_id, 0)
	assert_false(m.alarm_raised, "seguir o rastro não dá alarme")


func test_pegada_atras_ignorada():
	await _make()
	_stamp(POSTO + Vector2(-15, 0))
	await wait_seconds(0.6)
	assert_eq(g.state, SoldierEnemy.State.SENTRY)


func test_pegada_atras_de_rocha_ignorada():
	await _make(func(lvl: MissionController) -> void:
		lvl.paint_rect(Rect2i(39, 10, 1, 5), Terreno.ROCHA_NEVE))
	_stamp(POSTO + Vector2(80, 0))
	await wait_seconds(0.6)
	assert_eq(g.state, SoldierEnemy.State.SENTRY)


func test_pegada_longe_ignorada():
	await _make()
	_stamp(POSTO + Vector2(g.vision_range() * 0.7, 0))
	await wait_seconds(0.6)
	assert_eq(g.state, SoldierEnemy.State.SENTRY)


func test_segue_no_maximo_8():
	await _make()
	# trilha longa, para a direita: a pegada mais nova que ele vê está no meio dela
	for i in 30:
		_stamp(POSTO + Vector2(20 + i * 10, 0), i * 0.1)
	var max_x := 0.0
	var steps := 0
	for k in 200:
		await wait_physics_frames(5)
		max_x = maxf(max_x, g.global_position.x)
		steps = maxi(steps, g.track_steps)
	assert_lte(steps, SoldierEnemy.TRACK_MAX_STEPS)
	var r := g.vision_range() * SoldierEnemy.TRACK_RANGE_MULT
	assert_lt(max_x, POSTO.x + r + SoldierEnemy.TRACK_MAX_STEPS * 10.0 + 12.0, "parou antes do fim da trilha")
	assert_gt(max_x, POSTO.x + r - 10.0, "andou pela trilha")
	assert_eq(g.state, SoldierEnemy.State.SENTRY, "voltou ao posto")
	assert_lt(g.global_position.distance_to(POSTO), 8.0)


func test_pegada_expira_no_caminho():
	await _make(Callable(), 0.5)
	_stamp(POSTO + Vector2(100, 0))
	await wait_seconds(0.4)
	assert_eq(g.state, SoldierEnemy.State.INVESTIGATE)
	await wait_seconds(9.0)
	assert_eq(g.tracking_id, -1)
	assert_eq(g.state, SoldierEnemy.State.SENTRY)
	assert_lt(g.global_position.distance_to(POSTO), 8.0)


func test_torre_ignora():
	await _make(Callable(), 40.0, true)
	_stamp(POSTO + Vector2(60, 0))
	await wait_seconds(0.8)
	assert_ne(g.state, SoldierEnemy.State.INVESTIGATE)


func test_nao_segue_de_novo_a_mesma_trilha():
	await _make()
	_stamp(POSTO + Vector2(80, 0))
	await wait_seconds(0.6)
	assert_eq(g.state, SoldierEnemy.State.INVESTIGATE)
	await wait_seconds(10.0)
	assert_eq(g.state, SoldierEnemy.State.SENTRY, "de volta ao posto, ignora a trilha já vista")
	await wait_seconds(1.0)
	assert_eq(g.state, SoldierEnemy.State.SENTRY)
	# uma pegada nova (o jogador passou de novo) chama a atenção outra vez
	_stamp(POSTO + Vector2(70, 5))
	await wait_seconds(0.6)
	assert_eq(g.state, SoldierEnemy.State.INVESTIGATE)
