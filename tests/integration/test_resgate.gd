extends GutTest

const Fase := preload("res://tests/integration/missao_objetivos.gd")
const CELL_POS := Vector2(400, 300)

var m: MissionController
var cell: PrisonCell


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	get_tree().paused = false


func _make(extra: Callable = Callable()) -> void:
	m = Fase.new()
	m.objective = MissionDef.Objective.RESCUE
	var out := []
	m.build = func(lvl: MissionController) -> void:
		out.append(lvl.add_cell(CELL_POS, 2))
		if extra.is_valid():
			extra.call(lvl)
	m.skip_parachute = true
	add_child_autofree(m)
	watch_signals(m)
	cell = out[0]


func _open() -> void:
	m.player.global_position = CELL_POS + Vector2(0, 8)
	await wait_physics_frames(3)


## Põe o jogador e o prisioneiro fora da cela, em área aberta.
func _outside(p: Prisoner) -> Prisoner:
	m.player.global_position = CELL_POS + Vector2(0, 90)
	p.global_position = CELL_POS + Vector2(0, 76)
	return p


func test_cell_opens_on_touch():
	_make()
	assert_false(cell.is_open)
	for p in cell.prisoners:
		assert_false(p.freed)
	assert_eq(m.compass_target(), CELL_POS)
	await _open()
	assert_true(cell.is_open)
	for p in cell.prisoners:
		assert_true(p.freed)
	assert_eq(m.hud._message.text, Textos.MSG_FREED)
	assert_eq(m.compass_target(), m.get_node("Extracao").global_position)


func test_prisoners_follow_player():
	_make()
	await _open()
	m.player.global_position = CELL_POS + Vector2(200, 60)
	await wait_seconds(3.0)
	for p in cell.prisoners:
		assert_lt(p.global_position.distance_to(m.player.global_position), 60.0)


func test_prisoner_dies_to_enemy_bullet():
	_make()
	await _open()
	var p: Prisoner = _outside(cell.prisoners[0])
	Bullet.spawn(m, p.global_position - Vector2(12, 0), Vector2.RIGHT, false, 100.0)
	await wait_physics_frames(6)
	assert_true(p.dead)


func test_prisoner_dies_to_explosion():
	_make()
	await _open()
	var p: Prisoner = cell.prisoners[0]
	Explosion.spawn(m, p.global_position, 30.0, &"grenade")
	assert_true(p.dead)


func test_player_bullet_passes_prisoner():
	_make()
	await _open()
	var p: Prisoner = _outside(cell.prisoners[0])
	Bullet.spawn(m, p.global_position - Vector2(12, 0), Vector2.RIGHT, true, 100.0)
	await wait_physics_frames(6)
	assert_false(p.dead)


func test_prisoner_in_trench_crawling_immune_to_bullet():
	_make()
	await _open()
	var p: Prisoner = cell.prisoners[0]
	var t := m.terrain()
	t.set_cell(t.local_to_map(t.to_local(p.global_position)), 0, Terreno.TRINCHEIRA)
	p.posture = Vision.Posture.CRAWL
	assert_false(p.apply_hit())
	assert_false(p.dead)


func test_enemy_targets_freed_prisoner():
	var guards := []
	_make(func(lvl: MissionController) -> void:
		guards.append(lvl.add_enemy(Vector2(200, 500), Vector2.RIGHT)))
	await _open()
	var g: SoldierEnemy = guards[0]
	g.scan = false
	g.facing = Vector2.RIGHT
	m.player.global_position = Vector2(200, 300)   # fora do cone (acima do guarda)
	var p: Prisoner = cell.prisoners[0]
	p.global_position = Vector2(320, 500)          # bem à frente
	assert_true(EnemyTargets.candidates(get_tree()).has(p))
	assert_eq(g._pick_target(), p)


func test_rescue_success_with_one():
	_make()
	await _open()
	cell.prisoners[0].take_damage(&"grenade")
	var ext: Vector2 = m.get_node("Extracao").global_position
	# chega perto do helicóptero, espera o prisioneiro alcançar e entra
	m.player.global_position = ext + Vector2(0, 90)
	await wait_seconds(7.0)
	m.player.global_position = ext
	await wait_seconds(1.4)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.SUCCESS])


func test_rescue_fail_none():
	_make()
	m.player.global_position = m.get_node("Extracao").global_position
	await wait_seconds(1.4)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.FAIL_NO_OBJECTIVE])


func test_all_prisoners_dead_message():
	_make()
	await _open()
	for p in cell.prisoners:
		p.take_damage(&"grenade")
	assert_eq(m.hud._message.text, Textos.MSG_PRISONERS_LOST)


func test_player_dies_with_prisoners():
	_make()
	await _open()
	m.player.apply_explosion(9)
	await wait_seconds(0.5)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.KIA])
	for p in cell.prisoners:
		assert_eq(p.velocity, Vector2.ZERO)


func test_survivor_moves_up_the_line_and_counts():
	_make()
	await _open()
	cell.prisoners[0].take_damage(&"grenade")
	var ext: Vector2 = m.get_node("Extracao").global_position
	m.player.global_position = ext + Vector2(0, 110)
	await wait_seconds(7.0)
	# o jogador para logo depois da borda da zona, a 22 px do centro
	m.player.global_position = ext + Vector2(0, 22)
	await wait_seconds(1.6)
	# o soldado embarca no centro; o sobrevivente que o seguia embarca junto
	assert_lte(cell.prisoners[1].global_position.distance_to(ext), ExtractionZone.RESCUE_RADIUS)
	assert_false(cell.prisoners[1].visible)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.SUCCESS])


func test_boarded_waiting_stops_clock_and_ignores_abort():
	_make()
	await _open()
	# prisioneiros ficam na cela, longe; o soldado embarca e o helicóptero espera
	m.player.global_position = m.get_node("Extracao").global_position
	await wait_physics_frames(3)
	var ext: ExtractionZone = m.get_node("Extracao")
	assert_true(ext.boarded)
	assert_false(m.clock.running, "a bordo o relógio para")
	assert_eq(m.end_delay(), MissionController.END_DELAY_S, "ainda não extraído")
	m.abort()
	assert_false(m._aborted, "a bordo não dá para abandonar")
	await wait_seconds(1.8)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.FAIL_NO_OBJECTIVE])
