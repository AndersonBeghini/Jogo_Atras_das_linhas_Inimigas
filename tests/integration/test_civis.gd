extends GutTest
## Civis do vilarejo (Floresta 3): veem o soldado, correm até um guarda e dão o alarme;
## fogem de tiros; atingidos pelo jogador tiram pontos.

const Fase := preload("res://tests/integration/missao_objetivos.gd")
const P := "user://test_civis.json"
const CIVIL := Vector2(300, 300)

var m: MissionController
var civ: Civilian
var _old_path: String
var _old_careers: Array


func before_each():
	_old_path = Game.save_path
	_old_careers = Game.careers
	Game.save_path = P
	Game.careers = []
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	get_tree().paused = false
	Game.save_path = _old_path
	Game.careers = _old_careers
	Game.current = null
	Game.mission = null
	if FileAccess.file_exists(P):
		DirAccess.remove_absolute(P)


## Fase com um civil parado em CIVIL virado para `facing`; `extra` monta o resto.
func _make(facing: Vector2, extra: Callable = Callable()) -> void:
	m = Fase.new()
	m.objective = MissionDef.Objective.NONE
	var out := []
	m.build = func(lvl: MissionController) -> void:
		out.append(lvl.add_civilian(CIVIL, PackedVector2Array()))
		if extra.is_valid():
			extra.call(lvl)
	m.skip_parachute = true
	add_child_autofree(m)
	civ = out[0]
	civ.facing = facing
	watch_signals(civ)
	await wait_physics_frames(2)


func _guards() -> Array:
	return get_tree().get_nodes_in_group("enemy").filter(func(e): return e is SoldierEnemy)


func _wait_state(st: int, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if civ.state == st:
			return true
		await wait_physics_frames(3)
		t += 0.05
	return civ.state == st


func test_civil_ve_e_denuncia():
	await _make(Vector2.RIGHT, func(lvl: MissionController) -> void:
		lvl.add_enemy(Vector2(300, 420), Vector2.DOWN))
	m.player.global_position = CIVIL + Vector2(100, 0)
	assert_true(await _wait_state(Civilian.State.ALERT, 0.5), "viu e ficou alerta")
	assert_true(await _wait_state(Civilian.State.RUN, 1.0), "correu")
	await wait_seconds(3.0)
	assert_signal_emitted(civ, "reported")
	assert_true(m.alarm_raised)
	var g: SoldierEnemy = _guards()[0]
	assert_true(g.state in [SoldierEnemy.State.INVESTIGATE, SoldierEnemy.State.ATTACK])


func test_da_tempo_de_sumir():
	await _make(Vector2.RIGHT, func(lvl: MissionController) -> void:
		lvl.add_enemy(Vector2(300, 420), Vector2.DOWN))
	m.player.global_position = CIVIL + Vector2(100, 0)
	await wait_seconds(0.5)
	assert_false(m.alarm_raised, "ainda não há alarme logo depois de ser visto")


func test_civil_nao_ve_rastejando_no_arbusto():
	await _make(Vector2.LEFT, func(lvl: MissionController) -> void:
		lvl.add_bush(CIVIL + Vector2(60, 0)))
	m.player.global_position = CIVIL + Vector2(60, 0)
	m.player.posture = Vision.Posture.CRAWL
	await wait_physics_frames(3)
	civ.facing = Vector2.RIGHT
	await wait_seconds(1.0)
	assert_eq(civ.state, Civilian.State.WANDER)


func test_civil_foge_do_tiro():
	await _make(Vector2.LEFT)
	m.player.global_position = CIVIL + Vector2(150, 0)
	m.player.facing = Vector2.UP
	m.player.fire_once()
	await wait_physics_frames(3)
	assert_eq(civ.state, Civilian.State.HIDE)
	await wait_seconds(2.0)
	assert_signal_not_emitted(civ, "reported")
	assert_false(m.alarm_raised)


func test_guarda_morre_no_caminho():
	await _make(Vector2.RIGHT, func(lvl: MissionController) -> void:
		lvl.add_enemy(Vector2(300, 420), Vector2.DOWN)
		lvl.add_enemy(Vector2(140, 300), Vector2.LEFT))
	var near: SoldierEnemy = _guards().filter(func(e): return e.global_position.y > 400)[0]
	var far: SoldierEnemy = _guards().filter(func(e): return e.global_position.x < 200)[0]
	m.player.global_position = CIVIL + Vector2(100, 0)
	assert_true(await _wait_state(Civilian.State.RUN, 1.5))
	near.die(true)
	await wait_seconds(4.0)
	assert_signal_emitted(civ, "reported")
	var args: Array = get_signal_parameters(civ, "reported")
	assert_eq(args[0], far)


func test_todos_morrem_esconde():
	await _make(Vector2.RIGHT, func(lvl: MissionController) -> void:
		lvl.add_enemy(Vector2(300, 420), Vector2.DOWN))
	m.player.global_position = CIVIL + Vector2(100, 0)
	assert_true(await _wait_state(Civilian.State.RUN, 1.5))
	_guards()[0].die(true)
	assert_true(await _wait_state(Civilian.State.HIDE, 1.0))
	assert_signal_not_emitted(civ, "reported")


func test_sem_guarda_esconde_na_casa():
	await _make(Vector2.RIGHT, func(lvl: MissionController) -> void:
		lvl.add_house(Vector2(200, 240), 0))
	m.player.global_position = CIVIL + Vector2(100, 0)
	assert_true(await _wait_state(Civilian.State.HIDE, 1.5))
	await wait_seconds(4.0)
	assert_false(civ.visible, "sumiu dentro da casa")
	assert_false(civ.is_in_group("damageable"))


func test_a_bordo_nao_ve():
	await _make(Vector2.RIGHT)
	m.player.global_position = CIVIL + Vector2(60, 0)
	m.player.set_airborne(true)
	await wait_seconds(1.0)
	assert_eq(civ.state, Civilian.State.WANDER)


func test_bala_do_jogador_conta():
	await _make(Vector2.LEFT)
	m.player.global_position = CIVIL + Vector2(0, 60)
	m.player.facing = Vector2.UP
	m.player.fire_once()
	await wait_physics_frames(20)
	assert_eq(civ.state, Civilian.State.DOWN)
	assert_eq(m.civilians_hit, 1)
	await wait_physics_frames(10)
	m.player.fire_once()
	await wait_physics_frames(20)
	assert_eq(m.civilians_hit, 1, "o mesmo civil não conta duas vezes")


func test_bala_inimiga_nao_conta():
	await _make(Vector2.LEFT)
	Bullet.spawn(m, CIVIL + Vector2(0, 40), Vector2.UP, false)
	await wait_physics_frames(20)
	assert_eq(civ.state, Civilian.State.DOWN)
	assert_eq(m.civilians_hit, 0)


func test_jipe_nao_conta():
	await _make(Vector2.LEFT)
	civ.take_damage(&"jeep")
	assert_eq(civ.state, Civilian.State.DOWN)
	assert_eq(m.civilians_hit, 0)


func test_granada_conta():
	await _make(Vector2.LEFT)
	Explosion.spawn(m, CIVIL + Vector2(10, 0), 32.0, &"grenade")
	await wait_physics_frames(3)
	assert_eq(m.civilians_hit, 1)


func test_faca_conta():
	await _make(Vector2.LEFT)
	m.player.global_position = CIVIL + Vector2(-10, 0)
	m.player.facing = Vector2.RIGHT
	m.player.do_knife()
	assert_eq(m.civilians_hit, 1)


func test_stats_levam_civis():
	await _make(Vector2.LEFT)
	Game.current.in_progress_mission = m.def.id
	civ.take_damage(&"bullet")
	m.player.global_position = m.get_node("Extracao").global_position
	await wait_seconds(1.6)
	assert_eq(int(Game.last_report.get("civilians_hit", -1)), 1)


func test_faca_mata_um_guarda_so():
	var out := []
	await _make(Vector2.LEFT, func(lvl: MissionController) -> void:
		out.append(lvl.add_enemy(CIVIL + Vector2(-60, -5), Vector2.LEFT))
		out.append(lvl.add_enemy(CIVIL + Vector2(-60, 5), Vector2.LEFT)))
	m.player.global_position = CIVIL + Vector2(-66, 0)
	m.player.facing = Vector2.RIGHT
	m.player.do_knife()
	var dead := out.filter(func(e): return e.state == SoldierEnemy.State.DEAD)
	assert_eq(dead.size(), 1, "um golpe, um guarda")


func test_faca_no_guarda_poupa_civil():
	var out := []
	await _make(Vector2.LEFT, func(lvl: MissionController) -> void:
		out.append(lvl.add_enemy(CIVIL + Vector2(-4, 6), Vector2.LEFT)))
	m.player.global_position = CIVIL + Vector2(-10, 0)
	m.player.facing = Vector2.RIGHT
	m.player.do_knife()
	assert_eq(out[0].state, SoldierEnemy.State.DEAD)
	assert_eq(m.civilians_hit, 0)


## Casa entre o civil e a própria porta: ele empurra a parede dos fundos; tem de sumir mesmo assim.
func test_civil_atras_da_casa_se_esconde():
	await _make(Vector2.LEFT, func(lvl: MissionController) -> void:
		lvl.add_house(CIVIL + Vector2(0, 40), 0))
	m.player.global_position = CIVIL + Vector2(150, 0)
	m.player.facing = Vector2.UP
	m.player.fire_once()
	await wait_physics_frames(3)
	assert_eq(civ.state, Civilian.State.HIDE)
	await wait_seconds(3.0)
	assert_true(civ.sheltered, "não fica preso na parede")


## Guarda do outro lado de uma casa: o civil não fica empurrando para sempre.
func test_civil_bloqueado_correndo_desiste():
	await _make(Vector2.RIGHT, func(lvl: MissionController) -> void:
		lvl.add_house(CIVIL + Vector2(0, 40), 0)
		lvl.add_enemy(CIVIL + Vector2(0, 46), Vector2.DOWN))
	m.player.global_position = CIVIL + Vector2(100, 0)
	assert_true(await _wait_state(Civilian.State.RUN, 1.5))
	await wait_seconds(4.0)
	assert_true(civ.sheltered or civ.state == Civilian.State.HIDE or m.alarm_raised,
		"desistiu (escondeu) ou denunciou")
	assert_ne(civ.state, Civilian.State.RUN, "não continua correndo contra a parede")
